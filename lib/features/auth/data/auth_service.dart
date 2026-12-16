import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart'; // graphQLClientProvider
import '../../../core/storage/secure_storage.dart'; // SecureStorage
import '../../notifications/data/fcm_service.dart';

class ApiException implements Exception {
  final String message;

  final Map<String, String> fields;

  ApiException(this.message, [this.fields = const {}]);

  @override
  String toString() => message;
}

class RegisterResult {
  final bool requiresVerification;

  const RegisterResult({required this.requiresVerification});
}

class AuthService {
  AuthService(this._client, this._storage);

  final GraphQLClient _client;
  final SecureStorage _storage;

  static const _labels = {
    'name': 'Nama',
    'username': 'Nama pengguna',
    'email': 'Email',
    'password': 'Kata sandi',
    'identifier': 'Email atau nama pengguna',
  };

  Future<void> login(String identifier, String password) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($i: String!, $p: String!) {
          login(identifier: $i, password: $p) {
            token
            requires_verification
          }
        }'''),
      variables: {'i': identifier, 'p': password},
    ));
    final data = _unwrap(r, 'login');
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw ApiException(
        'Email belum diverifikasi. Silakan cek kotak masuk atau kirim ulang tautan verifikasi.',
        const {'email': 'Email belum diverifikasi.'},
      );
    }
    await _storage.saveToken(token);
    await FcmService.instance.syncTokenWithServer(_client);
  }

  Future<RegisterResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($i: RegisterInput!) {
          register(input: $i) {
            token
            requires_verification
          }
        }'''),
      variables: {
        'i': {
          'name': name,
          'username': username,
          'email': email,
          'password': password,
        },
      },
    ));
    final data = _unwrap(r, 'register');
    final requiresVerification = data['requires_verification'] == true;
    final token = data['token'] as String?;
    if (requiresVerification || token == null || token.isEmpty) {
      return const RegisterResult(requiresVerification: true);
    }
    await _storage.saveToken(token);
    await FcmService.instance.syncTokenWithServer(_client);
    return const RegisterResult(requiresVerification: false);
  }

  Future<void> resendVerificationEmail(String email) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($e: String!) {
          resendVerificationEmail(email: $e) { message }
        }'''),
      variables: {'e': email},
    ));
    _unwrap(r, 'resendVerificationEmail');
  }

  Future<void> logout() async {
    await FcmService.instance.unregisterFromServer(_client);
    try {
      await _client.mutate(
        MutationOptions(document: gql('mutation { logout { message } }')),
      );
    } catch (_) {
      // abaikan: token lokal tetap dihapus
    }
    await _storage.clearToken();
  }

  Future<void> forgotPassword(String email) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($e: String!) { forgotPassword(email: $e) { message } }'''),
      variables: {'e': email},
    ));
    _unwrap(r, 'forgotPassword');
  }

  Future<void> resetPassword({
    required String token,
    required String email,
    required String password,
  }) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($i: ResetPasswordInput!) { resetPassword(input: $i) { message } }'''),
      variables: {
        'i': {'token': token, 'email': email, 'password': password},
      },
    ));
    _unwrap(r, 'resetPassword');
  }

  /// true jika token tersimpan dan masih valid di server
  Future<bool> hasValidSession() async {
    try {
      if (await _storage.readToken() == null) return false;
      final r = await _client.query(QueryOptions(
        document: gql('query { me { id } }'),
        fetchPolicy: FetchPolicy.noCache,
      ));
      return !r.hasException && r.data?['me'] != null;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _unwrap(QueryResult r, String field) {
    if (r.hasException) {
      final errs = r.exception?.graphqlErrors ?? [];

      // Tidak ada respons dari server sama sekali
      if (errs.isEmpty) {
        throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
        );
      }

      // Error validasi per field
      final validation = errs.first.extensions?['validation'];
      if (validation is Map && validation.isNotEmpty) {
        final fields = <String, String>{};
        validation.forEach((key, value) {
          final name = key.toString().split('.').last;
          if (value is List && value.isNotEmpty) {
            fields[name] = _translate(name, value.first.toString());
          }
        });
        if (fields.isNotEmpty) {
          throw ApiException(fields.values.first, fields);
        }
      }

      throw ApiException(_translateGeneral(errs.first.message));
    }

    final data = r.data?[field];
    if (data == null) throw ApiException('Respons server kosong');
    return Map<String, dynamic>.from(data as Map);
  }

  String _translate(String field, String message) {
    final label = _labels[field] ?? field;
    final m = message.toLowerCase();

    if (m.contains('already been taken')) return '$label sudah digunakan';
    if (m.contains('field is required')) return '$label wajib diisi';
    if (m.contains('valid email')) return 'Format email tidak valid';

    final min = RegExp(r'at least (\d+)').firstMatch(m);
    if (min != null) return '$label minimal ${min.group(1)} karakter';

    final max = RegExp(r'greater than (\d+)').firstMatch(m);
    if (max != null) return '$label maksimal ${max.group(1)} karakter';

    if (m.contains('format is invalid')) {
      return field == 'username'
          ? 'Nama pengguna hanya boleh berisi huruf, angka, titik, dan garis bawah'
          : 'Format $label tidak valid';
    }
    return message;
  }

  String _translateGeneral(String message) {
    final m = message.toLowerCase();
    if (m.contains('too many')) {
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    if (m.contains('unauthenticated')) {
      return 'Sesi berakhir. Silakan masuk lagi.';
    }
    if (m.contains('internal server error')) {
      return 'Terjadi kesalahan di server. Coba lagi nanti.';
    }
    return message;
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.read(graphQLClientProvider).value,
    ref.read(secureStorageProvider),
  );
});
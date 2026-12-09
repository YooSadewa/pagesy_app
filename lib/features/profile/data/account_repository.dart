import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/graphql_client.dart';
import 'account_model.dart';

import 'avatar_file_stub.dart' if (dart.library.io) 'avatar_file_io.dart';

class AccountRepositoryException implements Exception {
  final String message;
  final Map<String, List<String>> fieldErrors;

  const AccountRepositoryException(this.message, {this.fieldErrors = const {}});

  String? firstErrorFor(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  @override
  String toString() => message;
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final clientNotifier = ref.watch(graphQLClientProvider);
  return AccountRepository(clientNotifier.value);
});

final myAccountProvider = FutureProvider.autoDispose<AccountModel>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  return repository.fetchMyAccount();
});

class AccountRepository {
  AccountRepository(this._client);

  final GraphQLClient _client;

  static const String _uploadAvatarMutation = r'''
    mutation UploadAvatar($file: Upload!) {
      uploadAvatar(file: $file) {
        id
        name
        username
        email
        readingGoal
        bio
        avatarPath
      }
    }
  ''';

  Future<AccountModel> uploadAvatar(dynamic file) async {
    final bytes = await readFileBytesIfSupported(file);
    if (bytes == null || bytes.isEmpty) {
      throw const AccountRepositoryException(
        'File avatar tidak dapat dibaca pada platform ini.',
      );
    }

    String? filePath;
    try {
      final path = (file as dynamic)?.path;
      if (path != null && path.toString().trim().isNotEmpty) {
        filePath = path.toString();
      }
    } catch (_) {
      filePath = null;
    }

    final rawName = (filePath != null && filePath.isNotEmpty)
        ? filePath.split(RegExp(r'[/\\]')).last
        : 'avatar.jpg';

    return uploadAvatarBytes(
      bytes: bytes,
      filename: rawName.isEmpty ? 'avatar.jpg' : rawName,
    );
  }

  Future<AccountModel> uploadAvatarBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    final safeName = filename.trim().isEmpty ? 'avatar.jpg' : filename.trim();
    final multipartFile = http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: safeName,
    );

    final result = await _client.mutate(
      MutationOptions(
        document: gql(_uploadAvatarMutation),
        variables: {'file': multipartFile},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException) {
      throw _mapException(result.exception!);
    }

    final data = result.data?['uploadAvatar'];
    if (data is! Map<String, dynamic>) {
      throw const AccountRepositoryException('Gagal mengunggah foto profil.');
    }

    return AccountModel.fromJson(data);
  }

  static const String _myAccountQuery = r'''
    query MyAccount {
      myAccount {
        id
        name
        username
        email
        readingGoal
        bio
        avatarPath
      }
    }
  ''';

  static const String _updateAccountMutation = r'''
    mutation UpdateAccount($input: UpdateAccountInput!) {
      updateAccount(input: $input) {
        id
        name
        username
        email
        readingGoal
        bio
        avatarPath
      }
    }
  ''';

  Future<AccountModel> fetchMyAccount() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_myAccountQuery),
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException) {
      throw _mapException(result.exception!);
    }

    final data = result.data?['myAccount'];
    if (data is! Map<String, dynamic>) {
      throw const AccountRepositoryException('Data akun tidak ditemukan.');
    }

    return AccountModel.fromJson(data);
  }

  Future<AccountModel> updateAccount(Map<String, dynamic> input) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_updateAccountMutation),
        variables: {'input': input},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException) {
      throw _mapException(result.exception!);
    }

    final data = result.data?['updateAccount'];
    if (data is! Map<String, dynamic>) {
      throw const AccountRepositoryException('Gagal memperbarui profil.');
    }

    return AccountModel.fromJson(data);
  }

  AccountRepositoryException _mapException(OperationException exception) {
    final parsedErrors = <String, List<String>>{};
    String? firstMessage;

    for (final err in exception.graphqlErrors) {
      final validation = err.extensions?['validation'];
      if (validation is Map) {
        validation.forEach((key, value) {
          final field = key.toString();
          final messages = <String>[];
          if (value is List) {
            for (final item in value) {
              messages.add(item.toString());
            }
          } else if (value != null) {
            messages.add(value.toString());
          }
          if (messages.isNotEmpty) {
            parsedErrors[field] = messages;
            firstMessage ??= messages.first;
          }
        });
      }
      firstMessage ??= err.message;
    }

    if (firstMessage == null && exception.linkException != null) {
      firstMessage = exception.linkException.toString();
    }

    return AccountRepositoryException(
      firstMessage ?? 'Terjadi kesalahan pada server.',
      fieldErrors: parsedErrors,
    );
  }
}

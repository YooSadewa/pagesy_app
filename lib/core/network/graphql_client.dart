import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart'
    hide NetworkException, ServerException;
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../error/app_exception.dart';
import '../storage/secure_storage.dart';

// Class kustom untuk memperpanjang durasi timeout HTTP client GraphQL menjadi 30 detik
class TimeoutHttpClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  final Duration timeout;

  TimeoutHttpClient(this.timeout);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _inner.send(request).timeout(timeout);
  }
}

final graphQLClientProvider = Provider<ValueNotifier<GraphQLClient>>((ref) {
  final storage = ref.watch(secureStorageProvider);

  // Gunakan TimeoutHttpClient dengan durasi 30 detik agar pencarian pertama yang memanggil API eksternal aman dari timeout
  final httpLink = HttpLink(
    ApiConstants.graphqlUrl,
    httpClient: TimeoutHttpClient(const Duration(seconds: 30)),
  );

  // Token hasil login (secure storage) diutamakan; DEV_TOKEN hanya cadangan selama fitur login belum ada.
  final authLink = AuthLink(
    getToken: () async {
      final stored = await storage.readToken();
      final token = (stored != null && stored.isNotEmpty)
          ? stored
          : ApiConstants.devToken;
      return token.isEmpty ? null : 'Bearer $token';
    },
  );

  return ValueNotifier(
    GraphQLClient(
      link: authLink.concat(httpLink),
      cache: GraphQLCache(store: InMemoryStore()),
      queryRequestTimeout: const Duration(seconds: 40),
    ),
  );
});

final graphQLRawClientProvider = Provider<GraphQLClient>(
  (ref) => ref.watch(graphQLClientProvider).value,
);

/// Jalankan query/mutation dan kembalikan `data`, atau lempar [AppException] berisi pesan yang siap ditampilkan.
Future<Map<String, dynamic>> runGraphQL(
  GraphQLClient client,
  String document, {
  Map<String, dynamic> variables = const {},
  bool isMutation = false,
}) async {
  final QueryResult result = isMutation
      ? await client.mutate(
          MutationOptions(document: gql(document), variables: variables),
        )
      : await client.query(
          QueryOptions(
            document: gql(document),
            variables: variables,
            fetchPolicy: FetchPolicy.networkOnly,
          ),
        );

  final exception = result.exception;
  if (exception != null) throw mapGraphQLError(exception);
  return result.data ?? const {};
}

AppException mapGraphQLError(OperationException e) {
  if (e.graphqlErrors.isEmpty) return const NetworkException();

  final error = e.graphqlErrors.first;
  if (error.message == 'Unauthenticated.') return const UnauthorizedException();

  // Lighthouse menaruh pesan ValidationException Laravel di extensions.validation
  final validation = error.extensions?['validation'];
  if (validation is Map && validation.isNotEmpty) {
    final errors = validation.map(
      (key, value) => MapEntry(key.toString(), List<String>.from(value as List)),
    );
    return ValidationException(errors.values.first.first, errors);
  }

  return ServerException(error.message);
}

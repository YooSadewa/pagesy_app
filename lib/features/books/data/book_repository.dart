import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart';
import 'book_model.dart';

class BookRepositoryException implements Exception {
  final String message;

  const BookRepositoryException(this.message);

  @override
  String toString() => message;
}

class BookRepository {
  BookRepository(this._client);

  final GraphQLClient _client;

  static const String _bookFields = r'''
    id
    book_api_key
    title
    cover_id
    cover_url
    isbn_10
    isbn_13
    book_rate
    description
    language
    page_count
    publisher
    first_publish_year
    authors {
      author_name
    }
    subjects {
      id
      name
    }
    user_book {
      id
      status
      currentPage
      isFavorite
      isPinned
      estimatedDate
    }
  ''';

  static const String _searchBooksQuery = '''
    query SearchBooks(
      \$query: String
      \$subject: String
      \$subject_id: ID
      \$language: String
      \$sort: BookSearchSort
      \$page: Int
      \$per_page: Int
    ) {
      searchBooks(
        query: \$query
        subject: \$subject
        subject_id: \$subject_id
        language: \$language
        sort: \$sort
        page: \$page
        per_page: \$per_page
      ) {
        data {
          $_bookFields
        }
        paginatorInfo {
          total
          current_page
          last_page
          per_page
          has_more_pages
        }
      }
    }
  ''';

  static const String _searchAndCacheBooksMutation = '''
    mutation SearchAndCacheBooks(
      \$query: String
      \$subject: String
      \$subject_id: ID
      \$language: String
      \$sort: BookSearchSort
      \$page: Int
      \$per_page: Int
      \$force_remote: Boolean
    ) {
      searchAndCacheBooks(
        query: \$query
        subject: \$subject
        subject_id: \$subject_id
        language: \$language
        sort: \$sort
        page: \$page
        per_page: \$per_page
        force_remote: \$force_remote
      ) {
        data {
          $_bookFields
        }
        paginatorInfo {
          total
          current_page
          last_page
          per_page
          has_more_pages
        }
      }
    }
  ''';

  static const String _subjectsQuery = r'''
    query Subjects($search: String, $limit: Int) {
      subjects(search: $search, limit: $limit) {
        id
        name
        books_count
      }
    }
  ''';

  static const String _recommendedBooksQuery = '''
    query RecommendedBooks(\$limit: Int) {
      recommendedBooks(limit: \$limit) {
        $_bookFields
      }
    }
  ''';

  static const String _recommendationBooksQuery = '''
    query RecommendationBooks(
      \$type: RecommendationType
      \$page: Int
      \$per_page: Int
    ) {
      recommendationBooks(
        type: \$type
        page: \$page
        per_page: \$per_page
      ) {
        data {
          $_bookFields
        }
        paginatorInfo {
          total
          current_page
          last_page
          per_page
          has_more_pages
        }
      }
    }
  ''';

  static const String _cacheBookDetailMutation = '''
    mutation CacheBookDetail(\$workKey: String!) {
      cacheBookDetail(workKey: \$workKey) {
        $_bookFields
      }
    }
  ''';

  static const String _bookDetailQuery = '''
    query BookDetail(\$id: ID, \$workKey: String, \$refresh: Boolean) {
      bookDetail(id: \$id, workKey: \$workKey, refresh: \$refresh) {
        $_bookFields
      }
    }
  ''';

  Future<SearchBooksResult> searchBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
  }) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_searchBooksQuery),
        variables: _buildSearchVariables(
          query: query,
          subject: subject,
          subjectId: subjectId,
          language: language,
          sort: sort,
          page: page,
          perPage: perPage,
        ),
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    return _parseSearchPayload(result, 'searchBooks');
  }

  Future<SearchBooksResult> searchAndCacheBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
    bool forceRemote = false,
  }) async {
    final variables = _buildSearchVariables(
      query: query,
      subject: subject,
      subjectId: subjectId,
      language: language,
      sort: sort,
      page: page,
      perPage: perPage,
    );
    variables['force_remote'] = forceRemote;

    final result = await _client.mutate(
      MutationOptions(
        document: gql(_searchAndCacheBooksMutation),
        variables: variables,
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    return _parseSearchPayload(result, 'searchAndCacheBooks');
  }

  Future<List<SubjectModel>> getSubjects({
    String? search,
    int limit = 20,
  }) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_subjectsQuery),
        variables: {
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          'limit': limit,
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    _throwIfException(result);

    final rawList = result.data?['subjects'] as List<dynamic>? ?? const [];
    return rawList
        .map((item) => SubjectModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<BookModel>> getRecommendedBooks({int limit = 10}) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_recommendedBooksQuery),
        variables: {'limit': limit},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    _throwIfException(result);

    final rawList = result.data?['recommendedBooks'] as List<dynamic>? ?? const [];
    return rawList
        .map((item) => BookModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<SearchBooksResult> getRecommendationList({
    RecommendationType type = RecommendationType.genre,
    int page = 1,
    int perPage = 10,
  }) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_recommendationBooksQuery),
        variables: {
          'type': type.apiValue,
          'page': page,
          'per_page': perPage,
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    return _parseSearchPayload(result, 'recommendationBooks');
  }

  Future<BookModel?> cacheBookDetail(String workKey) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_cacheBookDetailMutation),
        variables: {'workKey': workKey},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    _throwIfException(result);

    final rawBook = result.data?['cacheBookDetail'];
    if (rawBook is! Map) {
      return null;
    }

    return BookModel.fromJson(Map<String, dynamic>.from(rawBook));
  }

  Future<BookModel?> getBookDetail({
    int? id,
    String? workKey,
    bool refresh = false,
  }) async {
    final cleanWorkKey = workKey?.trim();
    final result = await _client.query(
      QueryOptions(
        document: gql(_bookDetailQuery),
        variables: <String, dynamic>{
          if (id != null && id > 0) 'id': id.toString(),
          if (cleanWorkKey != null && cleanWorkKey.isNotEmpty)
            'workKey': cleanWorkKey,
          'refresh': refresh,
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    _throwIfException(result);

    final rawBook = result.data?['bookDetail'];
    if (rawBook is! Map) {
      return null;
    }

    return BookModel.fromJson(Map<String, dynamic>.from(rawBook));
  }

  Map<String, dynamic> _buildSearchVariables({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    required BookSearchSort sort,
    required int page,
    required int perPage,
  }) {
    final cleanQuery = query?.trim();
    final cleanSubject = subject?.trim();
    final cleanSubjectId = subjectId?.trim();
    final cleanLanguage = language?.trim();

    return <String, dynamic>{
      if (cleanQuery != null && cleanQuery.isNotEmpty) 'query': cleanQuery,
      if (cleanSubject != null && cleanSubject.isNotEmpty) 'subject': cleanSubject,
      if (cleanSubjectId != null && cleanSubjectId.isNotEmpty)
        'subject_id': cleanSubjectId,
      if (cleanLanguage != null && cleanLanguage.isNotEmpty)
        'language': cleanLanguage,
      'sort': sort.apiValue,
      'page': page,
      'per_page': perPage,
    };
  }

  SearchBooksResult _parseSearchPayload(QueryResult result, String rootField) {
    _throwIfException(result);

    final payload = result.data?[rootField];
    if (payload is! Map) {
      throw const BookRepositoryException('Respons pencarian dari server kosong.');
    }

    final rawBooks = payload['data'] as List<dynamic>? ?? const [];
    final rawPaginator = payload['paginatorInfo'];

    return SearchBooksResult(
      books: rawBooks
          .map((item) => BookModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      paginatorInfo: rawPaginator is Map
          ? SearchPaginatorInfo.fromJson(Map<String, dynamic>.from(rawPaginator))
          : const SearchPaginatorInfo(),
    );
  }

  void _throwIfException(QueryResult result) {
    if (!result.hasException) {
      return;
    }

    final exception = result.exception;
    final graphqlErrors = exception?.graphqlErrors ?? const [];
    if (graphqlErrors.isEmpty) {
      final linkException = exception?.linkException;
      if (linkException?.originalException is TimeoutException) {
        throw const BookRepositoryException(
          'Waktu pencarian habis. Silakan muat ulang.',
        );
      }
      throw const BookRepositoryException(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu muat ulang.',
      );
    }

    final message = graphqlErrors.first.message;
    if (message.toLowerCase().contains('unauthenticated')) {
      throw const BookRepositoryException(
        'Sesi berakhir atau belum masuk. Silakan login terlebih dahulu.',
      );
    }

    throw BookRepositoryException(message);
  }
}

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  return BookRepository(ref.read(graphQLClientProvider).value);
});

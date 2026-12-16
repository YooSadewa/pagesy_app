import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/book_search_screen.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_session_screen.dart';

class _FakeSessionRepoForSearch extends ReadingSessionRepository {
  _FakeSessionRepoForSearch()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  String? startedBookId;

  ReadingStreakProgress get _progress => const ReadingStreakProgress(
        todayDurationSeconds: 0,
        streakThresholdSeconds: 600,
        isStreakSafe: false,
        secondsToStreak: 600,
        progressPercentage: 0,
      );

  @override
  Future<ActiveReadingSessionPayload> fetchActive() async {
    return ActiveReadingSessionPayload(session: null, streakProgress: _progress);
  }

  @override
  Future<ActiveReadingSessionPayload> start(String bookId) async {
    startedBookId = bookId;
    return ActiveReadingSessionPayload(
      session: ReadingSession(
        id: '99',
        state: ReadingSessionState.active,
        startPage: 0,
        endPage: null,
        elapsedSeconds: 0,
        pagesRead: 0,
        minutesPerPage: 0,
        bookId: bookId,
        bookTitle: 'Sapiens',
        bookAuthor: 'Yuval Noah Harari',
        coverUrl: null,
        pageCount: 512,
      ),
      streakProgress: _progress,
    );
  }
}

class _FakeBookRepository extends BookRepository {
  _FakeBookRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  final List<String> calls = [];
  bool lastForceRemote = false;
  String? lastQuery;
  String? lastSubjectId;
  String? lastReadingStatus;
  BookSearchSort? lastSort;

  @override
  Future<List<SubjectModel>> getSubjects({
    String? search,
    int limit = 20,
  }) async {
    calls.add('subjects');
    return const [
      SubjectModel(id: '10', name: 'Sejarah', booksCount: 5),
      SubjectModel(id: '20', name: 'Filosofi', booksCount: 3),
    ];
  }

  @override
  Future<SearchBooksResult> searchBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    String? readingStatus,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
  }) async {
    calls.add('searchBooks');
    lastQuery = query;
    lastSubjectId = subjectId;
    lastReadingStatus = readingStatus;
    lastSort = sort;

    return SearchBooksResult(
      books: [
        BookModel.fromJson({
          'id': '1',
          'book_api_key': '/works/OL1W',
          'title': 'Sapiens',
          'isbn_10': '0062316095',
          'isbn_13': '9780062316097',
          'book_rate': 4.8,
          'page_count': 512,
          'first_publish_year': 2014,
          'authors': [
            {'author_name': 'Yuval Noah Harari'},
          ],
          'subjects': [
            {'id': '10', 'name': 'Sejarah'},
          ],
          'user_book': {
            'id': '99',
            'status': 'READING',
            'currentPage': 120,
            'isFavorite': true,
            'isPinned': false,
          },
        }),
      ],
      paginatorInfo: const SearchPaginatorInfo(
        total: 1,
        currentPage: 1,
        lastPage: 1,
        perPage: 10,
        hasMorePages: false,
      ),
    );
  }

  @override
  Future<SearchBooksResult> searchAndCacheBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    String? readingStatus,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
    bool forceRemote = false,
  }) async {
    calls.add('searchAndCacheBooks');
    lastQuery = query;
    lastSubjectId = subjectId;
    lastReadingStatus = readingStatus;
    lastSort = sort;
    lastForceRemote = forceRemote;

    return SearchBooksResult(
      books: [
        BookModel.fromJson({
          'id': '2',
          'book_api_key': '/works/OL2W',
          'title': 'Atomic Habits',
          'isbn_10': '0735211299',
          'isbn_13': '9780735211292',
          'book_rate': 4.9,
          'page_count': 320,
          'first_publish_year': 2018,
          'authors': [
            {'author_name': 'James Clear'},
          ],
          'subjects': [
            {'id': '20', 'name': 'Filosofi'},
          ],
        }),
      ],
      paginatorInfo: const SearchPaginatorInfo(
        total: 1,
        currentPage: 1,
        lastPage: 1,
        perPage: 10,
        hasMorePages: false,
      ),
    );
  }

  @override
  Future<List<BookModel>> getRecommendedBooks({int limit = 10}) async {
    calls.add('recommendedBooks');
    return [
      BookModel.fromJson({
        'id': '1',
        'book_api_key': '/works/OL1W',
        'title': 'Sapiens',
        'isbn_10': '0062316095',
        'isbn_13': '9780062316097',
        'book_rate': 4.8,
        'page_count': 512,
        'first_publish_year': 2014,
        'authors': [
          {'author_name': 'Yuval Noah Harari'},
        ],
        'subjects': [
          {'id': '10', 'name': 'Sejarah'},
        ],
      }),
    ];
  }
}

class _EmptyThenSuccessRepository extends _FakeBookRepository {
  bool shouldFailTimeout = true;

  @override
  Future<List<BookModel>> getRecommendedBooks({int limit = 10}) async {
    calls.add('recommendedBooks');
    if (shouldFailTimeout) {
      throw const BookRepositoryException(
        'Waktu pencarian habis. Silakan muat ulang.',
      );
    }

    return const [];
  }

  @override
  Future<SearchBooksResult> searchBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    String? readingStatus,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
  }) async {
    calls.add('searchBooks');
    if (shouldFailTimeout) {
      throw const BookRepositoryException(
        'Waktu pencarian habis. Silakan muat ulang.',
      );
    }

    return const SearchBooksResult(
      books: [],
      paginatorInfo: SearchPaginatorInfo(),
    );
  }
}

void main() {
  test('BookModel.fromJson memetakan field GraphQL dengan aman', () {
    final book = BookModel.fromJson({
      'id': '42',
      'book_api_key': '/works/OL42W',
      'title': 'Filosofi Teras',
      'cover_id': '12345',
      'cover_url': 'https://covers.openlibrary.org/b/id/12345-M.jpg',
      'isbn_10': '6232463033',
      'isbn_13': '9786232463034',
      'book_rate': 4.8,
      'page_count': 346,
      'first_publish_year': 2019,
      'authors': [
        {'author_name': 'Henry Manampiring'},
      ],
      'subjects': [
        {'id': '2', 'name': 'Filosofi'},
      ],
      'user_book': {
        'id': '7',
        'status': 'READING',
        'currentPage': 142,
        'isFavorite': true,
        'isPinned': false,
      },
    });

    expect(book.id, 42);
    expect(book.primaryAuthor, 'Henry Manampiring');
    expect(book.primaryCategory, 'Filosofi');
    expect(book.resolvedCoverUrl, 'https://covers.openlibrary.org/b/id/12345-M.jpg');
    expect(book.userBook?.status, 'READING');
    expect(book.userBook?.currentPage, 142);
  });

  Map<String, dynamic> fakeHomeData() => <String, dynamic>{
    'user': {'id': '1', 'name': 'Budi', 'username': 'budi', 'avatarPath': null},
    'streak': {'currentStreak': 4},
    'unreadNotificationsCount': 2,
  };

  testWidgets('SearchScreen memuat rekomendasi dan menjalankan pencarian tanpa chips/discovery', (tester) async {
    final fakeRepo = _FakeBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(fakeRepo),
          homeDataProvider.overrideWith((ref) async => fakeHomeData()),
        ],
        child: const MaterialApp(
          home: SearchScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Halo, budi'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    expect(fakeRepo.calls, isNot(contains('subjects')));
    expect(fakeRepo.calls, contains('recommendedBooks'));
    expect(find.text('Pencarian Populer'), findsNothing);
    expect(find.text('Jelajahi Kategori'), findsNothing);
    expect(find.text('Semua'), findsNothing);
    expect(find.text('Sapiens'), findsWidgets);
    expect(find.text('Yuval Noah Harari'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Atomic Habits');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(fakeRepo.calls, contains('searchAndCacheBooks'));
    expect(fakeRepo.lastQuery, 'Atomic Habits');
    expect(find.text('Atomic Habits'), findsWidgets);
    expect(find.text('James Clear'), findsOneWidget);
    expect(find.textContaining('Open Library'), findsNothing);
  });

  testWidgets('SearchScreen menampilkan tombol Muat Ulang saat timeout atau data kosong', (tester) async {
    final repo = _EmptyThenSuccessRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(repo),
          homeDataProvider.overrideWith((ref) async => fakeHomeData()),
        ],
        child: const MaterialApp(
          home: SearchScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Waktu pencarian habis. Silakan muat ulang.'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsWidgets);
    expect(find.textContaining('Open Library'), findsNothing);

    repo.shouldFailTimeout = false;
    final reloadBtn = find.text('Muat Ulang').first;
    await tester.ensureVisible(reloadBtn);
    await tester.pumpAndSettle();
    await tester.tap(reloadBtn);
    await tester.pumpAndSettle();

    expect(find.text('Waktu pencarian habis. Silakan muat ulang.'), findsNothing);
    expect(find.text('Buku Tidak Ditemukan'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);
  });

  testWidgets('SearchScreen mendukung filter Kategori, Status Baca, Urutkan, dan hint penulis', (tester) async {
    final fakeRepo = _FakeBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(fakeRepo),
          homeDataProvider.overrideWith((ref) async => fakeHomeData()),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cari judul buku atau nama penulis...'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();

    expect(fakeRepo.calls, contains('subjects'));
    expect(find.text('Sejarah'), findsWidgets);
    expect(find.text('Sedang Dibaca'), findsOneWidget);

    await tester.tap(find.text('Sejarah').last);
    await tester.tap(find.text('Sedang Dibaca'));
    await tester.tap(find.text('Rating Tertinggi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(fakeRepo.calls, contains('searchBooks'));
    expect(fakeRepo.lastSubjectId, '10');
    expect(fakeRepo.lastReadingStatus, 'READING');
    expect(fakeRepo.lastSort, BookSearchSort.highestRating);
    expect(find.text('Kategori: Sejarah'), findsOneWidget);
    expect(find.text('Status: Sedang Dibaca'), findsOneWidget);
  });

  testWidgets('SearchScreen tombol Mulai Baca menavigasi ke SessionScreen', (tester) async {
    final fakeRepo = _FakeBookRepository();
    final fakeSessionRepo = _FakeSessionRepoForSearch();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(fakeRepo),
          homeDataProvider.overrideWith((ref) async => fakeHomeData()),
          readingSessionRepositoryProvider.overrideWithValue(fakeSessionRepo),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final startButton = find.text('Mulai Baca').first;
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SessionScreen), findsOneWidget);
    expect(fakeSessionRepo.startedBookId, '1');
  });
}

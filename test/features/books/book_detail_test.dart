import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/widgets/book_status_badge.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/book_detail_screen.dart';

class _FakeDetailBookRepository extends BookRepository {
  _FakeDetailBookRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  final List<String> calls = [];
  bool failNextDetail = false;

  final BookModel _storedBook = BookModel.fromJson({
    'id': '101',
    'book_api_key': '/works/OL101W',
    'title': 'Atomic Habits',
    'cover_id': '10521270',
    'isbn_10': '0735211299',
    'isbn_13': '9780735211292',
    'book_rate': 4.9,
    'description': 'Perubahan kecil yang memberikan hasil luar biasa.',
    'language': 'en',
    'page_count': 320,
    'publisher': 'Avery',
    'first_publish_year': 2018,
    'authors': [
      {'author_name': 'James Clear'},
    ],
    'subjects': [
      {'id': '1', 'name': 'Self-Improvement'},
      {'id': '2', 'name': 'Psikologi'},
      {'id': '3', 'name': 'Produktivitas'},
      {'id': '4', 'name': 'Kebiasaan'},
      {'id': '5', 'name': 'Pengembangan Diri'},
      {'id': '6', 'name': 'Subjek Keenam'},
    ],
    'user_book': {
      'id': '501',
      'status': 'READING',
      'currentPage': 80,
      'isFavorite': true,
      'isPinned': false,
      'estimatedDate': '2026-12-30',
    },
  });

  @override
  Future<BookModel?> getBookDetail({
    int? id,
    String? workKey,
    bool refresh = false,
  }) async {
    calls.add('getBookDetail(id=$id,workKey=$workKey,refresh=$refresh)');
    if (failNextDetail) {
      failNextDetail = false;
      throw const BookRepositoryException('Koneksi gagal saat memuat detail.');
    }
    return _storedBook;
  }
}

class _CompletedBookRepository extends BookRepository {
  _CompletedBookRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  @override
  Future<BookModel?> getBookDetail({
    int? id,
    String? workKey,
    bool refresh = false,
  }) async {
    return BookModel.fromJson({
      'id': '77',
      'book_api_key': '/works/OL77W',
      'title': 'Bumi Manusia',
      'page_count': 535,
      'first_publish_year': 1980,
      'authors': [
        {'author_name': 'Pramoedya Ananta Toer'},
      ],
      'subjects': [
        {'id': '1', 'name': 'Sastra'},
      ],
      'user_book': {
        'id': '900',
        'status': 'COMPLETED',
        'currentPage': 535,
        'isFavorite': true,
        'isPinned': true,
      },
    });
  }
}

void main() {
  test('BookModel helper getters memformat ISBN, bahasa, dan cover besar', () {
    final openLibraryPlaceholder = BookModel.fromJson({
      'id': '5',
      'book_api_key': '/works/OL5W',
      'title': 'Dummy',
      'cover_id': '998877',
      'isbn_10': 'OL-OL5W',
      'isbn_13': null,
      'language': 'id',
    });

    expect(openLibraryPlaceholder.displayIsbn10, '-');
    expect(openLibraryPlaceholder.displayIsbn13, '-');
    expect(openLibraryPlaceholder.displayLanguage, 'Indonesia');
    expect(
      openLibraryPlaceholder.resolvedLargeCoverUrl,
      'https://covers.openlibrary.org/b/id/998877-L.jpg',
    );
  });

  testWidgets('BookStatusBadge menampilkan label New, Progres, dan Selesai', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              BookStatusBadge(status: 'NEW'),
              BookStatusBadge(status: 'READING'),
              BookStatusBadge(status: 'COMPLETED'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('New'), findsOneWidget);
    expect(find.text('Progres'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
  });

  testWidgets('BookDetailScreen memuat dan menampilkan detail buku dari backend',
      (tester) async {
    final repo = _FakeDetailBookRepository();
    BookModel? syncedBook;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          home: BookDetailScreen(
            bookId: 101,
            workKey: '/works/OL101W',
            onBookUpdated: (updated) => syncedBook = updated,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      repo.calls,
      contains('getBookDetail(id=101,workKey=/works/OL101W,refresh=false)'),
    );
    expect(find.text('Atomic Habits'), findsWidgets);
    expect(find.text('Avery'), findsOneWidget);
    expect(find.text('Inggris'), findsOneWidget);
    expect(find.text('0735211299'), findsOneWidget);
    expect(find.text('9780735211292'), findsOneWidget);
    expect(
      find.text('Perubahan kecil yang memberikan hasil luar biasa.'),
      findsOneWidget,
    );
    expect(find.text('Halaman 80 dari 320'), findsOneWidget);
    expect(find.text('Pengembangan Diri'), findsOneWidget);
    expect(find.text('Subjek Keenam'), findsNothing);
    expect(syncedBook?.id, 101);
  });

  testWidgets('BookDetailScreen menampilkan error dan bisa muat ulang saat gagal',
      (tester) async {
    final repo = _FakeDetailBookRepository()..failNextDetail = true;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: BookDetailScreen(bookId: 101),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Koneksi gagal saat memuat detail.'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);

    await tester.tap(find.text('Muat Ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Atomic Habits'), findsWidgets);
    expect(find.text('Koneksi gagal saat memuat detail.'), findsNothing);
  });

  testWidgets('BookDetailScreen menampilkan status Selesai dan tombol Baca Ulang', (
    tester,
  ) async {
    final repo = _CompletedBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [bookRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: BookDetailScreen(bookId: 77, workKey: '/works/OL77W'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Selesai Dibaca'), findsOneWidget);
    expect(find.text('Baca Ulang'), findsWidgets);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/favorite_books_screen.dart';

class _FakeFavoriteBookRepository extends BookRepository {
  _FakeFavoriteBookRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  int? lastBookId;
  bool? lastIsFavorite;

  @override
  Future<List<UserBookFavoriteItem>> getFavoriteBooks({
    String? search,
    String? status,
  }) async {
    return [
      UserBookFavoriteItem(
        id: '10',
        status: 'READING',
        currentPage: 45,
        isFavorite: true,
        isPinned: false,
        book: const BookModel(
          id: 55,
          bookApiKey: '/works/OL55W',
          isbn: '9789799731234',
          title: 'Bumi Manusia',
          coverId: '',
          firstPublishYear: 1980,
          language: 'id',
          description: 'Novel sejarah Indonesia',
          pageCount: 535,
          publisher: 'Hasta Mitra',
          authors: ['Pramoedya Ananta Toer'],
        ),
      ),
    ];
  }

  @override
  Future<bool> setBookFavorite({
    required int bookId,
    required bool isFavorite,
  }) async {
    lastBookId = bookId;
    lastIsFavorite = isFavorite;
    return isFavorite;
  }
}

void main() {
  testWidgets(
    'FavoriteBooksScreen menyediakan tombol ikon hapus favorit dan menghapus buku saat ditekan',
    (tester) async {
      final repo = _FakeFavoriteBookRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [bookRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: FavoriteBooksScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Bumi Manusia'), findsWidgets);
      final removeIcon = find.byIcon(Icons.delete_outline_rounded);
      expect(removeIcon, findsOneWidget);

      await tester.ensureVisible(removeIcon);
      await tester.pumpAndSettle();
      await tester.tap(removeIcon);
      await tester.pumpAndSettle();

      expect(repo.lastBookId, 55);
      expect(repo.lastIsFavorite, isFalse);
      expect(find.text('Bumi Manusia'), findsNothing);
      expect(find.text('Bumi Manusia dihapus dari favorit'), findsOneWidget);
    },
  );
}

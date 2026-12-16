import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/recommendation_books_screen.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';

class _FakeRecommendationRepository extends BookRepository {
  _FakeRecommendationRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  final List<RecommendationType> requestedTypes = [];

  @override
  Future<SearchBooksResult> getRecommendationList({
    RecommendationType type = RecommendationType.genre,
    int page = 1,
    int perPage = 10,
  }) async {
    requestedTypes.add(type);

    final isGenre = type == RecommendationType.genre;
    return SearchBooksResult(
      books: [
        BookModel.fromJson({
          'id': isGenre ? '101' : '202',
          'book_api_key': isGenre ? '/works/OL101W' : '/works/OL202W',
          'title': isGenre ? 'Filosofi Teras' : 'Laut Bercerita',
          'book_rate': isGenre ? 4.8 : 4.9,
          'page_count': isGenre ? 320 : 380,
          'first_publish_year': 2019,
          'authors': [
            {
              'author_name':
                  isGenre ? 'Henry Manampiring' : 'Leila S. Chudori',
            },
          ],
          'subjects': [
            {'id': '1', 'name': isGenre ? 'Filosofi' : 'Fiksi'},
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
}

void main() {
  testWidgets(
    'HomeScreen Lihat Semua opens separate Genre and Trend recommendation screens without tabs',
    (tester) async {
      final fakeRepo = _FakeRecommendationRepository();
      final fakeHomeData = <String, dynamic>{
        'user': {
          'id': '1',
          'name': 'Budi',
          'username': 'budi',
        },
        'streak': {
          'currentStreak': 3,
          'longestStreak': 5,
          'revivalQuotaRemaining': 2,
        },
        'readingBooks': [],
        'genreRecommendations': [
          {
            'id': '101',
            'book_api_key': '/works/OL101W',
            'title': 'Filosofi Teras',
            'page_count': 320,
            'book_rate': 4.8,
            'authors': [
              {'author_name': 'Henry Manampiring'},
            ],
            'subjects': [
              {'id': '1', 'name': 'Filosofi'},
            ],
          },
        ],
        'trendRecommendations': [
          {
            'id': '202',
            'book_api_key': '/works/OL202W',
            'title': 'Laut Bercerita',
            'page_count': 380,
            'book_rate': 4.9,
            'authors': [
              {'author_name': 'Leila S. Chudori'},
            ],
            'subjects': [
              {'id': '2', 'name': 'Fiksi'},
            ],
          },
        ],
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeDataProvider.overrideWith((ref) async => fakeHomeData),
            bookRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final seeAllButtons = find.text('Lihat Semua');
      expect(seeAllButtons, findsNWidgets(2));

      // Tap Lihat Semua pada section Genre
      await tester.tap(seeAllButtons.first);
      await tester.pumpAndSettle();

      expect(find.byType(RecommendationBooksScreen), findsOneWidget);
      expect(fakeRepo.requestedTypes, [RecommendationType.genre]);
      expect(find.text(RecommendationType.genre.title), findsOneWidget);
      expect(find.text('Filosofi Teras'), findsOneWidget);
      expect(find.text('Henry Manampiring'), findsOneWidget);
      expect(find.text('320 Hal'), findsOneWidget);

      expect(find.text('Untuk Kamu'), findsOneWidget);
      expect(find.text('Genre'), findsOneWidget);
      expect(find.text('Trend'), findsOneWidget);
      expect(find.text('Baru'), findsOneWidget);

      await tester.tap(find.text('Untuk Kamu'));
      await tester.pumpAndSettle();
      expect(fakeRepo.requestedTypes, [
        RecommendationType.genre,
        RecommendationType.forYou,
      ]);

      await tester.tap(find.text('Baru'));
      await tester.pumpAndSettle();
      expect(fakeRepo.requestedTypes, [
        RecommendationType.genre,
        RecommendationType.forYou,
        RecommendationType.newest,
      ]);

      // Kembali ke Home lalu tap Lihat Semua pada section Trend
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      final trendSeeAll = find.text('Lihat Semua').last;
      await tester.ensureVisible(trendSeeAll);
      await tester.pumpAndSettle();
      await tester.tap(trendSeeAll);
      await tester.pumpAndSettle();

      expect(find.byType(RecommendationBooksScreen), findsOneWidget);
      expect(
        fakeRepo.requestedTypes,
        [
          RecommendationType.genre,
          RecommendationType.forYou,
          RecommendationType.newest,
          RecommendationType.trend,
        ],
      );
      expect(find.text(RecommendationType.trend.title), findsOneWidget);
      expect(find.text('Laut Bercerita'), findsOneWidget);
      expect(find.text('Leila S. Chudori'), findsOneWidget);
      expect(find.text('380 Hal'), findsOneWidget);
    },
  );
}

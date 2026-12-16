import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';
import 'package:pagesy_frontend/features/notifications/data/notification_repository.dart';

class _FakeHomeNotificationRepository extends NotificationRepository {
  _FakeHomeNotificationRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  bool reviveCalled = false;

  @override
  Future<ReviveStreakResult> reviveStreak({String? timezone}) async {
    reviveCalled = true;
    return const ReviveStreakResult(
      success: true,
      message: 'Streak 5 hari berhasil dihidupkan kembali!',
      currentStreak: 5,
      longestStreak: 5,
      revivalQuotaRemaining: 2,
    );
  }
}

void main() {
  testWidgets(
    'HomeScreen menampilkan tombol Hidupkan Kembali Streak saat at risk dan badge notifikasi',
    (tester) async {
      final notifRepo = _FakeHomeNotificationRepository();

      final fakeHomeData = <String, dynamic>{
        'user': {'id': '1', 'name': 'Sari', 'username': 'sari'},
        'streak': {
          'currentStreak': 0,
          'longestStreak': 5,
          'previousStreak': 5,
          'revivalQuotaRemaining': 3,
          'isAtRisk': true,
          'canRevive': true,
          'revivalDeadline': '2026-12-14T23:59:59+07:00',
        },
        'unreadNotificationsCount': 1,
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
            'user_book': {'id': '10', 'status': 'NEW', 'isFavorite': false},
          },
        ],
        'trendRecommendations': [],
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeDataProvider.overrideWith((ref) async => fakeHomeData),
            notificationRepositoryProvider.overrideWithValue(notifRepo),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('At Risk'), findsOneWidget);
      expect(find.text('Streak 5 Hari Terancam!'), findsOneWidget);
      expect(find.text('Hidupkan Kembali Streak'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);

      await tester.tap(find.text('Hidupkan Kembali Streak'));
      await tester.pumpAndSettle();

      expect(notifRepo.reviveCalled, isTrue);
    },
  );
}

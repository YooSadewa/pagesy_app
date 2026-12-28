import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';
import 'package:pagesy_frontend/features/notifications/data/notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHomeNotificationRepository extends NotificationRepository {
  _FakeHomeNotificationRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  bool reviveCalled = false;
  bool acknowledgeCalled = false;
  String? markedReadId;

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

  @override
  Future<ReviveStreakResult> acknowledgeStreakReset({String? timezone}) async {
    acknowledgeCalled = true;
    return const ReviveStreakResult(
      success: true,
      message: 'Notifikasi reset streak telah dikonfirmasi.',
      currentStreak: 0,
      longestStreak: 5,
      revivalQuotaRemaining: 0,
    );
  }

  @override
  Future<void> markAsRead(String id) async {
    markedReadId = id;
  }
}

void main() {
  testWidgets(
    'HomeScreen menampilkan modal wajib (tidak bisa ditutup) untuk revival saat at risk dengan kuota tersedia',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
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
          'atRiskSince': '2026-12-14',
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
      expect(find.text('Streak Kamu Padam!'), findsOneWidget);
      expect(find.text('Sisa Kuota Revival: 3/3'), findsOneWidget);
      expect(find.text('Gunakan Kuota Revival'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);

      // Tap di luar dialog tidak menutup modal (barrierDismissible: false)
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Streak Kamu Padam!'), findsOneWidget);

      await tester.tap(find.text('Gunakan Kuota Revival'));
      await tester.pumpAndSettle();

      expect(notifRepo.reviveCalled, isTrue);
    },
  );

  testWidgets(
    'HomeScreen menampilkan modal informasi reset ke 0 jika at risk dan kuota revival habis (0/3)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final notifRepo = _FakeHomeNotificationRepository();

      final fakeHomeData = <String, dynamic>{
        'user': {'id': '1', 'name': 'Sari', 'username': 'sari'},
        'streak': {
          'currentStreak': 0,
          'longestStreak': 5,
          'previousStreak': 5,
          'revivalQuotaRemaining': 0,
          'isAtRisk': true,
          'canRevive': false,
          'revivalDeadline': '2026-12-14T23:59:59+07:00',
          'atRiskSince': '2026-12-14',
        },
        'unreadNotificationsCount': 1,
        'readingBooks': [],
        'genreRecommendations': [],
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

      expect(find.text('Streak Direset ke 0'), findsOneWidget);
      expect(find.text('Kuota Revival Habis (0/3)'), findsOneWidget);
      expect(find.text('Mengerti'), findsOneWidget);

      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();

      expect(notifRepo.acknowledgeCalled, isTrue);
      expect(find.text('Streak Direset ke 0'), findsNothing);
    },
  );

  testWidgets(
    'HomeScreen menampilkan modal streak hangus jika expiredStreakNotice belum dibaca',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final notifRepo = _FakeHomeNotificationRepository();

      final fakeHomeData = <String, dynamic>{
        'user': {'id': '1', 'name': 'Sari', 'username': 'sari'},
        'streak': {
          'currentStreak': 0,
          'longestStreak': 6,
          'previousStreak': 0,
          'revivalQuotaRemaining': 2,
          'isAtRisk': false,
          'canRevive': false,
        },
        'expiredStreakNotice': {
          'id': '99',
          'type': 'STREAK_EXPIRED',
          'title': 'Streak Direset ke 0',
          'message':
              'Streak 6 harimu telah hangus dan direset ke 0 karena batas waktu revival sudah berakhir.',
          'isRead': false,
          'data': {
            'previousStreak': 6,
            'revivalQuotaRemaining': 2,
            'canRevive': false,
          },
        },
        'unreadNotificationsCount': 1,
        'readingBooks': [],
        'genreRecommendations': [],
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

      expect(find.text('Streak Hangus & Direset ke 0'), findsOneWidget);
      expect(find.text('Mengerti'), findsOneWidget);

      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();

      expect(notifRepo.markedReadId, '99');
      expect(find.text('Streak Hangus & Direset ke 0'), findsNothing);
    },
  );

  testWidgets(
    'HomeScreen menampilkan status Streak Padam saat belum membaca 10 menit hari ini (H+1)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      final fakeHomeData = <String, dynamic>{
        'user': {'id': '1', 'name': 'Sari', 'username': 'sari'},
        'streak': {
          'currentStreak': 5,
          'longestStreak': 5,
          'previousStreak': 0,
          'revivalQuotaRemaining': 3,
          'isAtRisk': false,
          'canRevive': false,
        },
        'streakProgress': {
          'today_duration_seconds': 0,
          'streak_threshold_seconds': 600,
          'is_streak_safe': false,
          'seconds_to_streak': 600,
          'progress_percentage': 0.0,
        },
        'unreadNotificationsCount': 0,
        'readingBooks': [],
        'genreRecommendations': [],
        'trendRecommendations': [],
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeDataProvider.overrideWith((ref) async => fakeHomeData),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Streak Padam'), findsOneWidget);
      expect(find.text('5 Hari Beruntun'), findsOneWidget);
      expect(find.text('Streak Kamu Padam!'), findsNothing);
      expect(find.text('Streak Direset ke 0'), findsNothing);
    },
  );
}

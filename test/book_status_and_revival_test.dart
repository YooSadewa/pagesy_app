import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/widgets/book_status_badge.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/book_detail_screen.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';
import 'package:pagesy_frontend/features/notifications/data/notification_repository.dart';
import 'package:pagesy_frontend/features/notifications/presentation/notifications_screen.dart';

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

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository()
    : super(
        GraphQLClient(
          link: HttpLink('http://localhost/pagesy'),
          cache: GraphQLCache(store: InMemoryStore()),
        ),
      );

  bool reviveCalled = false;

  @override
  Future<List<UserNotificationItem>> fetchNotifications({
    bool unreadOnly = false,
    int limit = 20,
  }) async {
    return [
      UserNotificationItem(
        id: '1',
        type: 'STREAK_AT_RISK',
        title: 'Streak Membacamu Sedang At Risk!',
        message: 'Streak 5 harimu terancam hangus! Hidupkan kembali sekarang.',
        isRead: false,
        createdAt: DateTime.now(),
        previousStreak: 5,
        revivalQuotaRemaining: 3,
        canRevive: true,
      ),
    ];
  }

  @override
  Future<void> markAsRead(String id) async {}

  @override
  Future<ReviveStreakResult> reviveStreak({
    String timezone = 'Asia/Jakarta',
  }) async {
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

  testWidgets(
    'HomeScreen menampilkan tombol Hidupkan Kembali Streak saat at risk dan badge notifikasi',
    (tester) async {
      final notifRepo = _FakeNotificationRepository();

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
      expect(find.text('1'), findsOneWidget); // unread notification badge
      expect(find.text('New'), findsOneWidget); // book status badge on home

      await tester.tap(find.text('Hidupkan Kembali Streak'));
      await tester.pumpAndSettle();

      expect(notifRepo.reviveCalled, isTrue);
    },
  );

  testWidgets(
    'NotificationsScreen menampilkan notifikasi streak at risk dengan CTA revival',
    (tester) async {
      final notifRepo = _FakeNotificationRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(notifRepo),
            homeDataProvider.overrideWith(
              (ref) async => <String, dynamic>{
                'streak': {'canRevive': true},
              },
            ),
          ],
          child: const MaterialApp(home: NotificationsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Streak Membacamu Sedang At Risk!'), findsOneWidget);
      expect(find.text('Hidupkan Kembali Streak'), findsOneWidget);

      await tester.tap(find.text('Hidupkan Kembali Streak'));
      await tester.pumpAndSettle();

      expect(notifRepo.reviveCalled, isTrue);
    },
  );
}

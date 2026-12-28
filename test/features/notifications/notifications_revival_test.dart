import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/notifications/data/notification_repository.dart';
import 'package:pagesy_frontend/features/notifications/presentation/notifications_screen.dart';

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
      UserNotificationItem(
        id: '2',
        type: 'FRIEND_REQUEST_RECEIVED',
        title: 'Permintaan Pertemanan Baru',
        message: 'Rina (@rina) mengirim permintaan pertemanan kepadamu.',
        isRead: false,
        createdAt: DateTime.now(),
      ),
    ];
  }

  @override
  Future<void> markAsRead(String id) async {}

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
      expect(find.text('Permintaan Pertemanan Baru'), findsOneWidget);
      expect(find.text('Hidupkan Kembali Streak'), findsOneWidget);

      await tester.tap(find.text('Hidupkan Kembali Streak'));
      await tester.pumpAndSettle();

      expect(notifRepo.reviveCalled, isTrue);
    },
  );
}

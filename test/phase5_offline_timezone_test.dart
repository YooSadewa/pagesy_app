import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart' hide NetworkException;
import 'package:pagesy_frontend/core/error/app_exception.dart';
import 'package:pagesy_frontend/core/utils/timezone_helper.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/offline_reading_queue_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_summary_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OfflineFailingRepo extends ReadingSessionRepository {
  _OfflineFailingRepo()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  @override
  Future<ReadingSessionSummary> complete(String sessionId, int endPage) async {
    throw NetworkException('Tidak dapat terhubung ke server.');
  }

  @override
  Future<ReadingSessionSummary> syncOffline({
    required String clientSessionUuid,
    required String bookId,
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    required int startPage,
    required int endPage,
    String? timezone,
  }) async {
    throw NetworkException('Masih offline.');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 5: DeviceTimezoneResolver', () {
    test('maps current timezone & UTC and formats GraphQL DateTime', () {
      expect(
        DeviceTimezoneResolver.resolve(DateTime.utc(2026, 12, 16, 12, 0)),
        'UTC',
      );
      expect(DeviceTimezoneResolver.currentTimezone(), isNotEmpty);
      expect(
        DeviceTimezoneResolver.formatGraphQLDateTime(
          DateTime(2026, 12, 16, 9, 5, 3),
        ),
        '2026-12-16 09:05:03',
      );
    });
  });

  group('Phase 5: OfflineReadingQueueService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists snapshot, preserves queue on NetworkException, and auto-syncs on connectivity restore', () async {
      var failNetwork = true;
      var syncedCallbackCount = 0;
      final executedTypes = <OfflineActionType>[];
      final connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(connectivityController.close);

      final service1 = OfflineReadingQueueService(
        connectivityStream: connectivityController.stream,
        actionExecutor: (action) async {
          if (failNetwork) {
            throw NetworkException('Offline');
          }
          executedTypes.add(action.type);
        },
        onSynced: () => syncedCallbackCount++,
      );

      final now = DateTime(2026, 12, 16, 10, 0, 0);
      await service1.saveActiveSnapshot(
        OfflineActiveSessionSnapshot(
          sessionId: '55',
          clientSessionUuid: 'uuid-55',
          bookId: '7',
          bookTitle: 'Buku Offline',
          bookAuthor: 'Penulis',
          startPage: 10,
          state: ReadingSessionState.paused,
          elapsedSeconds: 320,
          startTime: now.subtract(const Duration(minutes: 6)),
          savedAt: now,
          timezone: 'Asia/Makassar',
        ),
      );

      await service1.enqueuePause('55', timezone: 'Asia/Makassar');
      await service1.enqueueResume('55', timezone: 'Asia/Makassar');
      await service1.enqueueSyncOfflineSession(
        clientSessionUuid: 'uuid-55',
        bookId: '7',
        startTime: now.subtract(const Duration(minutes: 6)),
        endTime: now,
        durationSeconds: 320,
        startPage: 10,
        endPage: 22,
        relatedSessionId: '55',
        timezone: 'Asia/Makassar',
      );

      final pendingBefore = await service1.getPendingActions();
      expect(pendingBefore.length, 1);
      expect(pendingBefore.first.type, OfflineActionType.syncOffline);

      final syncedOffline = await service1.syncPendingActions();
      expect(syncedOffline, 0);
      expect((await service1.getPendingActions()).length, 1);
      expect(syncedCallbackCount, 0);

      final service2 = OfflineReadingQueueService(
        connectivityStream: connectivityController.stream,
        actionExecutor: (action) async {
          if (failNetwork) {
            throw NetworkException('Offline');
          }
          executedTypes.add(action.type);
        },
        onSynced: () => syncedCallbackCount++,
      );
      service2.startListening();
      addTearDown(service2.dispose);

      final restoredSnapshot = await service2.loadActiveSnapshot();
      expect(restoredSnapshot, isNotNull);
      expect(restoredSnapshot!.clientSessionUuid, 'uuid-55');
      expect(restoredSnapshot.elapsedSeconds, 320);

      failNetwork = false;
      connectivityController.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(executedTypes, [OfflineActionType.syncOffline]);
      expect(syncedCallbackCount, 1);
      expect(await service2.getPendingActions(), isEmpty);
    });
  });

  group('Phase 5: ReadingSummaryScreen offline fallback', () {
    testWidgets('saves completed session into local offline queue on NetworkException', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(connectivityController.close);

      final offlineRepo = _OfflineFailingRepo();
      final queueService = OfflineReadingQueueService(
        repository: offlineRepo,
        connectivityStream: connectivityController.stream,
      );

      final session = ReadingSession(
        id: '99',
        state: ReadingSessionState.pendingSummary,
        startPage: 5,
        endPage: null,
        elapsedSeconds: 600,
        pagesRead: 0,
        minutesPerPage: 0,
        startTime: DateTime(2026, 12, 16, 8, 0, 0),
        endTime: DateTime(2026, 12, 16, 8, 10, 0),
        bookId: '3',
        bookTitle: 'Laskar Pelangi',
        bookAuthor: 'Andrea Hirata',
        coverUrl: null,
        pageCount: 250,
      );

      final summary = ReadingSessionSummary(
        session: session,
        userName: 'Tono',
        durationMinutes: 10,
        pagesRead: 0,
        minutesPerPage: 0,
        suggestedEndPage: 20,
        bookCompleted: false,
        clientSessionUuid: 'offline-uuid-99',
        streak: const ReadingStreak(currentStreak: 2, longestStreak: 5),
        streakProgress: const ReadingStreakProgress(
          todayDurationSeconds: 600,
          streakThresholdSeconds: 600,
          isStreakSafe: true,
          secondsToStreak: 0,
          progressPercentage: 100.0,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(offlineRepo),
            offlineReadingQueueServiceProvider.overrideWithValue(queueService),
            homeDataProvider.overrideWith(
              (ref) async => <String, dynamic>{
                'user': {'id': '1', 'name': 'Tono', 'username': 'tono'},
                'streak': {'currentStreak': 2},
                'readingBooks': [],
                'genreRecommendations': [],
                'trendRecommendations': [],
                'unreadNotificationsCount': 0,
              },
            ),
          ],
          child: MaterialApp(home: ReadingSummaryScreen(summary: summary)),
        ),
      );

      await tester.pumpAndSettle();

      final saveBtn = find.text('Simpan & Kembali ke Beranda');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Koneksi terputus. Sesi tersimpan lokal & akan disinkronkan otomatis saat online.',
        ),
        findsOneWidget,
      );

      final queued = await queueService.getPendingActions();
      expect(queued.length, 1);
      expect(queued.first.clientSessionUuid, 'offline-uuid-99');
      expect(queued.first.endPage, 20);
      expect(queued.first.durationSeconds, 600);
    });
  });
}

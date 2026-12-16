import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagesy_frontend/core/error/app_exception.dart';
import 'package:pagesy_frontend/features/reading_session/data/offline_reading_queue_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
}

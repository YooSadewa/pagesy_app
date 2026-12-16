import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/utils/timezone_helper.dart';
import '../../home/data/home_service.dart';
import '../../profile/data/profile_repository.dart';
import 'reading_session_models.dart';
import 'reading_session_repository.dart';

String generateClientSessionUuid([Random? random]) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int start, int end) => bytes
      .sublist(start, end)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();

  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

enum OfflineActionType { pause, resume, complete, syncOffline }

class OfflineReadingAction {
  final String id;
  final OfflineActionType type;
  final String? sessionId;
  final String? clientSessionUuid;
  final String? bookId;
  final DateTime? startTime;
  final DateTime? endTime;
  final int? durationSeconds;
  final int? startPage;
  final int? endPage;
  final String timezone;
  final DateTime createdAt;

  OfflineReadingAction({
    required this.id,
    required this.type,
    this.sessionId,
    this.clientSessionUuid,
    this.bookId,
    this.startTime,
    this.endTime,
    this.durationSeconds,
    this.startPage,
    this.endPage,
    required this.timezone,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'session_id': sessionId,
    'client_session_uuid': clientSessionUuid,
    'book_id': bookId,
    'start_time': startTime?.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'duration_seconds': durationSeconds,
    'start_page': startPage,
    'end_page': endPage,
    'timezone': timezone,
    'created_at': createdAt.toIso8601String(),
  };

  factory OfflineReadingAction.fromJson(Map<String, dynamic> json) {
    final typeName = (json['type'] ?? '').toString();
    final type = OfflineActionType.values.firstWhere(
      (v) => v.name == typeName,
      orElse: () => OfflineActionType.syncOffline,
    );

    return OfflineReadingAction(
      id: (json['id'] ?? generateClientSessionUuid()).toString(),
      type: type,
      sessionId: json['session_id']?.toString(),
      clientSessionUuid: json['client_session_uuid']?.toString(),
      bookId: json['book_id']?.toString(),
      startTime: json['start_time'] != null
          ? DateTime.tryParse(json['start_time'].toString())
          : null,
      endTime: json['end_time'] != null
          ? DateTime.tryParse(json['end_time'].toString())
          : null,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      startPage: (json['start_page'] as num?)?.toInt(),
      endPage: (json['end_page'] as num?)?.toInt(),
      timezone: (json['timezone'] ?? DeviceTimezoneResolver.defaultTimezone)
          .toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class OfflineActiveSessionSnapshot {
  final String sessionId;
  final String clientSessionUuid;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? coverUrl;
  final int? pageCount;
  final int startPage;
  final ReadingSessionState state;
  final int elapsedSeconds;
  final DateTime startTime;
  final DateTime savedAt;
  final String timezone;

  const OfflineActiveSessionSnapshot({
    required this.sessionId,
    required this.clientSessionUuid,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    this.coverUrl,
    this.pageCount,
    required this.startPage,
    required this.state,
    required this.elapsedSeconds,
    required this.startTime,
    required this.savedAt,
    required this.timezone,
  });

  int currentElapsedSeconds([DateTime? now]) {
    if (state != ReadingSessionState.active) {
      return elapsedSeconds;
    }
    final delta = (now ?? DateTime.now()).difference(savedAt).inSeconds;
    return elapsedSeconds + (delta > 0 ? delta : 0);
  }

  ReadingSession toReadingSession([DateTime? now]) {
    return ReadingSession(
      id: sessionId,
      state: state,
      startPage: startPage,
      endPage: null,
      elapsedSeconds: currentElapsedSeconds(now),
      pagesRead: 0,
      minutesPerPage: 0,
      startTime: startTime,
      endTime: null,
      bookId: bookId,
      bookTitle: bookTitle,
      bookAuthor: bookAuthor,
      coverUrl: coverUrl,
      pageCount: pageCount,
    );
  }

  Map<String, dynamic> toJson() => {
    'session_id': sessionId,
    'client_session_uuid': clientSessionUuid,
    'book_id': bookId,
    'book_title': bookTitle,
    'book_author': bookAuthor,
    'cover_url': coverUrl,
    'page_count': pageCount,
    'start_page': startPage,
    'state': state.name,
    'elapsed_seconds': elapsedSeconds,
    'start_time': startTime.toIso8601String(),
    'saved_at': savedAt.toIso8601String(),
    'timezone': timezone,
  };

  factory OfflineActiveSessionSnapshot.fromJson(Map<String, dynamic> json) {
    final stateName = (json['state'] ?? '').toString();
    final state = ReadingSessionState.values.firstWhere(
      (s) => s.name == stateName,
      orElse: () => ReadingSessionState.paused,
    );

    return OfflineActiveSessionSnapshot(
      sessionId: (json['session_id'] ?? '').toString(),
      clientSessionUuid:
          (json['client_session_uuid'] ?? generateClientSessionUuid())
              .toString(),
      bookId: (json['book_id'] ?? '').toString(),
      bookTitle: (json['book_title'] ?? '').toString(),
      bookAuthor: (json['book_author'] ?? '').toString(),
      coverUrl: json['cover_url']?.toString(),
      pageCount: (json['page_count'] as num?)?.toInt(),
      startPage: (json['start_page'] as num?)?.toInt() ?? 0,
      state: state,
      elapsedSeconds: (json['elapsed_seconds'] as num?)?.toInt() ?? 0,
      startTime:
          DateTime.tryParse((json['start_time'] ?? '').toString()) ??
          DateTime.now(),
      savedAt:
          DateTime.tryParse((json['saved_at'] ?? '').toString()) ??
          DateTime.now(),
      timezone: (json['timezone'] ?? DeviceTimezoneResolver.defaultTimezone)
          .toString(),
    );
  }
}

typedef OfflineActionExecutor =
    Future<void> Function(OfflineReadingAction action);

class OfflineReadingQueueService {
  static const String queueStorageKey = 'pagesy_offline_reading_queue_v1';
  static const String snapshotStorageKey =
      'pagesy_offline_active_session_v1';

  final ReadingSessionRepository? repository;
  final Future<SharedPreferences> Function()? prefsProvider;
  final Stream<List<ConnectivityResult>>? connectivityStream;
  final OfflineActionExecutor? actionExecutor;
  final VoidCallback? onSynced;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Future<int>? _inFlightSync;

  OfflineReadingQueueService({
    this.repository,
    this.prefsProvider,
    this.connectivityStream,
    this.actionExecutor,
    this.onSynced,
  });

  Future<SharedPreferences?> _getPrefs() async {
    try {
      return await (prefsProvider ?? SharedPreferences.getInstance)();
    } catch (_) {
      return null;
    }
  }

  void startListening() {
    if (_connectivitySub != null) return;
    try {
      final stream =
          connectivityStream ?? Connectivity().onConnectivityChanged;
      _connectivitySub = stream.listen((results) {
        final hasConnection = results.any((r) => r != ConnectivityResult.none);
        if (hasConnection) {
          unawaited(syncPendingActions());
        }
      });
    } catch (_) {
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  Future<void> saveActiveSnapshot(OfflineActiveSessionSnapshot snapshot) async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(snapshotStorageKey, jsonEncode(snapshot.toJson()));
  }

  Future<OfflineActiveSessionSnapshot?> loadActiveSnapshot() async {
    final prefs = await _getPrefs();
    final raw = prefs?.getString(snapshotStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return OfflineActiveSessionSnapshot.fromJson(decoded);
      }
      if (decoded is Map) {
        return OfflineActiveSessionSnapshot.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) {
      await clearActiveSnapshot();
    }
    return null;
  }

  Future<void> clearActiveSnapshot() async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.remove(snapshotStorageKey);
  }

  Future<List<OfflineReadingAction>> getPendingActions() async {
    final prefs = await _getPrefs();
    final raw = prefs?.getString(queueStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((item) => OfflineReadingAction.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveQueue(List<OfflineReadingAction> queue) async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(
      queueStorageKey,
      jsonEncode(queue.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> enqueuePause(String sessionId, {String? timezone}) async {
    final queue = await getPendingActions();
    queue.add(
      OfflineReadingAction(
        id: generateClientSessionUuid(),
        type: OfflineActionType.pause,
        sessionId: sessionId,
        timezone: timezone ?? DeviceTimezoneResolver.currentTimezone(),
        createdAt: DateTime.now(),
      ),
    );
    await _saveQueue(queue);
  }

  Future<void> enqueueResume(String sessionId, {String? timezone}) async {
    final queue = await getPendingActions();
    queue.add(
      OfflineReadingAction(
        id: generateClientSessionUuid(),
        type: OfflineActionType.resume,
        sessionId: sessionId,
        timezone: timezone ?? DeviceTimezoneResolver.currentTimezone(),
        createdAt: DateTime.now(),
      ),
    );
    await _saveQueue(queue);
  }

  Future<void> enqueueComplete(
    String sessionId,
    int endPage, {
    String? timezone,
  }) async {
    final queue = await getPendingActions();
    queue.removeWhere(
      (item) =>
          item.sessionId == sessionId &&
          item.type == OfflineActionType.complete,
    );
    queue.add(
      OfflineReadingAction(
        id: generateClientSessionUuid(),
        type: OfflineActionType.complete,
        sessionId: sessionId,
        endPage: endPage,
        timezone: timezone ?? DeviceTimezoneResolver.currentTimezone(),
        createdAt: DateTime.now(),
      ),
    );
    await _saveQueue(queue);
  }

  Future<void> enqueueSyncOfflineSession({
    required String clientSessionUuid,
    required String bookId,
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    required int startPage,
    required int endPage,
    String? relatedSessionId,
    String? timezone,
  }) async {
    final queue = await getPendingActions();
    queue.removeWhere(
      (item) =>
          item.clientSessionUuid == clientSessionUuid ||
          (relatedSessionId != null && item.sessionId == relatedSessionId),
    );
    queue.add(
      OfflineReadingAction(
        id: generateClientSessionUuid(),
        type: OfflineActionType.syncOffline,
        sessionId: relatedSessionId,
        clientSessionUuid: clientSessionUuid,
        bookId: bookId,
        startTime: startTime,
        endTime: endTime,
        durationSeconds: durationSeconds,
        startPage: startPage,
        endPage: endPage,
        timezone: timezone ?? DeviceTimezoneResolver.currentTimezone(),
        createdAt: DateTime.now(),
      ),
    );
    await _saveQueue(queue);
  }

  Future<int> syncPendingActions() {
    final existing = _inFlightSync;
    if (existing != null) return existing;

    final future = _runSync().whenComplete(() {
      _inFlightSync = null;
    });
    _inFlightSync = future;
    return future;
  }

  Future<int> _runSync() async {
    final queue = await getPendingActions();
    if (queue.isEmpty) return 0;

    final remaining = List<OfflineReadingAction>.from(queue);
    int syncedCount = 0;

    while (remaining.isNotEmpty) {
      final action = remaining.first;
      try {
        await _executeAction(action);
        remaining.removeAt(0);
        syncedCount++;
        await _saveQueue(remaining);
      } on NetworkException {
        break;
      } on UnauthorizedException {
        break;
      } on ValidationException catch (e) {
        debugPrint('OfflineReadingQueueService drop validation-rejected action ${action.id}: $e');
        remaining.removeAt(0);
        await _saveQueue(remaining);
      } on ServerException catch (e) {
        debugPrint('OfflineReadingQueueService drop server-rejected action ${action.id}: $e');
        remaining.removeAt(0);
        await _saveQueue(remaining);
      } catch (e) {
        debugPrint('OfflineReadingQueueService pause sync on unexpected error: $e');
        break;
      }
    }

    if (syncedCount > 0) {
      onSynced?.call();
    }

    return syncedCount;
  }

  Future<void> _executeAction(OfflineReadingAction action) async {
    final executor = actionExecutor;
    if (executor != null) {
      await executor(action);
      return;
    }

    final repo = repository;
    if (repo == null) {
      throw StateError('ReadingSessionRepository belum tersedia untuk sinkronisasi.');
    }

    switch (action.type) {
      case OfflineActionType.pause:
        if (action.sessionId != null) {
          await repo.pause(action.sessionId!);
        }
        break;
      case OfflineActionType.resume:
        if (action.sessionId != null) {
          await repo.resume(action.sessionId!);
        }
        break;
      case OfflineActionType.complete:
        if (action.sessionId != null && action.endPage != null) {
          await repo.complete(action.sessionId!, action.endPage!);
        }
        break;
      case OfflineActionType.syncOffline:
        final uuid = action.clientSessionUuid;
        final bookId = action.bookId;
        final startTime = action.startTime;
        final endTime = action.endTime;
        final duration = action.durationSeconds;
        final startPage = action.startPage;
        final endPage = action.endPage;
        if (uuid != null &&
            bookId != null &&
            startTime != null &&
            endTime != null &&
            duration != null &&
            startPage != null &&
            endPage != null) {
          await repo.syncOffline(
            clientSessionUuid: uuid,
            bookId: bookId,
            startTime: startTime,
            endTime: endTime,
            durationSeconds: duration,
            startPage: startPage,
            endPage: endPage,
            timezone: action.timezone,
          );
        }
        break;
    }
  }
}

final offlineReadingQueueServiceProvider =
    Provider<OfflineReadingQueueService>((ref) {
  final repo = ref.watch(readingSessionRepositoryProvider);
  final service = OfflineReadingQueueService(
    repository: repo,
    onSynced: () {
      ref.invalidate(homeDataProvider);
      ref.invalidate(profileOverviewProvider(null));
    },
  );
  service.startListening();
  unawaited(service.syncPendingActions());
  ref.onDispose(service.dispose);
  return service;
});

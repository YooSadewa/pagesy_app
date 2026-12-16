import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart' hide NetworkException;
import 'package:pagesy_frontend/core/error/app_exception.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/offline_reading_queue_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_summary_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSessionRepository extends ReadingSessionRepository {
  _RecordingSessionRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  bool completeCalled = false;

  @override
  Future<ReadingSessionSummary> complete(String sessionId, int endPage) async {
    completeCalled = true;
    throw UnimplementedError();
  }
}

class _OfflineFailingSessionRepository extends ReadingSessionRepository {
  _OfflineFailingSessionRepository()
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

ReadingSessionSummary _buildSummary({
  required int startPage,
  required int suggestedEndPage,
  int? pageCount = 300,
}) {
  return ReadingSessionSummary(
    session: ReadingSession(
      id: '10',
      state: ReadingSessionState.pendingSummary,
      startPage: startPage,
      endPage: null,
      elapsedSeconds: 900,
      pagesRead: 0,
      minutesPerPage: 0,
      bookId: '1',
      bookTitle: 'Atomic Habits',
      bookAuthor: 'James Clear',
      coverUrl: null,
      pageCount: pageCount,
    ),
    userName: 'Budi',
    durationMinutes: 15,
    pagesRead: 0,
    minutesPerPage: 0,
    suggestedEndPage: suggestedEndPage,
    bookCompleted: false,
    streak: const ReadingStreak(currentStreak: 3, longestStreak: 5),
    streakProgress: const ReadingStreakProgress(
      todayDurationSeconds: 900,
      streakThresholdSeconds: 600,
      isStreakSafe: true,
      secondsToStreak: 0,
      progressPercentage: 100,
    ),
  );
}

void main() {
  testWidgets(
    'ReadingSummaryScreen menolak endPage < startPage dan tidak memanggil complete',
    (tester) async {
      final repo = _RecordingSessionRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: ReadingSummaryScreen(
              summary: _buildSummary(startPage: 50, suggestedEndPage: 50),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '40');
      await tester.pump();

      final saveButton = find.text('Simpan & Kembali ke Beranda');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();

      expect(repo.completeCalled, isFalse);
      expect(
        find.text('Halaman terakhir tidak boleh lebih kecil dari halaman awal (50).'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ReadingSummaryScreen menolak endPage > pageCount dan tidak memanggil complete',
    (tester) async {
      final repo = _RecordingSessionRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: ReadingSummaryScreen(
              summary: _buildSummary(
                startPage: 50,
                suggestedEndPage: 50,
                pageCount: 300,
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '350');
      await tester.pump();

      final saveButton = find.text('Simpan & Kembali ke Beranda');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();

      expect(repo.completeCalled, isFalse);
      expect(
        find.text('Halaman terakhir tidak boleh melebihi total halaman buku (300).'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ReadingSummaryScreen menampilkan insight perbandingan rata-rata pribadi',
    (tester) async {
      final summary = ReadingSessionSummary(
        session: ReadingSession(
          id: '10',
          state: ReadingSessionState.completed,
          startPage: 20,
          endPage: 40,
          elapsedSeconds: 900,
          pagesRead: 20,
          minutesPerPage: 0.8,
          bookId: '1',
          bookTitle: 'Deep Work',
          bookAuthor: 'Cal Newport',
          coverUrl: null,
          pageCount: 296,
        ),
        userName: 'Budi',
        durationMinutes: 15,
        pagesRead: 20,
        minutesPerPage: 0.8,
        suggestedEndPage: 40,
        bookCompleted: false,
        avgDurationMinutes: 25.0,
        avgPagesRead: 16.0,
        avgMinutesPerPage: 1.5,
        comparisonMessage: '47% lebih cepat dari rata-ratamu',
        streak: const ReadingStreak(currentStreak: 4, longestStreak: 6),
        streakProgress: const ReadingStreakProgress(
          todayDurationSeconds: 900,
          streakThresholdSeconds: 600,
          isStreakSafe: true,
          secondsToStreak: 0,
          progressPercentage: 100,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: ReadingSummaryScreen(summary: summary)),
        ),
      );

      expect(find.text('47% lebih cepat dari rata-ratamu'), findsOneWidget);
      expect(
        find.text('Rata-ratamu: 25.0 mnt/sesi • 16.0 hal/sesi'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ReadingSummaryScreen menyimpan sesi ke antrean lokal saat NetworkException',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(connectivityController.close);

      final offlineRepo = _OfflineFailingSessionRepository();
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
    },
  );
}

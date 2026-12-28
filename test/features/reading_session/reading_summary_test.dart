import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart' hide NetworkException;
import 'package:pagesy_frontend/core/error/app_exception.dart';
import 'package:pagesy_frontend/core/widgets/app_header.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/profile/data/profile_repository.dart';
import 'package:pagesy_frontend/features/reading_session/data/offline_reading_queue_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_session_screen.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_summary_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSessionRepository extends ReadingSessionRepository {
  _RecordingSessionRepository({
    this.activeSession,
    this.bookHistory = const [],
    this.throwOfflineOnFinish = false,
  }) : super(
         GraphQLClient(
           link: HttpLink('http://localhost/pagesy'),
           cache: GraphQLCache(store: InMemoryStore()),
         ),
       );

  ReadingSession? activeSession;
  final List<ReadingBookHistoryItem> bookHistory;
  final bool throwOfflineOnFinish;

  bool finishCalled = false;
  bool completeCalled = false;
  int? completedEndPage;
  String? startedBookId;

  @override
  Future<ActiveReadingSessionPayload> fetchActive() async {
    return ActiveReadingSessionPayload(
      session: activeSession,
      streakProgress: const ReadingStreakProgress(
        todayDurationSeconds: 900,
        streakThresholdSeconds: 600,
        isStreakSafe: true,
        secondsToStreak: 0,
        progressPercentage: 100,
      ),
    );
  }

  @override
  Future<List<ReadingBookHistoryItem>> fetchBookHistory({String? status}) async {
    return bookHistory;
  }

  @override
  Future<ActiveReadingSessionPayload> start(String bookId) async {
    startedBookId = bookId;
    final started = ReadingSession(
      id: '77',
      state: ReadingSessionState.active,
      startPage: 20,
      endPage: null,
      elapsedSeconds: 0,
      pagesRead: 0,
      minutesPerPage: 0,
      bookId: bookId,
      bookTitle: 'Atomic Habits',
      bookAuthor: 'James Clear',
      coverUrl: null,
      pageCount: 300,
    );
    activeSession = started;
    return ActiveReadingSessionPayload(
      session: started,
      streakProgress: const ReadingStreakProgress(
        todayDurationSeconds: 0,
        streakThresholdSeconds: 600,
        isStreakSafe: false,
        secondsToStreak: 600,
        progressPercentage: 0,
      ),
    );
  }

  @override
  Future<ReadingSessionSummary> finish(String sessionId) async {
    finishCalled = true;
    if (throwOfflineOnFinish) {
      throw NetworkException('Tidak dapat terhubung ke server.');
    }
    return ReadingSessionSummary(
      session: activeSession!,
      userName: 'Budi',
      durationMinutes: 15,
      pagesRead: 0,
      minutesPerPage: 0,
      suggestedEndPage: activeSession!.startPage,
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

  @override
  Future<ReadingSessionSummary> complete(String sessionId, int endPage) async {
    completeCalled = true;
    completedEndPage = endPage;
    if (throwOfflineOnFinish) {
      throw NetworkException('Tidak dapat terhubung ke server.');
    }
    final base = activeSession!;
    final completed = ReadingSession(
      id: base.id,
      state: ReadingSessionState.completed,
      startPage: base.startPage,
      endPage: endPage,
      elapsedSeconds: base.elapsedSeconds,
      pagesRead: endPage - base.startPage,
      minutesPerPage: 0.75,
      bookId: base.bookId,
      bookTitle: base.bookTitle,
      bookAuthor: base.bookAuthor,
      coverUrl: base.coverUrl,
      pageCount: base.pageCount,
    );
    return ReadingSessionSummary(
      session: completed,
      userName: 'Budi',
      durationMinutes: 15,
      pagesRead: endPage - base.startPage,
      minutesPerPage: 0.75,
      suggestedEndPage: endPage,
      bookCompleted: false,
      comparisonMessage: 'Mantap! Konsisten membaca.',
      streak: const ReadingStreak(currentStreak: 4, longestStreak: 5),
      streakProgress: const ReadingStreakProgress(
        todayDurationSeconds: 900,
        streakThresholdSeconds: 600,
        isStreakSafe: true,
        secondsToStreak: 0,
        progressPercentage: 100,
      ),
    );
  }
}

ReadingSession _buildActiveSession({
  int startPage = 50,
  int elapsedSeconds = 900,
  int? pageCount = 300,
}) {
  return ReadingSession(
    id: '10',
    state: ReadingSessionState.active,
    startPage: startPage,
    endPage: null,
    elapsedSeconds: elapsedSeconds,
    pagesRead: 0,
    minutesPerPage: 0,
    startTime: DateTime(2026, 12, 16, 8, 0, 0),
    bookId: '1',
    bookTitle: 'Atomic Habits',
    bookAuthor: 'James Clear',
    coverUrl: null,
    pageCount: pageCount,
  );
}

void main() {
  testWidgets(
    'SessionScreen stop-session meminta total halaman dibaca dulu lalu membuka halaman penyemangat setelah submit',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _RecordingSessionRepository(
        activeSession: _buildActiveSession(startPage: 50, pageCount: 300),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(repo),
            homeDataProvider.overrideWith(
              (ref) async => <String, dynamic>{
                'user': {'id': '1', 'name': 'Budi', 'username': 'budi'},
                'streak': {'currentStreak': 4},
                'readingBooks': [],
                'genreRecommendations': [],
                'trendRecommendations': [],
                'unreadNotificationsCount': 0,
              },
            ),
            profileOverviewProvider(null).overrideWith(
              (ref) async => throw UnimplementedError(),
            ),
          ],
          child: const MaterialApp(home: SessionScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.text('Halo, budi'), findsOneWidget);

      // Tap Hentikan Sesi -> masuk ke form input total halaman sambil stopwatch berjalan
      await tester.ensureVisible(find.text('Hentikan Sesi'));
      await tester.tap(find.text('Hentikan Sesi'));
      await tester.pumpAndSettle();

      expect(find.text('Total Halaman yang Dibaca'), findsOneWidget);
      expect(find.text('Waktu Terus Berjalan Hingga Submit'), findsOneWidget);

      // Tolak jika melebihi sisa halaman buku (50 + 300 = 350 > 300)
      await tester.enterText(find.byType(TextField), '300');
      await tester.pump();
      await tester.ensureVisible(find.text('Submit Sesi'));
      await tester.tap(find.text('Submit Sesi'));
      await tester.pump();

      expect(repo.finishCalled, isFalse);
      expect(repo.completeCalled, isFalse);

      // Masukkan 20 halaman yang dibaca -> 50 + 20 = 70
      await tester.enterText(find.byType(TextField), '20');
      await tester.pump();
      expect(find.text('Progres: Hal. 50 → Hal. 70 (+20 hal)'), findsOneWidget);

      await tester.ensureVisible(find.text('Submit Sesi'));
      await tester.tap(find.text('Submit Sesi'));
      await tester.pumpAndSettle();

      expect(repo.finishCalled, isTrue);
      expect(repo.completeCalled, isTrue);
      expect(repo.completedEndPage, 70);

      // Setelah submit, muncul halaman penyemangat beserta detail sesinya
      expect(find.byType(ReadingSummaryScreen), findsOneWidget);
      expect(find.text('Sesi Selesai!'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
    },
  );

  testWidgets(
    'SessionScreen saat idle menampilkan Riwayat Baca Semua Buku dan bisa langsung lanjut baca',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _RecordingSessionRepository(
        activeSession: null,
        bookHistory: const [
          ReadingBookHistoryItem(
            userBookId: '11',
            status: 'READING',
            currentPage: 20,
            bookId: '1',
            bookTitle: 'Atomic Habits',
            bookAuthor: 'James Clear',
            pageCount: 300,
          ),
          ReadingBookHistoryItem(
            userBookId: '12',
            status: 'COMPLETED',
            currentPage: 250,
            bookId: '2',
            bookTitle: 'Filosofi Teras',
            bookAuthor: 'Henry Manampiring',
            pageCount: 250,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(repo),
            homeDataProvider.overrideWith(
              (ref) async => <String, dynamic>{
                'user': {'id': '1', 'name': 'Budi', 'username': 'budi'},
                'streak': {'currentStreak': 4},
                'readingBooks': [],
                'genreRecommendations': [],
                'trendRecommendations': [],
                'unreadNotificationsCount': 2,
              },
            ),
          ],
          child: const MaterialApp(home: SessionScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.text('Halo, budi'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Atomic Habits'), findsOneWidget);
      expect(find.text('Filosofi Teras'), findsOneWidget);
      expect(find.text('Lanjut Baca'), findsOneWidget);
      expect(find.text('Baca Lagi'), findsOneWidget);

      await tester.tap(find.text('Lanjut Baca'));
      await tester.pumpAndSettle();

      expect(repo.startedBookId, '1');
      expect(find.text('Membaca Sekarang'), findsOneWidget);
    },
  );

  testWidgets(
    'ReadingSummaryScreen menampilkan penyemangat dan insight perbandingan rata-rata pribadi',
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
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
    },
  );

  testWidgets(
    'SessionScreen menyimpan sesi ke antrean lokal saat NetworkException saat submit',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(connectivityController.close);

      final offlineRepo = _RecordingSessionRepository(
        activeSession: ReadingSession(
          id: '99',
          state: ReadingSessionState.active,
          startPage: 5,
          endPage: null,
          elapsedSeconds: 600,
          pagesRead: 0,
          minutesPerPage: 0,
          startTime: DateTime(2026, 12, 16, 8, 0, 0),
          bookId: '3',
          bookTitle: 'Laskar Pelangi',
          bookAuthor: 'Andrea Hirata',
          coverUrl: null,
          pageCount: 250,
        ),
        throwOfflineOnFinish: true,
      );
      final queueService = OfflineReadingQueueService(
        repository: offlineRepo,
        connectivityStream: connectivityController.stream,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(offlineRepo),
            offlineReadingQueueServiceProvider.overrideWithValue(queueService),
            homeDataProvider.overrideWith(
              (ref) async => <String, dynamic>{
                'user': {'id': '1', 'name': 'Budi', 'username': 'budi'},
                'streak': {'currentStreak': 4},
                'readingBooks': [],
                'genreRecommendations': [],
                'trendRecommendations': [],
                'unreadNotificationsCount': 0,
              },
            ),
          ],
          child: const MaterialApp(home: SessionScreen()),
        ),
      );

      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hentikan Sesi'));
      await tester.tap(find.text('Hentikan Sesi'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '15');
      await tester.pump();

      await tester.ensureVisible(find.text('Submit Sesi'));
      await tester.tap(find.text('Submit Sesi'));
      await tester.pumpAndSettle();

      expect(find.byType(ReadingSummaryScreen), findsOneWidget);
      expect(
        find.text(
          'Koneksi terputus. Sesi tersimpan lokal & akan disinkronkan otomatis saat online.',
        ),
        findsOneWidget,
      );

      final queued = await queueService.getPendingActions();
      expect(queued.length, 1);
      expect(queued.first.endPage, 20);
      expect(queued.first.durationSeconds, greaterThanOrEqualTo(600));
    },
  );
}

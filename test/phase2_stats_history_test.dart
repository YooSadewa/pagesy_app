import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/profile/data/account_model.dart';
import 'package:pagesy_frontend/features/profile/data/account_repository.dart';
import 'package:pagesy_frontend/features/profile/data/profile_repository.dart';
import 'package:pagesy_frontend/features/profile/presentation/user_profile_screen.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_history_screen.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_summary_screen.dart';

class _FakeHistoryRepository extends ReadingSessionRepository {
  _FakeHistoryRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  bool? lastIncludeAnomalies;

  @override
  Future<ReadingSessionHistoryResult> fetchHistory({
    String? bookId,
    bool includeAnomalies = true,
    int page = 1,
    int perPage = 20,
  }) async {
    lastIncludeAnomalies = includeAnomalies;
    final items = [
      ReadingSession(
        id: '1',
        state: ReadingSessionState.completed,
        startPage: 10,
        endPage: 30,
        elapsedSeconds: 1200,
        pagesRead: 20,
        minutesPerPage: 1.0,
        startTime: DateTime(2026, 12, 16, 19, 30),
        isExcludedStats: false,
        bookId: '101',
        bookTitle: 'Atomic Habits',
        bookAuthor: 'James Clear',
        coverUrl: null,
        pageCount: 320,
      ),
      if (includeAnomalies)
        ReadingSession(
          id: '2',
          state: ReadingSessionState.completed,
          startPage: 30,
          endPage: 80,
          elapsedSeconds: 15,
          pagesRead: 50,
          minutesPerPage: 0.1,
          startTime: DateTime(2026, 12, 15, 18, 00),
          isExcludedStats: true,
          anomalyReason: 'DURATION_TOO_SHORT',
          bookId: '101',
          bookTitle: 'Atomic Habits',
          bookAuthor: 'James Clear',
          coverUrl: null,
          pageCount: 320,
        ),
    ];
    return ReadingSessionHistoryResult(
      items: items,
      paginatorInfo: ReadingSessionPaginatorInfo(
        total: items.length,
        currentPage: 1,
        lastPage: 1,
        perPage: 20,
        hasMorePages: false,
      ),
    );
  }
}

void main() {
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
    'ReadingHistoryScreen menampilkan daftar histori, badge anomali, dan filter valid saja',
    (tester) async {
      final repo = _FakeHistoryRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingSessionRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: ReadingHistoryScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('2 sesi'), findsOneWidget);
      expect(find.text('Atomic Habits'), findsNWidgets(2));
      expect(
        find.textContaining('Anomali • Durasi terlalu singkat'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sesi Valid Saja'));
      await tester.pumpAndSettle();

      expect(repo.lastIncludeAnomalies, isFalse);
      expect(find.text('1 sesi'), findsOneWidget);
      expect(
        find.textContaining('Anomali • Durasi terlalu singkat'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'ProfileScreen menampilkan metrik Rata-rata Halaman/Hari, Konsistensi, dan tautan Riwayat Sesi',
    (tester) async {
      final profileData = ProfileData.fromJson({
        'myAccount': {
          'name': 'Budi Santoso',
          'username': 'budi',
          'bio': 'Pembaca aktif',
          'avatarPath': null,
        },
        'streak': {
          'currentStreak': 5,
          'longestStreak': 10,
          'previousStreak': 5,
          'revivalQuotaRemaining': 3,
          'isAtRisk': false,
          'canRevive': false,
        },
        'dailyTargetMinutes': 20,
        'averagePagesPerDay': 12.5,
        'averagePagesPerSession': 18.0,
        'weeklyConsistencyPercent': 25.0,
        'completedBooksThisYear': 4,
        'weeklyActivity': [
          {'day': 'Sen', 'minutes': 20},
          {'day': 'Sel', 'minutes': 25},
        ],
        'yearSummary': {
          'year': 2026,
          'totalMinutes': 300,
          'totalPages': 180,
          'growthPercent': 15.0,
          'monthlyTrend': [
            {'month': 'Des', 'hours': 5.0, 'pages': 180},
          ],
        },
        'pinnedBooks': [],
        'favoriteSummary': {'totalCount': 2, 'lastFavoriteTitle': 'Atomic Habits'},
        'yearlyGoal': {
          'year': 2026,
          'title': 'Target Baca 2026',
          'metricType': 'BOOKS',
          'periodType': 'YEARLY',
          'targetBooks': 12,
          'finishedBooks': 4,
          'booksThisMonth': 1,
          'currentValue': 4,
          'targetValue': 12,
          'onTrack': true,
          'estimatedCompletion': 'Des 2026',
        },
      });

      final historyRepo = _FakeHistoryRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileOverviewProvider(null).overrideWith((ref) async => profileData),
            myAccountProvider.overrideWith(
              (ref) async => const AccountModel(
                id: '1',
                name: 'Budi Santoso',
                username: 'budi',
                email: 'budi@example.com',
              ),
            ),
            readingSessionRepositoryProvider.overrideWithValue(historyRepo),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Rata-rata Halaman/Hari'), findsOneWidget);
      expect(find.text('12,5 hal'), findsOneWidget);
      expect(find.text('Konsistensi vs Minggu Lalu'), findsOneWidget);
      expect(find.text('+25,0%'), findsOneWidget);
      expect(find.text('Riwayat Sesi'), findsOneWidget);

      await tester.ensureVisible(find.text('Riwayat Sesi'));
      await tester.tap(find.text('Riwayat Sesi'));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Sesi Membaca'), findsOneWidget);
    },
  );
}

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

class _EmptyHistoryRepository extends ReadingSessionRepository {
  _EmptyHistoryRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  @override
  Future<ReadingSessionHistoryResult> fetchHistory({
    String? bookId,
    bool includeAnomalies = true,
    int page = 1,
    int perPage = 20,
  }) async {
    return const ReadingSessionHistoryResult(
      items: [],
      paginatorInfo: ReadingSessionPaginatorInfo(
        total: 0,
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

      final historyRepo = _EmptyHistoryRepository();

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

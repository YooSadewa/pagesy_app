import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_history_screen.dart';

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
}

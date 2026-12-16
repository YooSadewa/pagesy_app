import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:pagesy_frontend/features/friends/data/friends_service.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_summary_screen.dart';

class _FakeReadingSessionRepository extends ReadingSessionRepository {
  _FakeReadingSessionRepository()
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

class _FakeHttpClient extends http.BaseClient {
  final List<Map<String, dynamic>> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bodyBytes = await request.finalize().toBytes();
    final payload = jsonDecode(utf8.decode(bodyBytes)) as Map<String, dynamic>;
    requests.add(payload);

    final query = (payload['query'] as String?) ?? '';
    late final Map<String, dynamic> responseJson;

    if (query.contains('homeData') && !query.contains('user_id')) {
      responseJson = {
        'data': {
          'homeData': {
            'streak': {'currentStreak': 7},
            'unreadNotificationsCount': 4,
          },
        },
      };
    } else if (query.contains('me {')) {
      responseJson = {
        'data': {
          'me': {
            'id': '1',
            'name': 'Budi',
            'username': 'budi',
            'avatarPath': null,
          },
        },
      };
    } else {
      responseJson = {
        'errors': [
          {'message': 'Unexpected query arguments'},
        ],
      };
    }

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(responseJson))),
      200,
      headers: {'content-type': 'application/json'},
    );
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
      final repo = _FakeReadingSessionRepository();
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
      final repo = _FakeReadingSessionRepository();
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

  test(
    'FriendsService.headerInfo mengirim query homeData tanpa user_id dan membaca currentStreak',
    () async {
      final fakeHttp = _FakeHttpClient();
      final client = GraphQLClient(
        link: HttpLink('http://localhost/pagesy', httpClient: fakeHttp),
        cache: GraphQLCache(store: InMemoryStore()),
      );
      final service = FriendsService(client);

      final info = await service.headerInfo();

      expect(info.username, 'budi');
      expect(info.streak, 7);
      expect(info.unreadNotificationCount, 4);
      expect(fakeHttp.requests.length, 2);
      final homeQuery = fakeHttp.requests[1]['query'] as String;
      expect(homeQuery, contains('homeData'));
      expect(homeQuery, isNot(contains('user_id')));
    },
  );
}

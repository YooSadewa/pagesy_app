import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart' show GraphQLClient;

import '../../../core/network/graphql_client.dart';
import '../../../core/utils/timezone_helper.dart';
import 'reading_session_models.dart';

String get _timezone => DeviceTimezoneResolver.currentTimezone();

const _sessionFields = r'''
  id
  session_state
  start_time
  end_time
  start_page
  end_page
  elapsed_seconds
  pages_read
  minutes_per_page
  is_excluded_stats
  anomaly_reason
  book { id title cover_url page_count authors { author_name } }
''';

const _streakFields = r'''
  today_duration_seconds
  streak_threshold_seconds
  is_streak_safe
  seconds_to_streak
  progress_percentage
''';

const _activePayload = 'session { $_sessionFields } streak_progress { $_streakFields }';

const _summaryPayload = '''
  session { $_sessionFields }
  user_name
  duration_minutes
  pages_read
  minutes_per_page
  suggested_end_page
  book_completed
  avg_duration_minutes
  avg_pages_read
  avg_minutes_per_page
  comparison_message
  streak { currentStreak longestStreak }
  streak_progress { $_streakFields }
''';

class ReadingSessionRepository {
  final GraphQLClient _client;

  ReadingSessionRepository(this._client);

  Future<ActiveReadingSessionPayload> fetchActive() async {
    final data = await runGraphQL(
      _client,
      'query(\$tz: String) { activeReadingSession(timezone: \$tz) { $_activePayload } }',
      variables: {'tz': _timezone},
    );
    return ActiveReadingSessionPayload.fromJson(data['activeReadingSession']);
  }

  Future<ActiveReadingSessionPayload> start(String bookId) =>
      _activeMutation('startReadingSession', 'book_id', bookId);

  Future<ActiveReadingSessionPayload> pause(String sessionId) =>
      _activeMutation('pauseReadingSession', 'session_id', sessionId);

  Future<ActiveReadingSessionPayload> resume(String sessionId) =>
      _activeMutation('resumeReadingSession', 'session_id', sessionId);

  Future<ActiveReadingSessionPayload> reopen(String sessionId) =>
      _activeMutation('reopenReadingSession', 'session_id', sessionId);

  Future<ReadingSessionSummary> fetchSummary(String sessionId) async {
    final data = await runGraphQL(
      _client,
      'query(\$id: ID!, \$tz: String) { readingSessionSummary(session_id: \$id, timezone: \$tz) { $_summaryPayload } }',
      variables: {'id': sessionId, 'tz': _timezone},
    );
    return ReadingSessionSummary.fromJson(data['readingSessionSummary']);
  }

  Future<ReadingSessionSummary> finish(String sessionId) async {
    final data = await runGraphQL(
      _client,
      'mutation(\$id: ID!, \$tz: String) { finishReadingSession(session_id: \$id, timezone: \$tz) { $_summaryPayload } }',
      variables: {'id': sessionId, 'tz': _timezone},
      isMutation: true,
    );
    return ReadingSessionSummary.fromJson(data['finishReadingSession']);
  }

  Future<ReadingSessionSummary> complete(String sessionId, int endPage) async {
    final data = await runGraphQL(
      _client,
      'mutation(\$id: ID!, \$page: Int!, \$tz: String) { completeReadingSession(session_id: \$id, end_page: \$page, timezone: \$tz) { $_summaryPayload } }',
      variables: {'id': sessionId, 'page': endPage, 'tz': _timezone},
      isMutation: true,
    );
    return ReadingSessionSummary.fromJson(data['completeReadingSession']);
  }

  Future<void> cancel(String sessionId) async {
    await runGraphQL(
      _client,
      r'mutation($id: ID!) { cancelReadingSession(session_id: $id) { message } }',
      variables: {'id': sessionId},
      isMutation: true,
    );
  }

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
    final resolvedTz = timezone ?? _timezone;
    final data = await runGraphQL(
      _client,
      '''
      mutation(
        \$uuid: String!,
        \$bookId: ID!,
        \$startTime: DateTime!,
        \$endTime: DateTime!,
        \$duration: Int!,
        \$startPage: Int!,
        \$endPage: Int!,
        \$tz: String
      ) {
        syncOfflineReadingSession(
          client_session_uuid: \$uuid
          book_id: \$bookId
          start_time: \$startTime
          end_time: \$endTime
          duration: \$duration
          start_page: \$startPage
          end_page: \$endPage
          timezone: \$tz
        ) { $_summaryPayload }
      }
      ''',
      variables: {
        'uuid': clientSessionUuid,
        'bookId': bookId,
        'startTime': DeviceTimezoneResolver.formatGraphQLDateTime(startTime),
        'endTime': DeviceTimezoneResolver.formatGraphQLDateTime(endTime),
        'duration': durationSeconds,
        'startPage': startPage,
        'endPage': endPage,
        'tz': resolvedTz,
      },
      isMutation: true,
    );
    return ReadingSessionSummary.fromJson(data['syncOfflineReadingSession']);
  }

  Future<ReadingSessionHistoryResult> fetchHistory({
    String? bookId,
    bool includeAnomalies = true,
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await runGraphQL(
      _client,
      '''
      query(\$bookId: ID, \$includeAnomalies: Boolean, \$page: Int, \$perPage: Int) {
        readingSessionHistory(
          book_id: \$bookId
          include_anomalies: \$includeAnomalies
          page: \$page
          per_page: \$perPage
        ) {
          data { $_sessionFields }
          paginatorInfo {
            total
            current_page
            last_page
            per_page
            has_more_pages
          }
        }
      }
      ''',
      variables: {
        'bookId': ?bookId,
        'includeAnomalies': includeAnomalies,
        'page': page,
        'perPage': perPage,
      },
    );
    return ReadingSessionHistoryResult.fromJson(
      Map<String, dynamic>.from(data['readingSessionHistory'] as Map),
    );
  }

  Future<List<ReadingBookHistoryItem>> fetchBookHistory({String? status}) async {
    final data = await runGraphQL(
      _client,
      r'''
      query($status: String) {
        readingBookHistory(status: $status) {
          id
          status
          currentPage
          lastSessionAt
          book {
            id
            title
            cover_id
            cover_url
            page_count
            authors { author_name }
            subjects { id name }
          }
        }
      }
      ''',
      variables: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    final rawList = (data['readingBookHistory'] as List?) ?? const [];
    return rawList
        .map(
          (e) => ReadingBookHistoryItem.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
  }

  Future<ActiveReadingSessionPayload> _activeMutation(
    String field,
    String argName,
    String id,
  ) async {
    final data = await runGraphQL(
      _client,
      'mutation(\$id: ID!, \$tz: String) { $field($argName: \$id, timezone: \$tz) { $_activePayload } }',
      variables: {'id': id, 'tz': _timezone},
      isMutation: true,
    );
    return ActiveReadingSessionPayload.fromJson(data[field]);
  }
}

final readingSessionRepositoryProvider = Provider<ReadingSessionRepository>(
  (ref) => ReadingSessionRepository(ref.watch(graphQLRawClientProvider)),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart';
import '../../../core/utils/timezone_helper.dart';
import '../../auth/data/auth_service.dart' show ApiException;

const String _getHomeDataQuery = r"""
  fragment BookCard on Book {
    id
    book_api_key
    title
    cover_id
    cover_url
    book_rate
    page_count
    description
    language
    publisher
    first_publish_year
    isbn_10
    isbn_13
    authors {
      author_name
    }
    subjects {
      id
      name
    }
    user_book {
      id
      isFavorite
      status
      currentPage
    }
  }

  query GetHomeData($tz: String) {
    homeData(timezone: $tz) {
      user {
        id
        name
        username
        avatarPath
      }
      streak {
        currentStreak
        longestStreak
        previousStreak
        revivalQuotaRemaining
        lastReadDate
        isAtRisk
        canRevive
        revivalDeadline
        atRiskSince
      }
      streakProgress {
        today_duration_seconds
        streak_threshold_seconds
        is_streak_safe
        seconds_to_streak
        progress_percentage
      }
      expiredStreakNotice {
        id
        type
        title
        message
        isRead
        createdAt
        data {
          previousStreak
          revivalQuotaRemaining
          canRevive
        }
      }
      unreadNotificationsCount
      readingBooks {
        id
        currentPage
        status
        lastSessionAt
        book {
          ...BookCard
        }
      }
      genreRecommendations {
        ...BookCard
      }
      trendRecommendations {
        ...BookCard
      }
    }
  }
""";

class HomeService {
  HomeService(this._client);

  final GraphQLClient _client;

  Future<Map<String, dynamic>> fetchHomeData() async {
    final r = await _client.query(QueryOptions(
      document: gql(_getHomeDataQuery),
      variables: {'tz': DeviceTimezoneResolver.currentTimezone()},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    return _unwrap(r, 'homeData');
  }

  Map<String, dynamic> _unwrap(QueryResult r, String field) {
    if (r.hasException) {
      final errs = r.exception?.graphqlErrors ?? [];

      if (errs.isEmpty) {
        throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
        );
      }

      final m = errs.first.message.toLowerCase();
      if (m.contains('unauthenticated')) {
        throw ApiException('Sesi berakhir. Silakan masuk lagi.');
      }
      throw ApiException('Gagal memuat data home. Coba lagi nanti.');
    }

    final data = r.data?[field];
    if (data == null) throw ApiException('Respons server kosong');
    return Map<String, dynamic>.from(data as Map);
  }
}

final homeServiceProvider = Provider<HomeService>((ref) {
  return HomeService(ref.read(graphQLClientProvider).value);
});

final homeDataProvider = FutureProvider<Map<String, dynamic>>((ref) {
  return ref.read(homeServiceProvider).fetchHomeData();
});
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart';
import '../../../core/utils/timezone_helper.dart';
import '../presentation/user_profile_screen.dart'; // sesuaikan path jika berbeda

class ProfileRepositoryException implements Exception {
  final String message;

  const ProfileRepositoryException(this.message);

  @override
  String toString() => message;
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final clientNotifier = ref.watch(graphQLClientProvider);
  return ProfileRepository(clientNotifier);
});

final profileOverviewProvider = FutureProvider
    .family<ProfileData, int?>((ref, year) async {
      final repository = ref.watch(profileRepositoryProvider);
      return repository.fetchProfileOverview(year: year);
    });

class ProfileRepository {
  ProfileRepository(this._clientNotifier);

  final ValueNotifier<GraphQLClient> _clientNotifier;

  GraphQLClient get _client => _clientNotifier.value;

  static const String _profileQuery = r'''
    query ProfileOverview($year: Int, $tz: String) {
      myAccount {
        id
        name
        username
        email
        readingGoal
        bio
        avatarPath
      }
      profileOverview(year: $year, timezone: $tz) {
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
        unreadNotificationsCount
        dailyTargetMinutes
        averagePagesPerDay
        averagePagesPerSession
        weeklyConsistencyPercent
        completedBooksThisYear
        weeklyActivity {
          day
          minutes
        }
        yearSummary {
          year
          totalMinutes
          totalPages
          growthPercent
          monthlyTrend {
            month
            hours
            pages
          }
        }
        pinnedBooks {
          id
          title
          author
          coverUrl
          status
        }
        favoriteSummary {
          totalCount
          lastFavoriteTitle
        }
        yearlyGoal {
          goalId
          year
          title
          metricType
          periodType
          targetBooks
          finishedBooks
          booksThisMonth
          thisMonthValue
          currentValue
          targetValue
          progressPercent
          onTrack
          estimatedCompletion
        }
      }
    }
  ''';

  Future<ProfileData> fetchProfileOverview({int? year}) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_profileQuery),
        variables: {
          'year': ?year,
          'tz': DeviceTimezoneResolver.currentTimezone(),
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException) {
      throw ProfileRepositoryException(_extractError(result.exception!));
    }

    final overview = result.data?['profileOverview'];
    if (overview is! Map<String, dynamic>) {
      throw const ProfileRepositoryException(
        'Data statistik profil tidak ditemukan.',
      );
    }

    final account = result.data?['myAccount'] as Map<String, dynamic>?;
    final mergedJson = <String, dynamic>{
      ...overview,
      if (account != null) ...{
        'myAccount': account,
        'user': {
          'name': account['name'],
          'username': account['username'],
          'bio': account['bio'],
          'avatarPath': account['avatarPath'],
          'joinedAt': overview['streak']?['lastReadDate'] ?? '',
        },
      },
    };

    return ProfileData.fromJson(mergedJson);
  }

  String _extractError(OperationException exception) {
    if (exception.graphqlErrors.isNotEmpty) {
      return exception.graphqlErrors.first.message;
    }
    if (exception.linkException != null) {
      return exception.linkException.toString();
    }
    return 'Gagal memuat data profil.';
  }
}

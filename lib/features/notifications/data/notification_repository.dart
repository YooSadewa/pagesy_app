import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart';
import '../../../core/utils/timezone_helper.dart';
import '../../auth/data/auth_service.dart' show ApiException;

class UserNotificationItem {
  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final int? previousStreak;
  final int? revivalQuotaRemaining;
  final DateTime? revivalDeadline;
  final bool canRevive;

  const UserNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    this.readAt,
    required this.createdAt,
    this.previousStreak,
    this.revivalQuotaRemaining,
    this.revivalDeadline,
    this.canRevive = false,
  });

  bool get isStreakAtRisk => type == 'STREAK_AT_RISK';
  bool get isStreakReminder => type == 'STREAK_REMINDER';
  bool get isStreakRevivalLastChance => type == 'STREAK_REVIVAL_LAST_CHANCE';
  bool get isStreakExpired => type == 'STREAK_EXPIRED';
  bool get isSessionAutoClosed => type == 'SESSION_AUTO_CLOSED';
  bool get isFriendRequestReceived => type == 'FRIEND_REQUEST_RECEIVED';
  bool get isFriendRequestAccepted => type == 'FRIEND_REQUEST_ACCEPTED';

  bool get supportsReviveAction =>
      isStreakAtRisk || isStreakRevivalLastChance;

  UserNotificationItem copyWith({bool? isRead, bool? canRevive}) {
    return UserNotificationItem(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      readAt: readAt,
      createdAt: createdAt,
      previousStreak: previousStreak,
      revivalQuotaRemaining: revivalQuotaRemaining,
      revivalDeadline: revivalDeadline,
      canRevive: canRevive ?? this.canRevive,
    );
  }

  factory UserNotificationItem.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    final deadlineRaw = data?['revivalDeadline']?.toString();
    final readAtRaw = json['readAt']?.toString();
    final createdAtRaw = json['createdAt']?.toString();

    return UserNotificationItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      isRead: json['isRead'] == true,
      readAt: readAtRaw != null ? DateTime.tryParse(readAtRaw) : null,
      createdAt:
          (createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null) ??
          DateTime.now(),
      previousStreak: (data?['previousStreak'] as num?)?.toInt(),
      revivalQuotaRemaining: (data?['revivalQuotaRemaining'] as num?)?.toInt(),
      revivalDeadline: deadlineRaw != null
          ? DateTime.tryParse(deadlineRaw)
          : null,
      canRevive: data?['canRevive'] == true,
    );
  }
}

class ReviveStreakResult {
  final bool success;
  final String message;
  final int currentStreak;
  final int longestStreak;
  final int revivalQuotaRemaining;

  const ReviveStreakResult({
    required this.success,
    required this.message,
    required this.currentStreak,
    required this.longestStreak,
    required this.revivalQuotaRemaining,
  });

  factory ReviveStreakResult.fromJson(Map<String, dynamic> json) {
    final streak = (json['streak'] as Map<String, dynamic>?) ?? const {};
    return ReviveStreakResult(
      success: json['success'] == true,
      message:
          json['message']?.toString() ??
          'Streak berhasil dihidupkan kembali.',
      currentStreak: (streak['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (streak['longestStreak'] as num?)?.toInt() ?? 0,
      revivalQuotaRemaining:
          (streak['revivalQuotaRemaining'] as num?)?.toInt() ?? 0,
    );
  }
}

class NotificationRepository {
  NotificationRepository(this._client);

  final GraphQLClient _client;

  static const String _myNotificationsQuery = r'''
    query MyNotifications($unreadOnly: Boolean, $limit: Int) {
      myNotifications(unreadOnly: $unreadOnly, limit: $limit) {
        id
        type
        title
        message
        isRead
        readAt
        createdAt
        data {
          previousStreak
          revivalQuotaRemaining
          revivalDeadline
          canRevive
        }
      }
    }
  ''';

  static const String _unreadCountQuery = r'''
    query UnreadNotificationsCount {
      unreadNotificationsCount
    }
  ''';

  static const String _markReadMutation = r'''
    mutation MarkNotificationRead($id: ID!) {
      markNotificationRead(id: $id) {
        id
        isRead
        readAt
      }
    }
  ''';

  static const String _markAllReadMutation = r'''
    mutation MarkAllNotificationsRead {
      markAllNotificationsRead {
        message
      }
    }
  ''';

  static const String _reviveStreakMutation = r'''
    mutation ReviveStreak($timezone: String) {
      reviveStreak(timezone: $timezone) {
        success
        message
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
      }
    }
  ''';

  static const String _acknowledgeStreakResetMutation = r'''
    mutation AcknowledgeStreakReset($timezone: String) {
      acknowledgeStreakReset(timezone: $timezone) {
        success
        message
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
      }
    }
  ''';

  static const String _registerDeviceTokenMutation = r'''
    mutation RegisterDeviceToken($token: String!, $platform: String) {
      registerDeviceToken(token: $token, platform: $platform) {
        message
      }
    }
  ''';

  static const String _unregisterDeviceTokenMutation = r'''
    mutation UnregisterDeviceToken($token: String!) {
      unregisterDeviceToken(token: $token) {
        message
      }
    }
  ''';

  Future<List<UserNotificationItem>> fetchNotifications({
    bool unreadOnly = false,
    int limit = 20,
  }) async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_myNotificationsQuery),
        variables: {'unreadOnly': unreadOnly, 'limit': limit},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );
    _throwIfException(result, 'Gagal memuat notifikasi.');

    final rawList =
        (result.data?['myNotifications'] as List<dynamic>?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(UserNotificationItem.fromJson)
        .toList();
  }

  Future<int> fetchUnreadCount() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_unreadCountQuery),
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );
    if (result.hasException) return 0;
    return (result.data?['unreadNotificationsCount'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAsRead(String id) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_markReadMutation),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal menandai notifikasi.');
  }

  Future<void> markAllAsRead() async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_markAllReadMutation),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal menandai semua notifikasi.');
  }

  Future<ReviveStreakResult> reviveStreak({
    String? timezone,
  }) async {
    final resolvedTimezone =
        timezone ?? DeviceTimezoneResolver.currentTimezone();
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_reviveStreakMutation),
        variables: {'timezone': resolvedTimezone},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal menghidupkan kembali streak.');

    final payload = result.data?['reviveStreak'];
    if (payload is! Map<String, dynamic>) {
      throw ApiException('Respons revival streak kosong.');
    }
    return ReviveStreakResult.fromJson(payload);
  }

  Future<ReviveStreakResult> acknowledgeStreakReset({
    String? timezone,
  }) async {
    final resolvedTimezone =
        timezone ?? DeviceTimezoneResolver.currentTimezone();
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_acknowledgeStreakResetMutation),
        variables: {'timezone': resolvedTimezone},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal mengonfirmasi reset streak.');

    final payload = result.data?['acknowledgeStreakReset'];
    if (payload is! Map<String, dynamic>) {
      throw ApiException('Respons konfirmasi reset streak kosong.');
    }
    return ReviveStreakResult.fromJson(payload);
  }

  Future<void> registerDeviceToken({
    required String token,
    String platform = 'android',
  }) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_registerDeviceTokenMutation),
        variables: {'token': token, 'platform': platform},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal mendaftarkan token perangkat.');
  }

  Future<void> unregisterDeviceToken({required String token}) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_unregisterDeviceTokenMutation),
        variables: {'token': token},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    _throwIfException(result, 'Gagal menghapus token perangkat.');
  }

  void _throwIfException(QueryResult result, String fallback) {
    if (!result.hasException) return;
    final errs = result.exception?.graphqlErrors ?? const [];
    if (errs.isEmpty) {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }

    final validation = errs.first.extensions?['validation'];
    if (validation is Map && validation.isNotEmpty) {
      final firstList = validation.values.first;
      if (firstList is List && firstList.isNotEmpty) {
        throw ApiException(firstList.first.toString());
      }
    }

    throw ApiException(
      errs.first.message.isNotEmpty ? errs.first.message : fallback,
    );
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.read(graphQLClientProvider).value);
});

final notificationsListProvider =
    FutureProvider<List<UserNotificationItem>>((ref) {
      return ref.read(notificationRepositoryProvider).fetchNotifications();
    });

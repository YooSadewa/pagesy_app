import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/network/graphql_client.dart'; // graphQLClientProvider
import 'friend_models.dart';

class FriendsException implements Exception {
  FriendsException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FriendsService {
  FriendsService(this._client);

  final GraphQLClient _client;

  Future<List<FriendUser>> myFriends() async {
    final r = await _client.query(QueryOptions(
      document: gql(
        'query { myFriends { id name username avatar_path current_streak } }',
      ),
      fetchPolicy: FetchPolicy.noCache,
    ));
    final list = _unwrap(r, 'myFriends') as List;
    return list
        .map((e) => FriendUser.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<FriendRequest>> incomingRequests() async {
    final r = await _client.query(QueryOptions(
      document: gql(r'''
        query {
          incomingFriendRequests {
            id
            status
            created_at
            sender { id name username }
          }
        }'''),
      fetchPolicy: FetchPolicy.noCache,
    ));
    final list = _unwrap(r, 'incomingFriendRequests') as List;
    return list
        .map((e) =>
            FriendRequest.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

    Future<List<FriendCandidate>> searchUsers(String keyword) async {
    final r = await _client.query(QueryOptions(
      document: gql(r'''
        query($k: String!) {
          searchUsers(keyword: $k) { id name username friendship_status }
        }'''),
      variables: {'k': keyword},
      fetchPolicy: FetchPolicy.noCache,
    ));
    final list = _unwrap(r, 'searchUsers') as List;
    return list
        .map((e) =>
            FriendCandidate.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

    Future<List<FriendSuggestion>> suggestedUsers() async {
    final r = await _client.query(QueryOptions(
      document:
          gql('query { suggestedUsers { id name username mutual_count } }'),
      fetchPolicy: FetchPolicy.noCache,
    ));
    final list = _unwrap(r, 'suggestedUsers') as List;
    return list
        .map((e) =>
            FriendSuggestion.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

    Future<HeaderInfo> headerInfo() async {
    final me = await _client.query(QueryOptions(
      document: gql('query { me { id name username avatarPath } }'),
      fetchPolicy: FetchPolicy.noCache,
    ));
    final user = _unwrap(me, 'me') as Map;
    final username = (user['username'] ?? user['name'] ?? '').toString();
    final avatarPath = user['avatarPath'] as String?;

    var streak = 0;
    var unreadNotificationCount = 0;
    try {
      final r = await _client.query(QueryOptions(
        document: gql(r'''
          query {
            homeData {
              streak { currentStreak }
              unreadNotificationsCount
            }
          }'''),
        fetchPolicy: FetchPolicy.noCache,
      ));
      final home = r.data?['homeData'];
      final s = home is Map ? home['streak'] : null;
      if (s is Map && s['currentStreak'] != null) {
        streak = (s['currentStreak'] as num).toInt();
      }
      if (home is Map && home['unreadNotificationsCount'] != null) {
        unreadNotificationCount =
            (home['unreadNotificationsCount'] as num).toInt();
      }
    } catch (_) {
      // streak gagal dimuat: tampilkan 0, header tetap tampil
    }

    return HeaderInfo(
      username: username,
      streak: streak,
      avatarPath: avatarPath,
      unreadNotificationCount: unreadNotificationCount,
    );
  }

    Future<FriendProfile> friendProfile(String userId) async {
    final r = await _client.query(QueryOptions(
      document: gql(r'''
        query($id: ID!) {
          friendProfile(user_id: $id) {
            id name username bio avatar_path
            current_streak longest_streak
            total_books completed_books mutual_books my_books
            reading { id title cover_id cover_url current_page page_count }
            favorites { id title cover_id cover_url current_page page_count }
          }
        }'''),
      variables: {'id': userId},
      fetchPolicy: FetchPolicy.noCache,
    ));
    final data = _unwrap(r, 'friendProfile') as Map;
    return FriendProfile.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> sendRequest(String friendUserId) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($id: ID!) {
          sendFriendRequest(friend_user_id: $id) { id status }
        }'''),
      variables: {'id': friendUserId},
    ));
    _unwrap(r, 'sendFriendRequest');
  }

  Future<void> respond(String requestId, {required bool accept}) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($id: ID!, $a: Boolean!) {
          respondFriendRequest(id: $id, accept: $a) { id status }
        }'''),
      variables: {'id': requestId, 'a': accept},
    ));
    _unwrap(r, 'respondFriendRequest');
  }

  Future<void> removeFriend(String friendUserId) async {
    final r = await _client.mutate(MutationOptions(
      document: gql(r'''
        mutation($id: ID!) {
          removeFriend(friend_user_id: $id) { message }
        }'''),
      variables: {'id': friendUserId},
    ));
    _unwrap(r, 'removeFriend');
  }

  dynamic _unwrap(QueryResult r, String field) {
    if (r.hasException) {
      final errs = r.exception?.graphqlErrors ?? [];

      if (errs.isEmpty) {
        throw FriendsException(
          'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
        );
      }

      // Pesan dari ValidationException di FriendService (Laravel)
      final validation = errs.first.extensions?['validation'];
      if (validation is Map && validation.isNotEmpty) {
        final first = validation.values.first;
        if (first is List && first.isNotEmpty) {
          throw FriendsException(first.first.toString());
        }
      }

      final m = errs.first.message.toLowerCase();
      if (m.contains('unauthenticated')) {
        throw FriendsException('Sesi berakhir. Silakan masuk lagi.');
      }
      if (m.contains('no query results')) {
        throw FriendsException('Permintaan tidak ditemukan atau sudah diproses.');
      }
      throw FriendsException(errs.first.message);
    }

    final data = r.data?[field];
    if (data == null) throw FriendsException('Respons server kosong');
    return data;
  }
}

final friendsServiceProvider = Provider<FriendsService>((ref) {
  return FriendsService(ref.read(graphQLClientProvider).value);
});
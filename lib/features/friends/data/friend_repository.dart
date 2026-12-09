import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart' show GraphQLClient;

import '../../../core/network/graphql_client.dart';
import 'friend_models.dart';

class FriendRepository {
  final GraphQLClient _client;

  FriendRepository(this._client);

  Future<List<FriendUser>> fetchFriends() async {
    final data = await runGraphQL(
      _client,
      '{ myFriends { id name username } }',
    );
    return _list(
      data['myFriends'],
      (json) => FriendUser.fromJson(json, status: FriendshipStatus.friends),
    );
  }

  Future<List<FriendRequest>> fetchIncomingRequests() async {
    final data = await runGraphQL(
      _client,
      '{ incomingFriendRequests { id sender { id name username } } }',
    );
    return _list(data['incomingFriendRequests'], FriendRequest.fromJson);
  }

  Future<List<FriendUser>> searchUsers(String keyword) async {
    final data = await runGraphQL(
      _client,
      r'query($keyword: String!) { searchUsers(keyword: $keyword) { id name username friendship_status } }',
      variables: {'keyword': keyword},
    );
    return _list(data['searchUsers'], FriendUser.fromJson);
  }

  Future<List<FriendUser>> fetchSuggestions() async {
    final data = await runGraphQL(
      _client,
      '{ suggestedUsers { id name username mutual_count } }',
    );
    return _list(data['suggestedUsers'], FriendUser.fromJson);
  }

  Future<void> sendRequest(String userId) async {
    await runGraphQL(
      _client,
      r'mutation($id: ID!) { sendFriendRequest(friend_user_id: $id) { id } }',
      variables: {'id': userId},
      isMutation: true,
    );
  }

  Future<void> respondRequest(String requestId, {required bool accept}) async {
    await runGraphQL(
      _client,
      r'mutation($id: ID!, $accept: Boolean!) { respondFriendRequest(id: $id, accept: $accept) { id } }',
      variables: {'id': requestId, 'accept': accept},
      isMutation: true,
    );
  }

  Future<void> removeFriend(String userId) async {
    await runGraphQL(
      _client,
      r'mutation($id: ID!) { removeFriend(friend_user_id: $id) { message } }',
      variables: {'id': userId},
      isMutation: true,
    );
  }

  List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) parse) =>
      (raw as List).map((e) => parse(e as Map<String, dynamic>)).toList();
}

final friendRepositoryProvider = Provider<FriendRepository>(
  (ref) => FriendRepository(ref.watch(graphQLRawClientProvider)),
);

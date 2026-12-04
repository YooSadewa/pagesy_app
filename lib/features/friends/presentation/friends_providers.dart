import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/friend_models.dart';
import '../data/friends_service.dart';

final myFriendsProvider =
    FutureProvider.autoDispose<List<FriendUser>>((ref) async {
  return ref.read(friendsServiceProvider).myFriends();
});

final incomingRequestsProvider =
    FutureProvider.autoDispose<List<FriendRequest>>((ref) async {
  return ref.read(friendsServiceProvider).incomingRequests();
});

final searchUsersProvider =
    FutureProvider.autoDispose.family<List<FriendCandidate>, String>(
  (ref, keyword) async {
    if (keyword.trim().length < 2) return [];
    return ref.read(friendsServiceProvider).searchUsers(keyword.trim());
  },
);

final suggestedUsersProvider =
    FutureProvider.autoDispose<List<FriendSuggestion>>((ref) async {
  return ref.read(friendsServiceProvider).suggestedUsers();
});

final headerInfoProvider = FutureProvider.autoDispose<HeaderInfo>((ref) async {
  return ref.read(friendsServiceProvider).headerInfo();
});

final friendProfileProvider = FutureProvider.autoDispose
    .family<FriendProfile, String>((ref, userId) async {
  return ref.read(friendsServiceProvider).friendProfile(userId);
});
class FriendUser {
  const FriendUser({
    required this.id,
    required this.name,
    required this.username,
  });

  final String id;
  final String name;
  final String username;

  factory FriendUser.fromJson(Map<String, dynamic> json) => FriendUser(
        id: json['id'].toString(),
        name: json['name'] as String,
        username: json['username'] as String,
      );
}

class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.status,
    required this.sender,
    this.createdAt,
  });

  final String id;
  final String status;
  final FriendUser sender;
  final String? createdAt;

  factory FriendRequest.fromJson(Map<String, dynamic> json) => FriendRequest(
        id: json['id'].toString(),
        status: json['status'] as String,
        sender: FriendUser.fromJson(
          Map<String, dynamic>.from(json['sender'] as Map),
        ),
        createdAt: json['created_at'] as String?,
      );
}

class FriendCandidate {
  const FriendCandidate({
    required this.id,
    required this.name,
    required this.username,
    required this.friendshipStatus,
  });

  final String id;
  final String name;
  final String username;

  /// none | pending | incoming | friends
  final String friendshipStatus;

  factory FriendCandidate.fromJson(Map<String, dynamic> json) =>
      FriendCandidate(
        id: json['id'].toString(),
        name: json['name'] as String,
        username: json['username'] as String,
        friendshipStatus: json['friendship_status'] as String,
      );
}

class FriendSuggestion {
  const FriendSuggestion({
    required this.id,
    required this.name,
    required this.username,
    required this.mutualCount,
  });

  final String id;
  final String name;
  final String username;
  final int mutualCount;

  factory FriendSuggestion.fromJson(Map<String, dynamic> json) =>
      FriendSuggestion(
        id: json['id'].toString(),
        name: json['name'] as String,
        username: json['username'] as String,
        mutualCount: (json['mutual_count'] as num).toInt(),
      );
}

class HeaderInfo {
  const HeaderInfo({required this.username, required this.streak});

  final String username;
  final int streak;
}
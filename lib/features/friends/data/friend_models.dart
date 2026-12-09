enum FriendshipStatus { none, pending, incoming, friends }

FriendshipStatus _parseStatus(String value) => switch (value) {
  'pending' => FriendshipStatus.pending,
  'incoming' => FriendshipStatus.incoming,
  'friends' => FriendshipStatus.friends,
  _ => FriendshipStatus.none,
};

/// Pengguna dalam daftar teman, hasil pencarian, atau saran teman.
class FriendUser {
  final String id;
  final String name;
  final String username;
  final FriendshipStatus status;
  final int mutualCount;

  const FriendUser({
    required this.id,
    required this.name,
    required this.username,
    this.status = FriendshipStatus.none,
    this.mutualCount = 0,
  });

  factory FriendUser.fromJson(
    Map<String, dynamic> json, {
    FriendshipStatus? status,
  }) {
    final rawStatus = json['friendship_status'] as String?;
    return FriendUser(
      id: json['id'].toString(),
      name: json['name'] as String,
      username: json['username'] as String,
      status:
          status ??
          (rawStatus == null ? FriendshipStatus.none : _parseStatus(rawStatus)),
      mutualCount: (json['mutual_count'] as int?) ?? 0,
    );
  }

  FriendUser copyWith({FriendshipStatus? status}) => FriendUser(
    id: id,
    name: name,
    username: username,
    status: status ?? this.status,
    mutualCount: mutualCount,
  );
}

/// Permintaan pertemanan yang masuk.
class FriendRequest {
  final String id;
  final FriendUser sender;

  const FriendRequest({required this.id, required this.sender});

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['id'].toString(),
      sender: FriendUser.fromJson(
        json['sender'] as Map<String, dynamic>,
        status: FriendshipStatus.incoming,
      ),
    );
  }
}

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
  final String? avatarPath;
  final int? currentStreak;
  final FriendshipStatus status;
  final int mutualCount;

  const FriendUser({
    required this.id,
    required this.name,
    required this.username,
    this.avatarPath,
    this.currentStreak,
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
      avatarPath: json['avatar_path'] as String?,
      currentStreak: (json['current_streak'] as num?)?.toInt(),
      status: status ??
          (rawStatus == null
              ? FriendshipStatus.none
              : _parseStatus(rawStatus)),
      mutualCount: (json['mutual_count'] as int?) ?? 0,
    );
  }

  FriendUser copyWith({FriendshipStatus? status}) => FriendUser(
        id: id,
        name: name,
        username: username,
        avatarPath: avatarPath,
        currentStreak: currentStreak,
        status: status ?? this.status,
        mutualCount: mutualCount,
      );
}

/// Permintaan pertemanan yang masuk.
class FriendRequest {
  const FriendRequest({
    required this.id,
    this.status = 'pending',
    required this.sender,
    this.createdAt,
  });

  final String id;
  final String status;
  final FriendUser sender;
  final String? createdAt;

  factory FriendRequest.fromJson(Map<String, dynamic> json) => FriendRequest(
        id: json['id'].toString(),
        status: (json['status'] as String?) ?? 'pending',
        sender: FriendUser.fromJson(
          Map<String, dynamic>.from(json['sender'] as Map),
          status: FriendshipStatus.incoming,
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
  const HeaderInfo({
    required this.username,
    required this.streak,
    this.avatarPath,
    this.unreadNotificationCount = 0,
  });

  final String username;
  final int streak;
  final String? avatarPath;
  final int unreadNotificationCount;
}

class FriendBook {
  const FriendBook({
    required this.id,
    required this.title,
    required this.currentPage,
    this.pageCount,
    this.coverId,
    this.coverUrl,
  });

  final String id;
  final String title;
  final String? coverId;
  final String? coverUrl;
  final int currentPage;
  final int? pageCount;

  String? get resolvedCoverUrl {
    final url = coverUrl?.trim() ?? '';
    if (url.isNotEmpty) return url;
    final cid = coverId?.trim() ?? '';
    if (RegExp(r'^\d+$').hasMatch(cid)) {
      return 'https://covers.openlibrary.org/b/id/$cid-M.jpg';
    }
    return null;
  }

  factory FriendBook.fromJson(Map<String, dynamic> json) => FriendBook(
        id: json['id'].toString(),
        title: json['title'] as String,
        coverId: json['cover_id'] as String?,
        coverUrl: json['cover_url'] as String?,
        currentPage: (json['current_page'] as num).toInt(),
        pageCount: (json['page_count'] as num?)?.toInt(),
      );
}

class FriendProfile {
  const FriendProfile({
    required this.id,
    required this.name,
    required this.username,
    this.bio,
    this.avatarPath,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalBooks,
    required this.completedBooks,
    required this.mutualBooks,
    required this.myBooks,
    required this.reading,
    required this.favorites,
  });

  final String id;
  final String name;
  final String username;
  final String? bio;
  final String? avatarPath;
  final int currentStreak;
  final int longestStreak;
  final int totalBooks;
  final int completedBooks;
  final int mutualBooks;
  final int myBooks;
  final List<FriendBook> reading;
  final List<FriendBook> favorites;

  factory FriendProfile.fromJson(Map<String, dynamic> json) {
    List<FriendBook> books(dynamic v) => (v as List)
        .map((e) => FriendBook.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return FriendProfile(
      id: json['id'].toString(),
      name: json['name'] as String,
      username: json['username'] as String,
      bio: json['bio'] as String?,
      avatarPath: json['avatar_path'] as String?,
      currentStreak: (json['current_streak'] as num).toInt(),
      longestStreak: (json['longest_streak'] as num).toInt(),
      totalBooks: (json['total_books'] as num).toInt(),
      completedBooks: (json['completed_books'] as num).toInt(),
      mutualBooks: (json['mutual_books'] as num).toInt(),
      myBooks: (json['my_books'] as num).toInt(),
      reading: books(json['reading']),
      favorites: books(json['favorites']),
    );
  }
}

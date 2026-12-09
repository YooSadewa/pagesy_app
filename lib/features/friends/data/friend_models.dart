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
  const HeaderInfo({
    required this.username,
    required this.streak,
    this.avatarPath,
  });

  final String username;
  final int streak;
  final String? avatarPath;
}

class FriendBook {
  const FriendBook({
    required this.id,
    required this.title,
    required this.currentPage,
    this.pageCount,
    this.coverId,
  });

  final String id;
  final String title;
  final String? coverId;
  final int currentPage;
  final int? pageCount;

  factory FriendBook.fromJson(Map<String, dynamic> json) => FriendBook(
        id: json['id'].toString(),
        title: json['title'] as String,
        coverId: json['cover_id'] as String?,
        currentPage: (json['current_page'] as num).toInt(),
        pageCount: (json['page_count'] as num?)?.toInt(),
      );
}

class FriendProfile {
  const FriendProfile({
    required this.id,
    required this.name,
    required this.username,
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
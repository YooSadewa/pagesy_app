enum ReadingSessionState { active, paused, pendingSummary, completed, cancelled }

ReadingSessionState _parseState(String value) => switch (value) {
  'ACTIVE' => ReadingSessionState.active,
  'PAUSED' => ReadingSessionState.paused,
  'PENDING_SUMMARY' => ReadingSessionState.pendingSummary,
  'COMPLETED' => ReadingSessionState.completed,
  _ => ReadingSessionState.cancelled,
};

enum ReadingTier { none, bronze, silver, gold }

ReadingTier? _parseTier(String? value) => switch (value) {
  'BRONZE' => ReadingTier.bronze,
  'SILVER' => ReadingTier.silver,
  'GOLD' => ReadingTier.gold,
  'NONE' => ReadingTier.none,
  _ => null,
};

extension ReadingTierLabel on ReadingTier {
  String get label => switch (this) {
    ReadingTier.none => 'Belum Ada Tier',
    ReadingTier.bronze => 'Tier Perunggu',
    ReadingTier.silver => 'Tier Perak',
    ReadingTier.gold => 'Tier Emas',
  };
}

class ReadingTierProgress {
  final int todayDurationSeconds;
  final int streakThresholdSeconds;
  final bool isStreakSafe;
  final ReadingTier currentTier;
  final ReadingTier? nextTier;
  final int secondsToNextTier;
  final double progressPercentage;

  const ReadingTierProgress({
    required this.todayDurationSeconds,
    required this.streakThresholdSeconds,
    required this.isStreakSafe,
    required this.currentTier,
    required this.nextTier,
    required this.secondsToNextTier,
    required this.progressPercentage,
  });

  factory ReadingTierProgress.fromJson(Map<String, dynamic> json) {
    return ReadingTierProgress(
      todayDurationSeconds: json['today_duration_seconds'] as int,
      streakThresholdSeconds: json['streak_threshold_seconds'] as int,
      isStreakSafe: json['is_streak_safe'] as bool,
      currentTier: _parseTier(json['current_tier'] as String)!,
      nextTier: _parseTier(json['next_tier'] as String?),
      secondsToNextTier: json['seconds_to_next_tier'] as int,
      progressPercentage: (json['progress_percentage'] as num).toDouble(),
    );
  }
}

class ReadingSession {
  final String id;
  final ReadingSessionState state;
  final int startPage;
  final int? endPage;
  final int elapsedSeconds;
  final int pagesRead;
  final double minutesPerPage;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? coverUrl;
  final int? pageCount;

  /// Waktu respons diterima, dipakai untuk menjalankan stopwatch lokal dari [elapsedSeconds].
  final DateTime fetchedAt;

  ReadingSession({
    required this.id,
    required this.state,
    required this.startPage,
    required this.endPage,
    required this.elapsedSeconds,
    required this.pagesRead,
    required this.minutesPerPage,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverUrl,
    required this.pageCount,
  }) : fetchedAt = DateTime.now();

  factory ReadingSession.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>;
    final authors = (book['authors'] as List)
        .map((a) => (a as Map<String, dynamic>)['author_name'] as String)
        .toList();

    return ReadingSession(
      id: json['id'].toString(),
      state: _parseState(json['session_state'] as String),
      startPage: json['start_page'] as int,
      endPage: json['end_page'] as int?,
      elapsedSeconds: json['elapsed_seconds'] as int,
      pagesRead: json['pages_read'] as int,
      minutesPerPage: (json['minutes_per_page'] as num).toDouble(),
      bookId: book['id'].toString(),
      bookTitle: book['title'] as String,
      bookAuthor: authors.join(', '),
      coverUrl: book['cover_url'] as String?,
      pageCount: book['page_count'] as int?,
    );
  }

  int get liveElapsedSeconds => state == ReadingSessionState.active
      ? elapsedSeconds + DateTime.now().difference(fetchedAt).inSeconds
      : elapsedSeconds;
}

class ActiveReadingSessionPayload {
  final ReadingSession? session;
  final ReadingTierProgress tierProgress;

  const ActiveReadingSessionPayload({
    required this.session,
    required this.tierProgress,
  });

  factory ActiveReadingSessionPayload.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>?;
    return ActiveReadingSessionPayload(
      session: session == null ? null : ReadingSession.fromJson(session),
      tierProgress: ReadingTierProgress.fromJson(
        json['tier_progress'] as Map<String, dynamic>,
      ),
    );
  }
}

class ReadingStreak {
  final int currentStreak;
  final int longestStreak;

  const ReadingStreak({required this.currentStreak, required this.longestStreak});

  factory ReadingStreak.fromJson(Map<String, dynamic> json) {
    return ReadingStreak(
      currentStreak: (json['currentStreak'] as int?) ?? 0,
      longestStreak: (json['longestStreak'] as int?) ?? 0,
    );
  }
}

class ReadingSessionSummary {
  final ReadingSession session;
  final String userName;
  final int durationMinutes;
  final int pagesRead;
  final double minutesPerPage;
  final int suggestedEndPage;
  final bool bookCompleted;
  final ReadingStreak? streak;
  final ReadingTierProgress tierProgress;

  const ReadingSessionSummary({
    required this.session,
    required this.userName,
    required this.durationMinutes,
    required this.pagesRead,
    required this.minutesPerPage,
    required this.suggestedEndPage,
    required this.bookCompleted,
    required this.streak,
    required this.tierProgress,
  });

  factory ReadingSessionSummary.fromJson(Map<String, dynamic> json) {
    final streak = json['streak'] as Map<String, dynamic>?;
    return ReadingSessionSummary(
      session: ReadingSession.fromJson(json['session'] as Map<String, dynamic>),
      userName: json['user_name'] as String,
      durationMinutes: json['duration_minutes'] as int,
      pagesRead: json['pages_read'] as int,
      minutesPerPage: (json['minutes_per_page'] as num).toDouble(),
      suggestedEndPage: json['suggested_end_page'] as int,
      bookCompleted: json['book_completed'] as bool,
      streak: streak == null ? null : ReadingStreak.fromJson(streak),
      tierProgress: ReadingTierProgress.fromJson(
        json['tier_progress'] as Map<String, dynamic>,
      ),
    );
  }
}

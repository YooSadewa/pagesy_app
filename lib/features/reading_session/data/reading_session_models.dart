enum ReadingSessionState { active, paused, pendingSummary, completed, cancelled }

ReadingSessionState _parseState(String value) => switch (value) {
  'ACTIVE' => ReadingSessionState.active,
  'PAUSED' => ReadingSessionState.paused,
  'PENDING_SUMMARY' => ReadingSessionState.pendingSummary,
  'COMPLETED' => ReadingSessionState.completed,
  _ => ReadingSessionState.cancelled,
};

class ReadingStreakProgress {
  final int todayDurationSeconds;
  final int streakThresholdSeconds;
  final bool isStreakSafe;
  final int secondsToStreak;
  final double progressPercentage;

  const ReadingStreakProgress({
    required this.todayDurationSeconds,
    required this.streakThresholdSeconds,
    required this.isStreakSafe,
    required this.secondsToStreak,
    required this.progressPercentage,
  });

  /// Hitung ulang progres dengan menambahkan durasi sesi yang sedang berjalan
  /// (server hanya menjumlahkan sesi COMPLETED), supaya bar bergerak live.
  ReadingStreakProgress withLiveSeconds(int liveSeconds) {
    final total = todayDurationSeconds + liveSeconds;
    final threshold = streakThresholdSeconds;

    return ReadingStreakProgress(
      todayDurationSeconds: total,
      streakThresholdSeconds: threshold,
      isStreakSafe: total >= threshold,
      secondsToStreak: (threshold - total).clamp(0, threshold).toInt(),
      progressPercentage: threshold > 0
          ? ((total / threshold) * 100).clamp(0.0, 100.0).toDouble()
          : 0.0,
    );
  }

  factory ReadingStreakProgress.fromJson(Map<String, dynamic> json) {
    return ReadingStreakProgress(
      todayDurationSeconds: json['today_duration_seconds'] as int,
      streakThresholdSeconds: json['streak_threshold_seconds'] as int,
      isStreakSafe: json['is_streak_safe'] as bool,
      secondsToStreak: json['seconds_to_streak'] as int,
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
  final ReadingStreakProgress streakProgress;

  const ActiveReadingSessionPayload({
    required this.session,
    required this.streakProgress,
  });

  factory ActiveReadingSessionPayload.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>?;
    return ActiveReadingSessionPayload(
      session: session == null ? null : ReadingSession.fromJson(session),
      streakProgress: ReadingStreakProgress.fromJson(
        json['streak_progress'] as Map<String, dynamic>,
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
  final ReadingStreakProgress streakProgress;

  const ReadingSessionSummary({
    required this.session,
    required this.userName,
    required this.durationMinutes,
    required this.pagesRead,
    required this.minutesPerPage,
    required this.suggestedEndPage,
    required this.bookCompleted,
    required this.streak,
    required this.streakProgress,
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
      streakProgress: ReadingStreakProgress.fromJson(
        json['streak_progress'] as Map<String, dynamic>,
      ),
    );
  }
}

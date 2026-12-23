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
  final DateTime? startTime;
  final DateTime? endTime;
  final bool isExcludedStats;
  final String? anomalyReason;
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
    this.startTime,
    this.endTime,
    this.isExcludedStats = false,
    this.anomalyReason,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverUrl,
    required this.pageCount,
  }) : fetchedAt = DateTime.now();

  factory ReadingSession.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>;
    final authors = (book['authors'] as List? ?? [])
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
      startTime: json['start_time'] != null
          ? DateTime.tryParse(json['start_time'].toString())
          : null,
      endTime: json['end_time'] != null
          ? DateTime.tryParse(json['end_time'].toString())
          : null,
      isExcludedStats: json['is_excluded_stats'] == true,
      anomalyReason: json['anomaly_reason'] as String?,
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
  final double avgDurationMinutes;
  final double avgPagesRead;
  final double avgMinutesPerPage;
  final String comparisonMessage;
  final bool isOfflinePending;
  final String? clientSessionUuid;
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
    this.avgDurationMinutes = 0.0,
    this.avgPagesRead = 0.0,
    this.avgMinutesPerPage = 0.0,
    this.comparisonMessage = '',
    this.isOfflinePending = false,
    this.clientSessionUuid,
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
      avgDurationMinutes:
          (json['avg_duration_minutes'] as num?)?.toDouble() ?? 0.0,
      avgPagesRead: (json['avg_pages_read'] as num?)?.toDouble() ?? 0.0,
      avgMinutesPerPage:
          (json['avg_minutes_per_page'] as num?)?.toDouble() ?? 0.0,
      comparisonMessage: (json['comparison_message'] as String?) ?? '',
      streak: streak == null ? null : ReadingStreak.fromJson(streak),
      streakProgress: ReadingStreakProgress.fromJson(
        json['streak_progress'] as Map<String, dynamic>,
      ),
    );
  }
}

class ReadingSessionPaginatorInfo {
  final int total;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final bool hasMorePages;

  const ReadingSessionPaginatorInfo({
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.hasMorePages,
  });

  factory ReadingSessionPaginatorInfo.fromJson(Map<String, dynamic> json) {
    return ReadingSessionPaginatorInfo(
      total: (json['total'] as num?)?.toInt() ?? 0,
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 20,
      hasMorePages: json['has_more_pages'] == true,
    );
  }
}

class ReadingSessionHistoryResult {
  final List<ReadingSession> items;
  final ReadingSessionPaginatorInfo paginatorInfo;

  const ReadingSessionHistoryResult({
    required this.items,
    required this.paginatorInfo,
  });

  factory ReadingSessionHistoryResult.fromJson(Map<String, dynamic> json) {
    final list = (json['data'] as List? ?? [])
        .map((e) => ReadingSession.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final pageMap = Map<String, dynamic>.from(
      (json['paginatorInfo'] as Map?) ?? const {},
    );
    return ReadingSessionHistoryResult(
      items: list,
      paginatorInfo: ReadingSessionPaginatorInfo.fromJson(pageMap),
    );
  }
}

class ReadingBookHistoryItem {
  final String userBookId;
  final String status;
  final int currentPage;
  final DateTime? lastSessionAt;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? coverUrl;
  final int? pageCount;
  final String? category;

  const ReadingBookHistoryItem({
    required this.userBookId,
    required this.status,
    required this.currentPage,
    this.lastSessionAt,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    this.coverUrl,
    this.pageCount,
    this.category,
  });

  static String? _resolveCoverUrl(dynamic rawCoverUrl, dynamic rawCoverId) {
    final url = rawCoverUrl?.toString().trim();
    if (url != null && url.isNotEmpty) return url;
    final id = rawCoverId?.toString().trim();
    if (id != null && id.isNotEmpty && RegExp(r'^\d+$').hasMatch(id)) {
      return 'https://covers.openlibrary.org/b/id/$id-M.jpg';
    }
    return null;
  }

  factory ReadingBookHistoryItem.fromJson(Map<String, dynamic> json) {
    final book = Map<String, dynamic>.from((json['book'] as Map?) ?? const {});
    final authors = (book['authors'] as List? ?? [])
        .map((a) => (a as Map)['author_name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final subjects = (book['subjects'] as List? ?? [])
        .map((s) => (s as Map)['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final rawLast = json['lastSessionAt']?.toString();
    DateTime? parsedLast;
    if (rawLast != null && rawLast.isNotEmpty) {
      final iso = rawLast.replaceFirst(' ', 'T');
      final hasZone =
          iso.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(iso);
      parsedLast = DateTime.tryParse(hasZone ? iso : '${iso}Z');
    }

    return ReadingBookHistoryItem(
      userBookId: json['id'].toString(),
      status: (json['status'] ?? 'READING').toString(),
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      lastSessionAt: parsedLast,
      bookId: book['id'].toString(),
      bookTitle: (book['title'] ?? '-').toString(),
      bookAuthor: authors.join(', '),
      coverUrl: _resolveCoverUrl(book['cover_url'], book['cover_id']),
      pageCount: (book['page_count'] as num?)?.toInt(),
      category: subjects.isNotEmpty ? subjects.first : null,
    );
  }
}

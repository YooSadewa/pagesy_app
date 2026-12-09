import 'package:flutter/foundation.dart';

class ActiveReadingSession {
  final String title;
  final String author;
  final String coverUrl;
  final int startPage;
  final int totalPage;
  int currentPage;
  int elapsedSeconds;
  bool isPaused;
  DateTime startedAt;

  ActiveReadingSession({
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.startPage,
    required this.totalPage,
    int? currentPage,
    this.elapsedSeconds = 0,
    this.isPaused = false,
    DateTime? startedAt,
  }) : currentPage = currentPage ?? startPage,
       startedAt = startedAt ?? DateTime.now();
}

class ReadingSessionManager extends ChangeNotifier {
  static final ReadingSessionManager instance =
      ReadingSessionManager._internal();
  ReadingSessionManager._internal();

  ActiveReadingSession? _session;

  // Streak & Statistik Membaca Terpusat (Single Source of Truth)
  int _currentStreak = 14;
  int _longestStreak = 48;
  final int _revivalQuotaRemaining = 3;
  final int _dailyTargetMinutes = 10;
  int _todayMinutesRead = 0;
  bool _isStreakCompletedToday = false;

  ActiveReadingSession? get session => _session;
  bool get hasActiveSession => _session != null;

  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  int get revivalQuotaRemaining => _revivalQuotaRemaining;
  int get dailyTargetMinutes => _dailyTargetMinutes;
  int get todayMinutesRead => _todayMinutesRead;
  bool get isStreakCompletedToday => _isStreakCompletedToday;

  void startSession({
    required String title,
    required String author,
    required String coverUrl,
    required int startPage,
    required int totalPage,
  }) {
    _session = ActiveReadingSession(
      title: title,
      author: author,
      coverUrl: coverUrl,
      startPage: startPage,
      totalPage: totalPage,
      currentPage: startPage,
      elapsedSeconds: 0,
      isPaused: false,
    );
    notifyListeners();
  }

  void updateElapsedSeconds(int seconds) {
    if (_session != null) {
      _session!.elapsedSeconds = seconds;
    }
  }

  void togglePause() {
    if (_session != null) {
      _session!.isPaused = !_session!.isPaused;
      notifyListeners();
    }
  }

  /// Dipanggil ketika sesi membaca selesai dan disimpan.
  /// Menyelaraskan streak harian, menambah durasi membaca, dan memperpanjang streak.
  void completeSession({required int durationSeconds, required int pagesRead}) {
    final minutes = (durationSeconds / 60).ceil().clamp(1, 9999);
    _todayMinutesRead += minutes;

    // Perpanjang streak jika hari ini belum tercatat
    if (!_isStreakCompletedToday) {
      _isStreakCompletedToday = true;
      _currentStreak += 1;
      if (_currentStreak > _longestStreak) {
        _longestStreak = _currentStreak;
      }
    }

    _session = null;
    notifyListeners();
  }

  void resetSession() {
    _session = null;
    notifyListeners();
  }

  void resetDailyStreakProgress() {
    _todayMinutesRead = 0;
    _isStreakCompletedToday = false;
    notifyListeners();
  }
}

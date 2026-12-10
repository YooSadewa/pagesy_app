import 'package:flutter/foundation.dart';

import 'reading_session_models.dart';

/// Ringkasan streak yang dibaca layar lain (mis. header pencarian buku); diperbarui dari respons server.
class ReadingSessionManager extends ChangeNotifier {
  static final ReadingSessionManager instance =
      ReadingSessionManager._internal();
  ReadingSessionManager._internal();

  int _currentStreak = 0;
  int _longestStreak = 0;
  bool _isStreakCompletedToday = false;

  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  bool get isStreakCompletedToday => _isStreakCompletedToday;

  void syncFromSummary(ReadingSessionSummary summary) {
    final streak = summary.streak;
    if (streak != null) {
      _currentStreak = streak.currentStreak;
      _longestStreak = streak.longestStreak;
    }
    _isStreakCompletedToday = summary.streakProgress.isStreakSafe;
    notifyListeners();
  }
}

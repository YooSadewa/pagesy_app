import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/utils/timezone_helper.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/offline_reading_queue_service.dart';
import '../data/reading_session_models.dart';
import '../data/reading_session_repository.dart';
import 'reading_summary_screen.dart';

class SessionScreen extends ConsumerStatefulWidget {
  /// Jika diisi dan belum ada sesi terbuka, sesi baru dimulai untuk buku ini.
  final String? bookId;

  const SessionScreen({super.key, this.bookId});

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  ActiveReadingSessionPayload? _payload;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  Timer? _ticker;
  String _clientSessionUuid = generateClientSessionUuid();

  ReadingSessionRepository get _repo =>
      ref.read(readingSessionRepositoryProvider);

  OfflineReadingQueueService get _offlineQueue =>
      ref.read(offlineReadingQueueServiceProvider);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_payload?.session?.state == ReadingSessionState.active) {
        setState(() {});
      }
    });
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _persistSnapshot(ReadingSession session) async {
    await _offlineQueue.saveActiveSnapshot(
      OfflineActiveSessionSnapshot(
        sessionId: session.id,
        clientSessionUuid: _clientSessionUuid,
        bookId: session.bookId,
        bookTitle: session.bookTitle,
        bookAuthor: session.bookAuthor,
        coverUrl: session.coverUrl,
        pageCount: session.pageCount,
        startPage: session.startPage,
        state: session.state,
        elapsedSeconds: session.liveElapsedSeconds,
        startTime: session.startTime ?? DateTime.now(),
        savedAt: DateTime.now(),
        timezone: DeviceTimezoneResolver.currentTimezone(),
      ),
    );
  }

  Future<void> _load({bool autoStart = true}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      unawaited(_offlineQueue.syncPendingActions());
      var payload = await _repo.fetchActive();
      final existing = payload.session;

      if (existing == null && widget.bookId != null && autoStart) {
        payload = await _repo.start(widget.bookId!);
      } else if (existing != null &&
          widget.bookId != null &&
          existing.bookId != widget.bookId) {
        _showMessage(
          'Kamu masih punya sesi "${existing.bookTitle}". Selesaikan atau batalkan dulu.',
        );
      }

      if (payload.session?.state == ReadingSessionState.pendingSummary) {
        final summary = await _repo.fetchSummary(payload.session!.id);
        _openSummary(summary);
        return;
      }

      if (payload.session != null) {
        await _persistSnapshot(payload.session!);
      }

      if (!mounted) return;
      setState(() {
        _payload = payload;
        _loading = false;
      });
    } on NetworkException catch (e) {
      final snapshot = await _offlineQueue.loadActiveSnapshot();
      if (snapshot != null &&
          (widget.bookId == null || snapshot.bookId == widget.bookId)) {
        _clientSessionUuid = snapshot.clientSessionUuid;
        if (!mounted) return;
        setState(() {
          _payload = ActiveReadingSessionPayload(
            session: snapshot.toReadingSession(),
            streakProgress: const ReadingStreakProgress(
              todayDurationSeconds: 0,
              streakThresholdSeconds: 600,
              isStreakSafe: false,
              secondsToStreak: 600,
              progressPercentage: 0,
            ),
          );
          _loading = false;
        });
        _showMessage('Koneksi terputus. Melanjutkan sesi tersimpan lokal.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _runAction(Future<void> Function(ReadingSession) action) async {
    final session = _payload?.session;
    if (session == null || _busy) return;
    setState(() => _busy = true);
    try {
      await action(session);
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _togglePause() => _runAction((session) async {
    final isResuming = session.state == ReadingSessionState.paused;
    try {
      final payload = isResuming
          ? await _repo.resume(session.id)
          : await _repo.pause(session.id);
      if (payload.session != null) {
        await _persistSnapshot(payload.session!);
      }
      if (mounted) setState(() => _payload = payload);
    } on NetworkException {
      final nextState = isResuming
          ? ReadingSessionState.active
          : ReadingSessionState.paused;
      final localSession = ReadingSession(
        id: session.id,
        state: nextState,
        startPage: session.startPage,
        endPage: session.endPage,
        elapsedSeconds: session.liveElapsedSeconds,
        pagesRead: session.pagesRead,
        minutesPerPage: session.minutesPerPage,
        startTime: session.startTime,
        endTime: session.endTime,
        isExcludedStats: session.isExcludedStats,
        anomalyReason: session.anomalyReason,
        bookId: session.bookId,
        bookTitle: session.bookTitle,
        bookAuthor: session.bookAuthor,
        coverUrl: session.coverUrl,
        pageCount: session.pageCount,
      );
      await _persistSnapshot(localSession);
      if (isResuming) {
        await _offlineQueue.enqueueResume(session.id);
      } else {
        await _offlineQueue.enqueuePause(session.id);
      }
      if (mounted) {
        setState(() {
          _payload = ActiveReadingSessionPayload(
            session: localSession,
            streakProgress: _payload!.streakProgress,
          );
        });
      }
      _showMessage(
        'Koneksi terputus. Perubahan sesi disimpan lokal & akan disinkronkan saat online.',
      );
    }
  });

  void _finish() => _runAction((session) async {
    try {
      final summary = await _repo.finish(session.id);
      _openSummary(summary);
    } on NetworkException {
      final elapsed = session.liveElapsedSeconds;
      if (elapsed < 10) {
        _showMessage('Durasi membaca minimal 10 detik sebelum disimpan.');
        return;
      }
      final now = DateTime.now();
      final offlineSession = ReadingSession(
        id: session.id,
        state: ReadingSessionState.pendingSummary,
        startPage: session.startPage,
        endPage: session.endPage,
        elapsedSeconds: elapsed,
        pagesRead: 0,
        minutesPerPage: 0,
        startTime: session.startTime ?? now.subtract(Duration(seconds: elapsed)),
        endTime: now,
        bookId: session.bookId,
        bookTitle: session.bookTitle,
        bookAuthor: session.bookAuthor,
        coverUrl: session.coverUrl,
        pageCount: session.pageCount,
      );
      await _persistSnapshot(offlineSession);
      _openSummary(
        ReadingSessionSummary(
          session: offlineSession,
          userName: 'Pembaca',
          durationMinutes: (elapsed / 60).round(),
          pagesRead: 0,
          minutesPerPage: 0,
          suggestedEndPage: session.startPage,
          bookCompleted: false,
          isOfflinePending: true,
          clientSessionUuid: _clientSessionUuid,
          streak: null,
          streakProgress: _payload!.streakProgress.withLiveSeconds(elapsed),
        ),
      );
    }
  });

  void _cancel() => _runAction((session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan sesi?'),
        content: const Text('Waktu membaca pada sesi ini tidak akan disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan Sesi'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repo.cancel(session.id);
    await _offlineQueue.clearActiveSnapshot();
    if (!mounted) return;
    // Jangan auto-mulai sesi baru setelah dibatalkan; kembali ke halaman asal bila ada.
    if (widget.bookId != null && Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    await _load(autoStart: false);
  });

  void _openSummary(ReadingSessionSummary summary) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ReadingSummaryScreen(summary: summary),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final session = _payload?.session;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const ReadingSessionSkeleton()
            : _error != null
            ? _buildMessage(_error!, actionLabel: 'Coba Lagi', onAction: _load)
            : session == null
            ? _buildMessage(
                'Belum ada sesi membaca aktif.\nPilih buku lalu tekan "Mulai Membaca".',
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context, session),
                    const SizedBox(height: 16),
                    _buildActiveBookCard(session),
                    const SizedBox(height: 16),
                    _buildStopwatchCard(
                      session,
                      _payload!.streakProgress.withLiveSeconds(
                        session.liveElapsedSeconds,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildActionButtons(session),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : _cancel,
                        child: const Text(
                          'Batalkan Sesi',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.session),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildMessage(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ReadingSession session) {
    final isPaused = session.state == ReadingSessionState.paused;
    final color = isPaused ? AppColors.primary : AppColors.streakGreen;

    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.maybePop(context),
          child: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Membaca Sekarang',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              Text(
                session.bookTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isPaused ? AppColors.tagOrangeBg : AppColors.streakGreenBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 8, color: color),
              const SizedBox(width: 6),
              Text(
                isPaused ? 'Sesi Dijeda' : 'Sesi Aktif',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveBookCard(ReadingSession session) {
    final coverUrl = session.coverUrl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 55,
              height: 75,
              color: const Color(0xFFE5E0DA),
              child: coverUrl == null || coverUrl.isEmpty
                  ? null
                  : Image.network(
                      coverUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.bookmark_border,
                      size: 12,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'HALAMAN AWAL',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  session.bookTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Serif',
                    color: AppColors.textPrimary,
                  ),
                ),
                if (session.bookAuthor.isNotEmpty)
                  Text(
                    session.bookAuthor,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tagOrangeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '📖 Mulai dari hal. ${session.startPage}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopwatchCard(
    ReadingSession session,
    ReadingStreakProgress progress,
  ) {
    final isPaused = session.state == ReadingSessionState.paused;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBF8), Color(0xFFFFF5EE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E2D8)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E7DF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPaused
                      ? Icons.pause_circle_outline
                      : Icons.hourglass_bottom_rounded,
                  size: 12,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  isPaused
                      ? 'Stopwatch dijeda'
                      : 'Stopwatch berjalan di background',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _formatClock(session.liveElapsedSeconds),
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: AppColors.textPrimary,
              fontFamily: 'Monospace',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            progress.isStreakSafe
                ? 'Target streak harian tercapai'
                : 'Menuju target streak harian',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            progress.isStreakSafe
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 13,
                            color: progress.isStreakSafe
                                ? AppColors.streakGreen
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              progress.isStreakSafe
                                  ? 'Streak Aman'
                                  : 'Streak Belum Aman',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!progress.isStreakSafe) ...[
                      const SizedBox(width: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_formatShort(progress.secondsToStreak)} lagi',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (progress.progressPercentage / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFEFE8E1),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.streakGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.streakGreenBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '${progress.streakThresholdSeconds ~/ 60}m 🔥\n'
                      '${progress.isStreakSafe ? 'Streak Aman' : 'Target Streak Harian'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.streakGreen,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ReadingSession session) {
    final isPaused = session.state == ReadingSessionState.paused;

    return Row(
      children: [
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _togglePause,
            icon: Icon(
              isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 16,
              color: AppColors.textPrimary,
            ),
            label: Text(
              isPaused ? 'Lanjut' : 'Jeda',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              backgroundColor: AppColors.surface,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: _busy ? null : _finish,
            icon: const Icon(
              Icons.check_circle_outline,
              size: 18,
              color: Colors.white,
            ),
            label: const Text(
              'Selesai Membaca',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _formatClock(int totalSeconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  return '${two(h)}:${two(m)}:${two(s)}';
}

String _formatShort(int totalSeconds) =>
    '${totalSeconds ~/ 60}m ${totalSeconds % 60}s';

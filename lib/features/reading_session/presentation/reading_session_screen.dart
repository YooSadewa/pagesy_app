import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/utils/timezone_helper.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/book_status_badge.dart';
import '../../books/presentation/pages/book_detail_screen.dart';
import '../../friends/presentation/friends_providers.dart';
import '../../home/data/home_service.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../profile/data/profile_repository.dart';
import '../data/offline_reading_queue_service.dart';
import '../data/reading_session_manager.dart';
import '../data/reading_session_models.dart';
import '../data/reading_session_repository.dart';
import 'reading_history_screen.dart';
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
  List<ReadingBookHistoryItem> _bookHistory = const [];
  String? _historyStatusFilter;
  String? _startingBookId;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  String? _busyAction;
  bool _isStoppingMode = false;
  bool _inputAsEndPage = false;

  final TextEditingController _pageInputController = TextEditingController();
  Timer? _ticker;
  String _clientSessionUuid = generateClientSessionUuid();
  int _seenDataVersion = 0;
  bool _pendingRefresh = false;

  ReadingSessionRepository get _repo =>
      ref.read(readingSessionRepositoryProvider);

  OfflineReadingQueueService get _offlineQueue =>
      ref.read(offlineReadingQueueServiceProvider);

  @override
  void initState() {
    super.initState();
    _seenDataVersion = ref.read(readingDataVersionProvider);
    _pageInputController.addListener(() {
      if (mounted) setState(() {});
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_payload?.session?.state == ReadingSessionState.active && mounted) {
        setState(() {});
      }
    });
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pageInputController.dispose();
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
        ref.read(readingDataVersionProvider.notifier).bump();
        _seenDataVersion = ref.read(readingDataVersionProvider);
        ref.invalidate(homeDataProvider);
      } else if (existing != null &&
          widget.bookId != null &&
          existing.bookId != widget.bookId) {
        _showMessage(
          'Kamu masih punya sesi "${existing.bookTitle}". Selesaikan atau batalkan dulu.',
        );
      }

      List<ReadingBookHistoryItem> history = const [];
      if (payload.session == null) {
        history = await _repo.fetchBookHistory();
      } else {
        await _persistSnapshot(payload.session!);
      }

      if (!mounted) return;
      final isPendingSummary =
          payload.session?.state == ReadingSessionState.pendingSummary;
      setState(() {
        _payload = payload;
        _bookHistory = history;
        _isStoppingMode = isPendingSummary;
        if (isPendingSummary) {
          _inputAsEndPage = false;
          _pageInputController.clear();
        }
        _seenDataVersion = ref.read(readingDataVersionProvider);
        _pendingRefresh = false;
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

  Future<void> _startFromHistory(ReadingBookHistoryItem item) async {
    if (_startingBookId != null || _busy) return;
    setState(() => _startingBookId = item.bookId);
    try {
      final payload = await _repo.start(item.bookId);
      if (payload.session != null) {
        await _persistSnapshot(payload.session!);
      }
      if (!mounted) return;
      ref.read(readingDataVersionProvider.notifier).bump();
      _seenDataVersion = ref.read(readingDataVersionProvider);
      ref.invalidate(homeDataProvider);
      setState(() {
        _payload = payload;
        _isStoppingMode = false;
        _pageInputController.clear();
        _startingBookId = null;
      });
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _startingBookId = null);
        _showMessage(e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _startingBookId = null);
        _showMessage('Gagal memulai sesi membaca.');
      }
    }
  }

  Future<void> _runAction(
    String actionName,
    Future<void> Function(ReadingSession) action,
  ) async {
    final session = _payload?.session;
    if (session == null || _busy) return;
    setState(() {
      _busy = true;
      _busyAction = actionName;
    });
    try {
      await action(session);
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyAction = null;
        });
      }
    }
  }

  void _togglePause() => _runAction('pause', (session) async {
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

  void _enterStopMode() {
    if (_busy) return;
    setState(() {
      _isStoppingMode = true;
      _inputAsEndPage = false;
      _pageInputController.clear();
    });
  }

  int? _resolveEnteredEndPage(ReadingSession session) {
    final raw = _pageInputController.text.trim();
    if (raw.isEmpty) return null;
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0) return null;
    return _inputAsEndPage ? parsed : (session.startPage + parsed);
  }

  String? _validatePageInput(ReadingSession session) {
    final raw = _pageInputController.text.trim();
    if (raw.isEmpty) {
      return _inputAsEndPage
          ? 'Isi halaman terakhir dengan angka.'
          : 'Isi jumlah halaman yang dibaca dengan angka.';
    }
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0) {
      return 'Masukkan angka bulat positif atau 0.';
    }
    final endPage = _inputAsEndPage ? parsed : (session.startPage + parsed);
    if (endPage < session.startPage) {
      return 'Halaman terakhir tidak boleh lebih kecil dari halaman awal (${session.startPage}).';
    }
    if (session.pageCount != null &&
        session.pageCount! > 0 &&
        endPage > session.pageCount!) {
      if (_inputAsEndPage) {
        return 'Halaman terakhir tidak boleh melebihi total halaman buku (${session.pageCount}).';
      }
      final maxPages = (session.pageCount! - session.startPage).clamp(
        0,
        session.pageCount!,
      );
      return 'Maksimal halaman tersisa yang bisa dibaca adalah $maxPages halaman (total ${session.pageCount} hal).';
    }
    return null;
  }

  void _submitStopSession() {
    final session = _payload?.session;
    if (session == null || _busy) return;

    final validationError = _validatePageInput(session);
    if (validationError != null) {
      _showMessage(validationError);
      return;
    }

    final endPage = _resolveEnteredEndPage(session)!;
    FocusScope.of(context).unfocus();

    _runAction('submit', (currentSession) async {
      final elapsed = currentSession.liveElapsedSeconds;
      final now = DateTime.now();
      final startTime =
          currentSession.startTime ?? now.subtract(Duration(seconds: elapsed));

      try {
        if (currentSession.state != ReadingSessionState.pendingSummary) {
          await _repo.finish(currentSession.id);
        }

        ReadingSessionSummary result;
        try {
          result = await _repo.complete(currentSession.id, endPage);
        } on ValidationException {
          if (currentSession.state != ReadingSessionState.pendingSummary) {
            try {
              final reopened = await _repo.reopen(currentSession.id);
              if (mounted) setState(() => _payload = reopened);
            } catch (_) {}
          }
          rethrow;
        }

        ReadingSessionManager.instance.syncFromSummary(result);
        await _offlineQueue.clearActiveSnapshot();
        if (!mounted) return;
        ref.read(readingDataVersionProvider.notifier).bump();
        _seenDataVersion = ref.read(readingDataVersionProvider);
        ref.invalidate(homeDataProvider);
        ref.invalidate(profileOverviewProvider(null));
        ref.invalidate(headerInfoProvider);
        _openSummary(result);
      } on NetworkException {
        if (elapsed < 10) {
          _showMessage('Durasi membaca minimal 10 detik sebelum disimpan.');
          return;
        }
        final pagesRead = (endPage - currentSession.startPage)
            .clamp(0, 1 << 30)
            .toInt();
        final durationMinutes = elapsed < 60 && elapsed > 0
            ? (elapsed / 60).ceil()
            : (elapsed / 60).round();
        final minutesPerPage = pagesRead > 0
            ? double.parse(((elapsed / 60) / pagesRead).toStringAsFixed(1))
            : 0.0;

        await _offlineQueue.enqueueSyncOfflineSession(
          clientSessionUuid: _clientSessionUuid,
          bookId: currentSession.bookId,
          startTime: startTime,
          endTime: now,
          durationSeconds: elapsed,
          startPage: currentSession.startPage,
          endPage: endPage,
          relatedSessionId:
              currentSession.state == ReadingSessionState.pendingSummary
              ? currentSession.id
              : null,
        );
        await _offlineQueue.clearActiveSnapshot();

        final offlineSession = ReadingSession(
          id: currentSession.id,
          state: ReadingSessionState.completed,
          startPage: currentSession.startPage,
          endPage: endPage,
          elapsedSeconds: elapsed,
          pagesRead: pagesRead,
          minutesPerPage: minutesPerPage,
          startTime: startTime,
          endTime: now,
          bookId: currentSession.bookId,
          bookTitle: currentSession.bookTitle,
          bookAuthor: currentSession.bookAuthor,
          coverUrl: currentSession.coverUrl,
          pageCount: currentSession.pageCount,
        );

        if (!mounted) return;
        ref.read(readingDataVersionProvider.notifier).bump();
        _seenDataVersion = ref.read(readingDataVersionProvider);
        ref.invalidate(homeDataProvider);
        ref.invalidate(profileOverviewProvider(null));

        _openSummary(
          ReadingSessionSummary(
            session: offlineSession,
            userName: 'Pembaca',
            durationMinutes: durationMinutes,
            pagesRead: pagesRead,
            minutesPerPage: minutesPerPage,
            suggestedEndPage: endPage,
            bookCompleted:
                currentSession.pageCount != null &&
                currentSession.pageCount! > 0 &&
                endPage >= currentSession.pageCount!,
            isOfflinePending: true,
            clientSessionUuid: _clientSessionUuid,
            streak: null,
            streakProgress: _payload!.streakProgress.withLiveSeconds(elapsed),
          ),
        );
      }
    });
  }

  void _cancel() => _runAction('cancel', (session) async {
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
    ref.read(readingDataVersionProvider.notifier).bump();
    _seenDataVersion = ref.read(readingDataVersionProvider);
    ref.invalidate(homeDataProvider);
    setState(() {
      _isStoppingMode = false;
      _pageInputController.clear();
    });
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatLastRead(DateTime? dt) {
    if (dt == null) return 'Belum pernah selesai sesi';
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inMinutes < 1) return 'Terakhir dibaca baru saja';
    if (diff.inMinutes < 60) return 'Terakhir dibaca ${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return 'Terakhir dibaca ${diff.inHours} jam lalu';
    if (diff.inDays < 30) return 'Terakhir dibaca ${diff.inDays} hari lalu';
    return 'Terakhir dibaca ${diff.inDays ~/ 30} bulan lalu';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(readingDataVersionProvider, (previous, next) {
      if (next != _seenDataVersion && widget.bookId == null) {
        _pendingRefresh = true;
        if (ref.read(mainTabProvider) == MainTab.session && mounted) {
          _pendingRefresh = false;
          _seenDataVersion = next;
          _load(autoStart: false);
        }
      }
    });
    ref.listen<MainTab>(mainTabProvider, (previous, next) {
      if (next == MainTab.session &&
          _pendingRefresh &&
          widget.bookId == null &&
          mounted) {
        _pendingRefresh = false;
        _seenDataVersion = ref.read(readingDataVersionProvider);
        _load(autoStart: false);
      }
    });

    final session = _payload?.session;
    final homeDataAsync = ref.watch(homeDataProvider);
    final homeData = homeDataAsync.maybeWhen(
      data: (d) => d,
      orElse: () => null,
    );
    final showHeaderSkeleton = homeDataAsync.isLoading && homeData == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const ReadingSessionSkeleton()
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  ref.invalidate(homeDataProvider);
                  await _load(autoStart: false);
                },
                child: _error != null
                    ? SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTopNavBar(homeData, showHeaderSkeleton),
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.65,
                              child: _buildMessage(
                                _error!,
                                actionLabel: 'Coba Lagi',
                                onAction: () => _load(autoStart: false),
                              ),
                            ),
                          ],
                        ),
                      )
                    : session == null
                    ? _buildBookHistoryView(homeData, showHeaderSkeleton)
                    : _isStoppingMode
                    ? _buildStopSessionView(
                        session,
                        homeData,
                        showHeaderSkeleton,
                      )
                    : _buildActiveSessionView(
                        session,
                        homeData,
                        showHeaderSkeleton,
                      ),
              ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.session),
    );
  }

  Widget _buildTopNavBar(
    Map<String, dynamic>? homeData,
    bool showHeaderSkeleton,
  ) {
    if (showHeaderSkeleton) {
      return const AppSkeletonScope(child: AppHeaderSkeleton());
    }

    final user = homeData?['user'] as Map<String, dynamic>?;
    final streak = homeData?['streak'] as Map<String, dynamic>?;
    final username = (user?['username'] ?? user?['name'] ?? '').toString();
    final avatarPath = user?['avatarPath'] as String?;
    final streakCount =
        (streak?['currentStreak'] as num?)?.toInt() ??
        ReadingSessionManager.instance.currentStreak;
    final unreadCount =
        (homeData?['unreadNotificationsCount'] as num?)?.toInt() ?? 0;

    return AppHeader(
      username: username,
      streakCount: streakCount,
      avatarPath: avatarPath,
      unreadNotificationCount: unreadCount,
      onNotificationTap: () async {
        final changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
        if (mounted && changed == true) {
          ref.invalidate(homeDataProvider);
        }
      },
    );
  }

  // --- ACTIVE SESSION VIEW ---

  Widget _buildActiveSessionView(
    ReadingSession session,
    Map<String, dynamic>? homeData,
    bool showHeaderSkeleton,
  ) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopNavBar(homeData, showHeaderSkeleton),
          const SizedBox(height: 16),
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
              child: _busy && _busyAction == 'cancel'
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : const Text(
                      'Batalkan Sesi',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // --- REDESIGNED STOP SESSION VIEW (ENTER PAGES WHILE TIMER RUNS) ---

  Widget _buildStopSessionView(
    ReadingSession session,
    Map<String, dynamic>? homeData,
    bool showHeaderSkeleton,
  ) {
    final isPaused = session.state == ReadingSessionState.paused;
    final isPending = session.state == ReadingSessionState.pendingSummary;
    final enteredEndPage = _resolveEnteredEndPage(session);
    final rawText = _pageInputController.text.trim();
    final previewError = rawText.isEmpty ? null : _validatePageInput(session);
    final previewPagesRead = enteredEndPage == null
        ? null
        : (enteredEndPage - session.startPage).clamp(0, 1 << 30).toInt();
    final isBookDone =
        enteredEndPage != null &&
        session.pageCount != null &&
        session.pageCount! > 0 &&
        enteredEndPage == session.pageCount!;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopNavBar(homeData, showHeaderSkeleton),
          const SizedBox(height: 16),
          Row(
            children: [
              if (!isPending)
                GestureDetector(
                  onTap: _busy
                      ? null
                      : () => setState(() => _isStoppingMode = false),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: AppColors.textPrimary,
                      size: 18,
                    ),
                  ),
                ),
              if (!isPending) const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selesaikan Sesi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Catat halaman yang dibaca sebelum menyimpan',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (isPaused || isPending)
                      ? AppColors.tagOrangeBg
                      : AppColors.streakGreenBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: (isPaused || isPending)
                          ? AppColors.primary
                          : AppColors.streakGreen,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isPending
                          ? 'Menunggu Catatan'
                          : (isPaused ? 'Dijeda' : 'Berjalan'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: (isPaused || isPending)
                            ? AppColors.primary
                            : AppColors.streakGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Live Timer Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFBF8), Color(0xFFFFF5EE)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF0E2D8)),
            ),
            child: Column(
              children: [
                Text(
                  isPending
                      ? 'Durasi Sesi Tercatat'
                      : (isPaused
                            ? 'Waktu Dijeda'
                            : 'Waktu Terus Berjalan Hingga Submit'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatClock(session.liveElapsedSeconds),
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: AppColors.textPrimary,
                    fontFamily: 'Monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _buildActiveBookCard(session),
          const SizedBox(height: 16),

          // Page Input Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _inputAsEndPage
                            ? 'Halaman Terakhir Buku'
                            : 'Total Halaman yang Dibaca',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              setState(() {
                                _inputAsEndPage = !_inputAsEndPage;
                                _pageInputController.clear();
                              });
                            },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _inputAsEndPage
                            ? 'Isi jumlah dibaca'
                            : 'Isi halaman akhir',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _inputAsEndPage
                      ? 'Masukkan posisi halaman terakhirmu (minimal hal. ${session.startPage}'
                            '${session.pageCount != null && session.pageCount! > 0 ? ', maks. hal. ${session.pageCount}' : ''}).'
                      : 'Masukkan berapa halaman yang kamu baca pada sesi ini (mulai dari hal. ${session.startPage}'
                            '${session.pageCount != null && session.pageCount! > 0 ? ' dari ${session.pageCount} hal' : ''}).',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pageInputController,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: _inputAsEndPage
                        ? 'Contoh: ${session.startPage + 10}'
                        : 'Contoh: 15',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: AppColors.textMuted,
                    ),
                    suffixText: 'halaman',
                    suffixStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: _busy
                        ? const Color(0xFFEDE8E2)
                        : AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                if (!_inputAsEndPage) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final delta in const [5, 10, 15, 25])
                        ActionChip(
                          label: Text(
                            '+$delta hal',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          backgroundColor: AppColors.tagOrangeBg,
                          side: BorderSide.none,
                          onPressed: _busy
                              ? null
                              : () {
                                  final current =
                                      int.tryParse(
                                        _pageInputController.text.trim(),
                                      ) ??
                                      0;
                                  var nextVal = current + delta;
                                  if (session.pageCount != null &&
                                      session.pageCount! > 0) {
                                    final maxAllowed =
                                        (session.pageCount! - session.startPage)
                                            .clamp(0, session.pageCount!);
                                    if (nextVal > maxAllowed) {
                                      nextVal = maxAllowed;
                                    }
                                  }
                                  _pageInputController.text = nextVal
                                      .toString();
                                },
                        ),
                    ],
                  ),
                ],
                if (previewError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    previewError,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFB3261E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else if (enteredEndPage != null &&
                    previewPagesRead != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Progres: Hal. ${session.startPage} → Hal. $enteredEndPage (+$previewPagesRead hal)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isBookDone)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.streakGreenBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Selesai!',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.streakGreen,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _submitStopSession,
              icon: _busy && _busyAction == 'submit'
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline, size: 19),
              label: Text(
                _busy && _busyAction == 'submit'
                    ? 'Menyimpan Sesi...'
                    : 'Submit Sesi',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (!isPending) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _isStoppingMode = false),
                child: const Text(
                  'Kembali & Lanjut Membaca',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- IDLE VIEW: READING HISTORY OF ALL BOOKS ---

  Widget _buildBookHistoryView(
    Map<String, dynamic>? homeData,
    bool showHeaderSkeleton,
  ) {
    final filteredBooks = _bookHistory.where((item) {
      if (_historyStatusFilter == null) return true;
      return item.status.toUpperCase() == _historyStatusFilter;
    }).toList();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopNavBar(homeData, showHeaderSkeleton),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sesi Membaca',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Serif',
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Riwayat baca semua bukumu. Pilih buku untuk lanjut membaca.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReadingHistoryScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tagOrangeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Log Sesi',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildHistoryFilterChip('Semua', null),
                      const SizedBox(width: 8),
                      _buildHistoryFilterChip('Sedang Dibaca', 'READING'),
                      const SizedBox(width: 8),
                      _buildHistoryFilterChip('Selesai', 'COMPLETED'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_bookHistory.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: AppColors.tagOrangeBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 38,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Belum ada riwayat baca buku',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Cari buku terlebih dahulu lalu tekan "Mulai Baca" untuk mencatat sesi membacamu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => handleTabTransition(
                        context,
                        MainTab.session,
                        MainTab.search,
                      ),
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Cari Buku'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (filteredBooks.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Tidak ada buku pada kategori ini.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverList.separated(
              itemCount: filteredBooks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _buildBookHistoryCard(filteredBooks[index]),
            ),
          ),
      ],
    );
  }

  Widget _buildHistoryFilterChip(String label, String? status) {
    final selected = _historyStatusFilter == status;
    return GestureDetector(
      onTap: () => setState(() => _historyStatusFilter = status),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBookHistoryCard(ReadingBookHistoryItem item) {
    final isCompleted = item.status.toUpperCase() == 'COMPLETED';
    final isStarting = _startingBookId == item.bookId;
    final anyStarting = _startingBookId != null;
    final pageCount = item.pageCount;
    final progress = (pageCount != null && pageCount > 0)
        ? (item.currentPage / pageCount).clamp(0.0, 1.0)
        : 0.0;
    final percent = (progress * 100).round();

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final bookIdInt = int.tryParse(item.bookId);
        final beforeVer = ref.read(readingDataVersionProvider);
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookDetailScreen(
              bookId: (bookIdInt != null && bookIdInt > 0) ? bookIdInt : null,
              title: item.bookTitle,
              author: item.bookAuthor,
              coverUrl: item.coverUrl,
              currentPage: item.currentPage,
              totalPage: item.pageCount,
            ),
          ),
        );
        if (mounted && ref.read(readingDataVersionProvider) != beforeVer) {
          _load(autoStart: false);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 62,
                    height: 88,
                    color: const Color(0xFFE5E0DA),
                    child: (item.coverUrl != null && item.coverUrl!.isNotEmpty)
                        ? Image.network(
                            item.coverUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.textMuted,
                            ),
                          )
                        : const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.textMuted,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          BookStatusBadge(
                            status: item.status,
                            compact: true,
                          ),
                          if (item.category != null) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.category!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.bookTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Serif',
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.bookAuthor.isNotEmpty)
                        Text(
                          item.bookAuthor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            pageCount != null && pageCount > 0
                                ? 'Hal. ${item.currentPage} dari $pageCount'
                                : 'Hal. ${item.currentPage}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (pageCount != null && pageCount > 0)
                            Text(
                              '$percent%',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                        ],
                      ),
                      if (pageCount != null && pageCount > 0) ...[
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFE8E2DC),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isCompleted
                                  ? AppColors.streakGreen
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _formatLastRead(item.lastSessionAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: anyStarting
                      ? null
                      : () => _startFromHistory(item),
                  icon: isStarting
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isCompleted
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded,
                          size: 15,
                        ),
                  label: Text(
                    isStarting
                        ? 'Memulai...'
                        : (isCompleted ? 'Baca Lagi' : 'Lanjut Baca'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCompleted
                        ? AppColors.streakGreen
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
                const Row(
                  children: [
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
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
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
    final isPauseBusy = _busy && _busyAction == 'pause';

    return Row(
      children: [
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _togglePause,
            icon: isPauseBusy
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textPrimary,
                    ),
                  )
                : Icon(
                    isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
            label: Text(
              isPauseBusy
                  ? 'Memproses...'
                  : (isPaused ? 'Lanjut' : 'Jeda'),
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
            onPressed: _busy ? null : _enterStopMode,
            icon: const Icon(
              Icons.stop_circle_outlined,
              size: 18,
              color: Colors.white,
            ),
            label: const Text(
              'Hentikan Sesi',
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

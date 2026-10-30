import 'dart:async';
import 'package:flutter/material.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../books/presentation/widgets/book_cover_image.dart';
import '../data/reading_session_manager.dart';
import 'reading_summary_screen.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    ReadingSessionManager.instance.addListener(_onSessionStateChanged);
    _syncWithActiveSession();
  }

  void _syncWithActiveSession() {
    final session = ReadingSessionManager.instance.session;
    if (session != null) {
      _seconds = session.elapsedSeconds;
      _isPaused = session.isPaused;
      if (!_isPaused && (_timer == null || !_timer!.isActive)) {
        _startTimer();
      }
    } else {
      _stopTimer();
      _seconds = 0;
      _isPaused = false;
    }
  }

  void _onSessionStateChanged() {
    if (mounted) {
      setState(() {
        _syncWithActiveSession();
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused && mounted) {
        setState(() {
          _seconds++;
          ReadingSessionManager.instance.updateElapsedSeconds(_seconds);
        });
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      ReadingSessionManager.instance.togglePause();
    });
  }

  void _resetSession() {
    _stopTimer();
    ReadingSessionManager.instance.resetSession();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sesi membaca telah direset.'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  void dispose() {
    _stopTimer();
    ReadingSessionManager.instance.removeListener(_onSessionStateChanged);
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final session = ReadingSessionManager.instance.session;
    final hasActiveSession = session != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            // Ketika halaman direfresh, sesi membaca direset sesuai instruksi user
            _resetSession();
          },
          child: hasActiveSession
              ? _buildActiveSessionView(context, session)
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  child: _buildEmptySessionView(context),
                ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.session),
    );
  }

  // --- 1. TAMPILAN KETIKA BELUM ADA SESI MEMBACA ---

  Widget _buildEmptySessionView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Sesi Membaca',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Fokus dan catat progres harianmu',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.tagOrangeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Belum Aktif',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),

        // Hero Card Empty State
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: Color(0xFFF7ECE4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 38,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Belum Ada Sesi Membaca',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFamily: 'Serif',
                ),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'Untuk memulai sesi membaca, buka detail buku yang ingin kamu baca di Beranda atau Pencarian, lalu tekan tombol "Buka Sesi Baca".',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  handleTabTransition(context, MainTab.session, MainTab.search);
                },
                icon: const Icon(Icons.search_rounded, size: 16),
                label: const Text('Cari Buku Sekarang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Rekomendasi Mulai Cepat
        const Text(
          'Atau Mulai Sesi Cepat:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        _buildQuickStartCard(
          title: 'Sapiens: Riwayat Singkat Umat Manusia',
          author: 'Yuval Noah Harari',
          startPage: 120,
          totalPage: 512,
          coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-M.jpg',
        ),
        const SizedBox(height: 10),
        _buildQuickStartCard(
          title: 'Filosofi Teras',
          author: 'Henry Manampiring',
          startPage: 142,
          totalPage: 346,
          coverUrl:
              'https://images-na.ssl-images-amazon.com/images/S/compressed.photo.goodreads.com/books/1544837517i/43234971.jpg',
        ),
      ],
    );
  }

  Widget _buildQuickStartCard({
    required String title,
    required String author,
    required int startPage,
    required int totalPage,
    required String coverUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          BookCoverImage(
            imageUrl: coverUrl,
            width: 45,
            height: 60,
            borderRadius: BorderRadius.circular(6),
            fallbackTitle: title,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$author • Hal. $startPage',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              ReadingSessionManager.instance.startSession(
                title: title,
                author: author,
                coverUrl: coverUrl,
                startPage: startPage,
                totalPage: totalPage,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tagOrangeBg,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Mulai Sesi',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // --- 2. TAMPILAN KETIKA SESI SEDANG BERLANGSUNG ---

  Widget _buildActiveSessionView(
    BuildContext context,
    ActiveReadingSession session,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - 24.0,
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header Top Bar
                  _buildActiveHeader(context, session),
                  const SizedBox(height: 14),

                  // 2. Active Book Card
                  _buildActiveBookCard(session),
                  const SizedBox(height: 14),

                  // 3. Stopwatch & Progress Card (Centered in viewport)
                  Expanded(
                    child: Center(
                      child: _buildStopwatchCard(session),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Action Buttons (Jeda / Lanjut & Selesai Membaca)
                  _buildActionButtons(session),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveHeader(
    BuildContext context,
    ActiveReadingSession session,
  ) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              handleTabTransition(context, MainTab.session, MainTab.home);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surface,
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
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Membaca Sekarang',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              Text(
                session.title,
                style: const TextStyle(
                  fontSize: 15,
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
            color: _isPaused ? AppColors.tagOrangeBg : AppColors.streakGreenBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                Icons.circle,
                size: 8,
                color: _isPaused ? AppColors.primary : AppColors.streakGreen,
              ),
              const SizedBox(width: 6),
              Text(
                _isPaused ? 'Dijeda' : 'Sesi Aktif',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _isPaused ? AppColors.primary : AppColors.streakGreen,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Tombol Reset Sesi
        IconButton(
          tooltip: 'Reset Sesi',
          icon: const Icon(
            Icons.restart_alt_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
          onPressed: _resetSession,
        ),
      ],
    );
  }

  Widget _buildActiveBookCard(ActiveReadingSession session) {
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
          BookCoverImage(
            imageUrl: session.coverUrl,
            width: 55,
            height: 75,
            borderRadius: BorderRadius.circular(8),
            fallbackTitle: session.title,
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
                  session.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Serif',
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  session.author,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

  Widget _buildStopwatchCard(ActiveReadingSession session) {
    final isStreakCompletedToday =
        ReadingSessionManager.instance.isStreakCompletedToday;
    final minutes = _seconds ~/ 60;
    final isTierBronzeUnlocked = minutes >= 10;
    final progressTo10Mins = (_seconds / 600).clamp(0.0, 1.0);

    String statusText;
    if (_isPaused) {
      statusText = 'Stopwatch dijeda';
    } else if (isStreakCompletedToday) {
      statusText = 'Streak hari ini aman 🔥 • Sesi Bebas';
    } else if (isTierBronzeUnlocked) {
      statusText = 'Streak harian aman! Lanjutkan membaca';
    } else {
      statusText = 'Stopwatch berjalan di background';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBF8), Color(0xFFFFF5EE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0E2D8)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Background status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isStreakCompletedToday
                  ? AppColors.streakGreenBg
                  : const Color(0xFFF3E7DF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isPaused
                      ? Icons.pause_circle_outline
                      : (isStreakCompletedToday
                          ? Icons.local_fire_department
                          : Icons.hourglass_bottom_rounded),
                  size: 13,
                  color: isStreakCompletedToday
                      ? AppColors.streakGreen
                      : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isStreakCompletedToday
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isStreakCompletedToday
                        ? AppColors.streakGreen
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Dial / Circular Container for Stopwatch to make it aesthetically centered
          Container(
            width: isStreakCompletedToday ? 180 : 160,
            height: isStreakCompletedToday ? 180 : 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(
                color: isStreakCompletedToday
                    ? AppColors.streakGreen.withOpacity(0.4)
                    : const Color(0xFFEED5C7),
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isStreakCompletedToday
                          ? AppColors.streakGreen
                          : AppColors.primary)
                      .withOpacity(0.08),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 20,
                  color: isStreakCompletedToday
                      ? AppColors.streakGreen
                      : AppColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  _formatDuration(_seconds),
                  style: TextStyle(
                    fontSize: isStreakCompletedToday ? 34 : 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: AppColors.textPrimary,
                    fontFamily: 'Monospace',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isPaused ? 'Dijeda' : 'Waktu Membaca',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Jika streak belum selesai hari ini, tampilkan card target minimal 10 menit
          if (!isStreakCompletedToday) ...[
            const SizedBox(height: 16),
            Text(
              isTierBronzeUnlocked
                  ? 'Streak Hari Ini Terpenuhi! 🔥'
                  : 'Target Minimal: 10 Menit untuk Streak',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            // Inner Container Progress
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
                      Row(
                        children: [
                          Icon(
                            isTierBronzeUnlocked
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 13,
                            color: isTierBronzeUnlocked
                                ? AppColors.streakGreen
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isTierBronzeUnlocked
                                ? 'Streak Aman (Tier Perunggu)'
                                : 'Menuju Tier Perunggu',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isTierBronzeUnlocked
                            ? 'Target Tercapai!'
                            : '${(10 - minutes).clamp(1, 10)}m lagi',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressTo10Mins,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFEFE8E1),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isTierBronzeUnlocked
                            ? AppColors.streakGreen
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isTierBronzeUnlocked
                          ? AppColors.streakGreenBg
                          : AppColors.tagOrangeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        isTierBronzeUnlocked
                            ? '10m 🔥\nStreak Hari Ini Aman!'
                            : 'Baca minimal 10 menit untuk menjaga streak harianmu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isTierBronzeUnlocked
                              ? AppColors.streakGreen
                              : AppColors.primary,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Ketika streak hari ini sudah hidup (selesai), TIDAK ADA CARD BACA MINIMAL 10 MENIT
            // Hanya tersisa timer yang berada di tengah dengan catatan ramah
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.streakGreenBg.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: AppColors.streakGreen,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Streak aktif tercapai hari ini • Nikmati bacaanmu!',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.streakGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(ActiveReadingSession session) {
    return Row(
      children: [
        // Jeda / Lanjutkan Button
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: _togglePause,
            icon: Icon(
              _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 18,
              color: AppColors.textPrimary,
            ),
            label: Text(
              _isPaused ? 'Lanjut' : 'Jeda',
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
              backgroundColor:
                  _isPaused ? const Color(0xFFFBF4ED) : AppColors.surface,
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Selesai Membaca Button
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: () => _showFinishDialog(session),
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

  void _showFinishDialog(ActiveReadingSession session) {
    final estimatedEnd = session.startPage + 10;
    final pageController = TextEditingController(text: estimatedEnd.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Selesaikan Sesi Membaca',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Buku: ${session.title}\nMulai membaca dari hal. ${session.startPage}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Halaman Terakhir Dibaca:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pageController,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Contoh: $estimatedEnd',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                  prefixIcon: const Icon(Icons.menu_book, color: AppColors.primary),
                  suffixText: 'dari ${session.totalPage} hal',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final endPage = int.tryParse(pageController.text) ?? estimatedEnd;
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ReadingSummaryScreen(
                          bookTitle: session.title,
                          author: session.author,
                          coverUrl: session.coverUrl,
                          startPage: session.startPage,
                          endPage: endPage,
                          totalPage: session.totalPage,
                          durationSeconds: _seconds,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Simpan & Lihat Ringkasan',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

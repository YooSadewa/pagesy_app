import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../core/error/app_exception.dart';
import '../../home/data/home_service.dart';
import '../../home/presentation/home_screen.dart';
import '../../profile/data/profile_repository.dart';
import '../data/offline_reading_queue_service.dart';
import '../data/reading_session_manager.dart';
import '../data/reading_session_models.dart';
import '../data/reading_session_repository.dart';

class ReadingSummaryScreen extends ConsumerStatefulWidget {
  final ReadingSessionSummary summary;

  const ReadingSummaryScreen({super.key, required this.summary});

  @override
  ConsumerState<ReadingSummaryScreen> createState() =>
      _ReadingSummaryScreenState();
}

class _ReadingSummaryScreenState extends ConsumerState<ReadingSummaryScreen> {
  late final TextEditingController _pageController = TextEditingController(
    text: widget.summary.suggestedEndPage.toString(),
  );
  late final String _offlineUuid =
      widget.summary.clientSessionUuid ?? generateClientSessionUuid();
  bool _saving = false;

  ReadingSession get _session => widget.summary.session;

  int get _endPage =>
      int.tryParse(_pageController.text.trim()) ?? _session.startPage;

  int get _pagesRead =>
      (_endPage - _session.startPage).clamp(0, 1 << 30).toInt();

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final endPage = int.tryParse(_pageController.text.trim());
    if (endPage == null) {
      _showMessage('Isi halaman terakhir dengan angka.');
      return;
    }
    if (endPage < _session.startPage) {
      _showMessage(
        'Halaman terakhir tidak boleh lebih kecil dari halaman awal (${_session.startPage}).',
      );
      return;
    }
    if (_session.pageCount != null &&
        _session.pageCount! > 0 &&
        endPage > _session.pageCount!) {
      _showMessage(
        'Halaman terakhir tidak boleh melebihi total halaman buku (${_session.pageCount}).',
      );
      return;
    }

    setState(() => _saving = true);
    final endTime = _session.endTime ?? DateTime.now();
    final duration = _session.elapsedSeconds;
    final startTime =
        _session.startTime ?? endTime.subtract(Duration(seconds: duration));

    try {
      final repo = ref.read(readingSessionRepositoryProvider);
      final result = widget.summary.isOfflinePending
          ? await repo.syncOffline(
              clientSessionUuid: _offlineUuid,
              bookId: _session.bookId,
              startTime: startTime,
              endTime: endTime,
              durationSeconds: duration,
              startPage: _session.startPage,
              endPage: endPage,
            )
          : await repo.complete(_session.id, endPage);
      ReadingSessionManager.instance.syncFromSummary(result);
      await ref.read(offlineReadingQueueServiceProvider).clearActiveSnapshot();
      ref.invalidate(homeDataProvider);
      ref.invalidate(profileOverviewProvider(null));
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on NetworkException {
      final queue = ref.read(offlineReadingQueueServiceProvider);
      await queue.enqueueSyncOfflineSession(
        clientSessionUuid: _offlineUuid,
        bookId: _session.bookId,
        startTime: startTime,
        endTime: endTime,
        durationSeconds: duration,
        startPage: _session.startPage,
        endPage: endPage,
        relatedSessionId: widget.summary.isOfflinePending ? null : _session.id,
      );
      await queue.clearActiveSnapshot();
      if (!mounted) return;
      _showMessage(
        'Koneksi terputus. Sesi tersimpan lokal & akan disinkronkan otomatis saat online.',
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _closeWithoutSaving() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (!widget.summary.isOfflinePending) {
        await ref.read(readingSessionRepositoryProvider).reopen(_session.id);
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on NetworkException {
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Top Bar
              _buildHeader(context),
              const SizedBox(height: 16),

              // 2. Hero Celebration Card
              _buildCelebrationCard(),
              const SizedBox(height: 20),

              // 3. Session Statistics Section
              _buildStatisticsSection(),
              const SizedBox(height: 16),

              // 4. Session Reflection & Log Card
              _buildLogReflectionCard(),
              const SizedBox(height: 24),

              // 5. Save Button
              _buildSaveButton(context),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Close Button (X)
        GestureDetector(
          onTap: _closeWithoutSaving,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFF0EBE1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.close,
              size: 18,
              color: AppColors.textPrimary,
            ),
          ),
        ),

        // Badge Status Sesi Selesai
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.streakGreenBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: const [
              Icon(Icons.circle, size: 8, color: AppColors.streakGreen),
              SizedBox(width: 6),
              Text(
                'Sesi Selesai!',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.streakGreen,
                ),
              ),
            ],
          ),
        ),

        // Help Button (?)
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.help_outline_rounded,
            color: AppColors.textSecondary,
            size: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildCelebrationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF7F2), Color(0xFFFFF0E8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF5E4D8)),
      ),
      child: Column(
        children: [
          // Fire Icon Avatar with Sparkles Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFFBE4D8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.local_fire_department,
                  color: AppColors.primary,
                  size: 36,
                ),
              ),
              Positioned(
                top: -2,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3D3C3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 12,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            'Kerja Membaca yang\nHebat, ${widget.summary.userName.split(' ').first}!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'Serif',
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),

          // Subtitle
          const Text(
            'Sesi membacamu telah tercatat ke streak\nharian dan menambah ketenangan batinmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Book Tag Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.menu_book, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _session.bookTitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (_session.bookAuthor.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '•  ${_session.bookAuthor}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'STATISTIK SESI',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Tercatat Akurat',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.streakGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 3 Metric Cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                icon: Icons.timer_outlined,
                label: 'Durasi',
                value: '${widget.summary.durationMinutes}',
                unit: 'Mnt',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.menu_book_outlined,
                label: 'Halaman',
                value: '$_pagesRead',
                unit: 'Hal',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.speed_rounded,
                label: 'Kecepatan',
                value: _pagesRead == 0
                    ? '-'
                    : (_session.elapsedSeconds / 60 / _pagesRead)
                          .toStringAsFixed(1),
                unit: 'm/hal',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Progress Bar Page Progress
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.sync_alt_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              const Text(
                'Progres Halaman',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const Spacer(),
              Text(
                'Hal ${_session.startPage} ',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Text(
                'menuju ',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              Text(
                'Hal $_endPage',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (widget.summary.comparisonMessage.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.streakGreenBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.streakGreen.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.insights_rounded,
                  size: 16,
                  color: AppColors.streakGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.summary.comparisonMessage,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.streakGreen,
                        ),
                      ),
                      if (widget.summary.avgDurationMinutes > 0 ||
                          widget.summary.avgPagesRead > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Rata-ratamu: ${widget.summary.avgDurationMinutes.toStringAsFixed(1)} mnt/sesi • ${widget.summary.avgPagesRead.toStringAsFixed(1)} hal/sesi',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required String value,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.tagOrangeBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogReflectionCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.edit_note_rounded,
                size: 18,
                color: AppColors.streakGreen,
              ),
              SizedBox(width: 6),
              Text(
                'Refleksi Sesi & Log Akhir',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Catat Halaman Terakhir',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Perbarui penanda buku otomatis',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'Hal.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 55,
                  height: 36,
                  child: TextField(
                    controller: _pageController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      fillColor: const Color(0xFFF1ECE6),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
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

  Widget _buildSaveButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check_circle, size: 18, color: Colors.white),
        label: const Text(
          'Simpan & Kembali ke Beranda',
          style: TextStyle(
            fontSize: 14,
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
    );
  }
}

import 'package:flutter/material.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import '../data/reading_session_manager.dart';

class ReadingSummaryScreen extends StatefulWidget {
  final String? bookTitle;
  final String? author;
  final String? coverUrl;
  final int? startPage;
  final int? endPage;
  final int? totalPage;
  final int? durationSeconds;

  const ReadingSummaryScreen({
    super.key,
    this.bookTitle,
    this.author,
    this.coverUrl,
    this.startPage,
    this.endPage,
    this.totalPage,
    this.durationSeconds,
  });

  @override
  State<ReadingSummaryScreen> createState() => _ReadingSummaryScreenState();
}

class _ReadingSummaryScreenState extends State<ReadingSummaryScreen> {
  late final TextEditingController _pageController;

  @override
  void initState() {
    super.initState();
    final initialEndPage = widget.endPage ?? (widget.startPage ?? 124) + 18;
    _pageController = TextEditingController(text: initialEndPage.toString());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookTitle = widget.bookTitle ?? 'Filosofi Teras';
    final author = widget.author ?? 'Henry Manampiring';
    final startPage = widget.startPage ?? 124;
    final int endPage = int.tryParse(_pageController.text) ?? (startPage + 18);
    final durationSec = widget.durationSeconds ?? 2100; // default 35 mins
    final durationMin = (durationSec / 60).ceil().clamp(1, 9999);
    final pagesRead = (endPage - startPage).clamp(1, 9999);
    final speed = (durationMin / pagesRead).toStringAsFixed(1);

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
              _buildCelebrationCard(bookTitle, author),
              const SizedBox(height: 20),

              // 3. Session Statistics Section
              _buildStatisticsSection(durationMin, pagesRead, speed, startPage, endPage),
              const SizedBox(height: 16),

              // 4. Session Reflection & Log Card
              _buildLogReflectionCard(),
              const SizedBox(height: 24),

              // 5. Save Button
              _buildSaveButton(context, durationSec, pagesRead),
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
          onTap: () {
            ReadingSessionManager.instance.resetSession();
            Navigator.pop(context);
          },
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

  Widget _buildCelebrationCard(String title, String author) {
    final streak = ReadingSessionManager.instance.currentStreak;
    final isAlreadyCompleted =
        ReadingSessionManager.instance.isStreakCompletedToday;
    final newStreak = isAlreadyCompleted ? streak : streak + 1;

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
                decoration: const BoxDecoration(
                  color: Color(0xFFFBE4D8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1AC06B4E),
                      blurRadius: 10,
                      offset: Offset(0, 4),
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
          const Text(
            'Kerja Membaca yang\nHebat, Bima!',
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

          // Subtitle dengan info streak dinamis
          Text(
            isAlreadyCompleted
                ? 'Sesi membacamu tercatat! Streak harianmu tetap aktif di $streak hari beruntun.'
                : 'Streak harianmu berhasil diperpanjang menjadi $newStreak hari beruntun! 🔥',
            textAlign: TextAlign.center,
            style: const TextStyle(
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(width: 4),
                Text(
                  '• $author',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection(
    int durationMin,
    int pagesRead,
    String speed,
    int startPage,
    int endPage,
  ) {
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
                value: durationMin.toString(),
                unit: 'Mnt',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.menu_book_outlined,
                label: 'Halaman',
                value: pagesRead.toString(),
                unit: 'Hal',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.speed_rounded,
                label: 'Kecepatan',
                value: speed,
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
                'Hal $startPage ',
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
                'Hal $endPage',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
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
              const SizedBox(width: 2),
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
                    onChanged: (val) {
                      setState(() {});
                    },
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

  Widget _buildSaveButton(
    BuildContext context,
    int durationSec,
    int pagesRead,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          ReadingSessionManager.instance.completeSession(
            durationSeconds: durationSec,
            pagesRead: pagesRead,
          );
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Streak tersinkron! Total ${ReadingSessionManager.instance.currentStreak} hari beruntun 🔥',
              ),
              backgroundColor: AppColors.streakGreen,
              duration: const Duration(seconds: 2),
            ),
          );
        },
        icon: const Icon(Icons.check_circle, size: 18, color: Colors.white),
        label: const Text(
          'Simpan & Selesai',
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

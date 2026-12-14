import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/book_status_badge.dart';

class BookReadingProgressCard extends StatelessWidget {
  final int currentPage;
  final int totalPage;
  final VoidCallback onContinue;
  final bool hasStarted;
  final String? readingStatus;

  const BookReadingProgressCard({
    super.key,
    required this.currentPage,
    required this.totalPage,
    required this.onContinue,
    this.hasStarted = true,
    this.readingStatus,
  });

  @override
  Widget build(BuildContext context) {
    final status = BookReadingStatus.fromRaw(
      readingStatus ?? (hasStarted ? 'READING' : 'NEW'),
    );

    if (status == BookReadingStatus.newBook && !hasStarted) {
      return _buildNotStarted();
    }

    final isCompleted = status == BookReadingStatus.completed;
    final double progressRatio = isCompleted
        ? 1.0
        : (totalPage > 0 ? (currentPage / totalPage).clamp(0.0, 1.0) : 0.0);
    final int progressPercent = (progressRatio * 100).round();
    final int remainingPages = isCompleted
        ? 0
        : (totalPage > 0 ? (totalPage - currentPage).clamp(0, totalPage) : 0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status & Percentage Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  BookStatusBadge(status: status.apiValue),
                  const SizedBox(width: 8),
                  Text(
                    isCompleted ? 'Selesai Dibaca' : 'Sedang Dibaca',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                '$progressPercent% Selesai',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isCompleted
                      ? const Color(0xFF3B71CA)
                      : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progressRatio,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1ECE5),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),

          // Page Count Details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                totalPage > 0
                    ? 'Halaman $currentPage dari $totalPage'
                    : 'Halaman $currentPage',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (totalPage > 0)
                Text(
                  'Sisa ~$remainingPages halaman',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // "Lanjutkan Membaca" Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.access_time_filled_rounded,
                size: 18,
                color: Colors.white,
              ),
              label: Text(
                isCompleted
                    ? 'Baca Ulang'
                    : 'Lanjutkan Membaca (Hal. $currentPage)',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotStarted() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  BookStatusBadge(status: 'NEW'),
                  SizedBox(width: 8),
                  Text(
                    'Belum Dimulai',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            totalPage > 0
                ? 'Kamu belum membaca buku ini. Total $totalPage halaman.'
                : 'Kamu belum membaca buku ini.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.play_arrow_rounded,
                size: 18,
                color: Colors.white,
              ),
              label: const Text(
                'Mulai Membaca',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
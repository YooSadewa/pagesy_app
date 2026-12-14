import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

class BookBottomActionBar extends StatelessWidget {
  final int currentPage;
  final int totalPage;
  final VoidCallback onOpenSession;
  final bool hasStarted;
  final String? readingStatus;

  const BookBottomActionBar({
    super.key,
    required this.currentPage,
    required this.totalPage,
    required this.onOpenSession,
    this.hasStarted = true,
    this.readingStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = readingStatus?.toUpperCase() == 'COMPLETED';
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Row(
            children: [
              RichText(
                text: TextSpan(
                  text: hasStarted ? 'Hal. $currentPage' : 'Belum dibaca',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  children: [
                    if (hasStarted && totalPage > 0)
                      TextSpan(
                        text: ' /$totalPage',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: onOpenSession,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: const Color(0x66B94A1E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: const Icon(
                  Icons.play_arrow_rounded,
                  size: 20,
                  color: Colors.white,
                ),
                label: Text(
                  isCompleted
                      ? 'Baca Ulang'
                      : (hasStarted ? 'Buka Sesi Baca' : 'Mulai Membaca'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

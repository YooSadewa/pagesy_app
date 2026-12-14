import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum BookReadingStatus {
  newBook('NEW', 'New'),
  inProgress('READING', 'Progres'),
  completed('COMPLETED', 'Selesai');

  const BookReadingStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static BookReadingStatus fromRaw(String? raw) {
    final normalized = (raw ?? 'NEW').trim().toUpperCase();
    switch (normalized) {
      case 'READING':
      case 'PROGRES':
      case 'PROGRESS':
        return BookReadingStatus.inProgress;
      case 'COMPLETED':
      case 'SELESAI':
      case 'FINISHED':
        return BookReadingStatus.completed;
      case 'NEW':
      case 'WANT_TO_READ':
      default:
        return BookReadingStatus.newBook;
    }
  }
}

class BookStatusBadge extends StatelessWidget {
  const BookStatusBadge({
    super.key,
    required this.status,
    this.currentPage,
    this.totalPage,
    this.compact = false,
    this.showPrefix = false,
  });

  final String? status;
  final int? currentPage;
  final int? totalPage;
  final bool compact;
  final bool showPrefix;

  @override
  Widget build(BuildContext context) {
    final parsed = BookReadingStatus.fromRaw(status);

    final Color bgColor;
    final Color fgColor;
    final IconData icon;

    switch (parsed) {
      case BookReadingStatus.inProgress:
        bgColor = AppColors.streakGreenBg;
        fgColor = AppColors.streakGreen;
        icon = Icons.menu_book_rounded;
        break;
      case BookReadingStatus.completed:
        bgColor = const Color(0xFFEAF1FA);
        fgColor = const Color(0xFF3B71CA);
        icon = Icons.check_circle_rounded;
        break;
      case BookReadingStatus.newBook:
        bgColor = AppColors.tagOrangeBg;
        fgColor = AppColors.primary;
        icon = Icons.auto_stories_outlined;
        break;
    }

    String labelText = showPrefix ? 'Status: ${parsed.label}' : parsed.label;
    if (!compact &&
        parsed == BookReadingStatus.inProgress &&
        currentPage != null &&
        currentPage! > 0) {
      final pageInfo = (totalPage != null && totalPage! > 0)
          ? 'hal $currentPage/$totalPage'
          : 'hal $currentPage';
      labelText = '$labelText ($pageInfo)';
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 10 : 11, color: fgColor),
          SizedBox(width: compact ? 3 : 4),
          Text(
            labelText,
            style: TextStyle(
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

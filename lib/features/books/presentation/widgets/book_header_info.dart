import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/book_status_badge.dart';

class BookHeaderInfo extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String author;
  final int totalPage;
  final int publishYear;
  final List<String> tags;
  final double? rating;
  final String? ratingCount;
  final String? readingStatus;

  const BookHeaderInfo({
    super.key,
    required this.title,
    this.subtitle,
    required this.author,
    required this.totalPage,
    required this.publishYear,
    required this.tags,
    this.rating,
    this.ratingCount,
    this.readingStatus,
  });

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final hasRating = rating != null && rating! > 0;
    final hasRatingCount =
        ratingCount != null && ratingCount!.trim().isNotEmpty;

    final metaParts = <String>[
      author,
      if (totalPage > 0) '$totalPage Halaman',
      if (publishYear > 0) '$publishYear',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 1. Tags, Reading Status, and Rating Chips
        if (tags.isNotEmpty || hasRating || readingStatus != null) ...[
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (readingStatus != null)
                BookStatusBadge(status: readingStatus, showPrefix: true),
              ...tags.map(
                (tag) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.star,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      hasRating ? rating!.toStringAsFixed(1) : '-',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (hasRatingCount) ...[
                      const SizedBox(width: 3),
                      Text(
                        '($ratingCount)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // 2. Book Title
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        if (hasSubtitle) ...[
          const SizedBox(height: 8),

          // 3. Book Subtitle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        // 4. Author, Page Count & Publication Year
        Text(
          metaParts.join('  •  '),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

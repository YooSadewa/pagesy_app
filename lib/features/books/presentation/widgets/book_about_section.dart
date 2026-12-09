import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

class BookAboutSection extends StatefulWidget {
  final String description;

  const BookAboutSection({
    super.key,
    required this.description,
  });

  @override
  State<BookAboutSection> createState() => _BookAboutSectionState();
}

class _BookAboutSectionState extends State<BookAboutSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final trimmed = widget.description.trim();
    final hasDescription =
        trimmed.isNotEmpty && trimmed != 'Deskripsi buku belum tersedia.';
    final canExpand = hasDescription && trimmed.length > 220;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tentang Buku',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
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
              Text(
                hasDescription ? trimmed : 'Deskripsi buku belum tersedia.',
                maxLines: _isExpanded || !canExpand ? null : 6,
                overflow: _isExpanded || !canExpand
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.55,
                  fontWeight: FontWeight.w400,
                  color: hasDescription
                      ? const Color(0xFF3E3A35)
                      : AppColors.textSecondary,
                ),
              ),
              if (canExpand) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isExpanded = !_isExpanded;
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isExpanded ? 'Tutup' : 'Baca Selengkapnya',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

class BookSpecificationsSection extends StatelessWidget {
  final String isbn13;
  final String isbn10;
  final String publisher;
  final int publishYear;
  final String? editionInfo;
  final String language;
  final String physicalDesc;
  final List<String> subjects;

  const BookSpecificationsSection({
    super.key,
    required this.isbn13,
    required this.isbn10,
    required this.publisher,
    required this.publishYear,
    this.editionInfo,
    required this.language,
    required this.physicalDesc,
    required this.subjects,
  });

  @override
  Widget build(BuildContext context) {
    final String publishYearText;
    if (publishYear > 0) {
      publishYearText = editionInfo != null && editionInfo!.trim().isNotEmpty
          ? '$publishYear (${editionInfo!.trim()})'
          : '$publishYear';
    } else {
      publishYearText = '-';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Detail & Spesifikasi Edisi',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Katalog Open Library',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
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
            children: [
              _buildSpecRow(label: 'ISBN-13', value: isbn13),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSpecRow(label: 'ISBN-10', value: isbn10),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSpecRow(label: 'Penerbit', value: publisher),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSpecRow(
                label: 'Tahun Terbit Pertama',
                value: publishYearText,
              ),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSpecRow(label: 'Bahasa', value: language),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSpecRow(label: 'Objek Fisik', value: physicalDesc),
              const Divider(height: 20, thickness: 0.5, color: Color(0xFFF3EFE9)),
              _buildSubjectsRow(subjects),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpecRow({required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectsRow(List<String> subjects) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.only(top: 4.0),
            child: Text(
              'Topik & Subjek',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 7,
          child: Align(
            alignment: Alignment.centerRight,
            child: subjects.isEmpty
                ? const Text(
                    '-',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  )
                : Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: subjects
                        .take(5)
                        .map(
                          (sub) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F0EA),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              sub,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF423D37),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ),
      ],
    );
  }
}

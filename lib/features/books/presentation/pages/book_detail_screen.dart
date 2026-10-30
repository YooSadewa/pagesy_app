import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../reading_session/data/reading_session_manager.dart';
import '../../../reading_session/presentation/reading_session_screen.dart';
import '../../data/book_model.dart';
import '../widgets/book_about_section.dart';
import '../widgets/book_bottom_action_bar.dart';
import '../widgets/book_cover_3d.dart';
import '../widgets/book_header_info.dart';
import '../widgets/book_reading_progress_card.dart';
import '../widgets/book_specifications_section.dart';

class BookDetailScreen extends StatefulWidget {
  final BookModel? book;
  final int? currentPage;
  final int? totalPage;
  final String? title;
  final String? subtitle;
  final String? author;
  final String? publisher;
  final int? firstPublishYear;
  final String? editionInfo;
  final String? isbn13;
  final String? isbn10;
  final String? language;
  final String? physicalDescription;
  final List<String>? tags;
  final List<String>? subjects;
  final double? rating;
  final String? ratingCount;
  final String? description;
  final String? coverUrl;

  const BookDetailScreen({
    super.key,
    this.book,
    this.currentPage,
    this.totalPage,
    this.title,
    this.subtitle,
    this.author,
    this.publisher,
    this.firstPublishYear,
    this.editionInfo,
    this.isbn13,
    this.isbn10,
    this.language,
    this.physicalDescription,
    this.tags,
    this.subjects,
    this.rating,
    this.ratingCount,
    this.description,
    this.coverUrl,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _isBookmarked = true;

  @override
  Widget build(BuildContext context) {
    final title = widget.book?.title ?? widget.title ?? 'Filosofi Teras';
    final subtitle = widget.subtitle ??
        'Filsafat Yunani-Romawi Kuno Untuk Mental Tangguh Masa Kini';
    final author = widget.author ?? 'Henry Manampiring';
    final totalPage = widget.book?.pageCount ?? widget.totalPage ?? 320;
    final currentPage = widget.currentPage ?? 142;
    final firstPublishYear =
        widget.book?.firstPublishYear ?? widget.firstPublishYear ?? 2019;
    final publisher =
        widget.book?.publisher ?? widget.publisher ?? 'Penerbit Buku Kompas';
    final isbn13 = widget.isbn13 ?? '9786232463034';
    final isbn10 = widget.isbn10 ?? '6232463033';
    final language =
        widget.book?.language ?? widget.language ?? 'Indonesia';
    final physicalDesc =
        widget.physicalDescription ?? 'xxviii + 297 hal. (Total 320)';
    final tags = widget.tags ?? const ['Pengembangan Diri', 'Stoisisme'];
    final subjects = widget.subjects ??
        const ['Filsafat', 'Self-Improvement', 'Psikologi Populer'];
    final rating = widget.rating ?? 4.8;
    final ratingCount = widget.ratingCount ?? '1.2k';
    final description = widget.book?.description.isNotEmpty == true
        ? widget.book!.description
        : (widget.description ??
            'Lebih dari 2.000 tahun lalu, sebuah mazhab filsafat menemukan '
                'akar masalah dan juga solusi dari banyak emosi negatif. '
                'Stoisisme, atau Filosofi Teras, adalah filsafat Yunani-Romawi '
                'kuno yang bisa membantu kita mengatasi emosi negatif dan '
                'menghasilkan mental yang tangguh dalam menghadapi naik turunnya '
                'kehidupan. Jauh dari kesan filsafat sebagai topik berat dan '
                'mengawang-awang, Filosofi Teras justru bersifat praktis dan '
                'relevan dengan kehidupan Generasi Milenial dan Gen-Z masa kini.');

    final coverUrl = widget.coverUrl ??
        (widget.book?.coverId.isNotEmpty == true
            ? 'https://covers.openlibrary.org/b/id/${widget.book!.coverId}-L.jpg'
            : null);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, title),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 12),

            BookCover3D(
              coverUrl: coverUrl,
              title: title,
            ),
            const SizedBox(height: 24),

            BookHeaderInfo(
              title: title,
              subtitle: subtitle,
              author: author,
              totalPage: totalPage,
              publishYear: firstPublishYear,
              tags: tags,
              rating: rating,
              ratingCount: ratingCount,
            ),
            const SizedBox(height: 24),

            BookReadingProgressCard(
              currentPage: currentPage,
              totalPage: totalPage,
              onContinue: () => _navigateToSessionScreen(context),
            ),
            const SizedBox(height: 24),

            BookAboutSection(description: description),
            const SizedBox(height: 24),

            BookSpecificationsSection(
              isbn13: isbn13,
              isbn10: isbn10,
              publisher: publisher,
              publishYear: firstPublishYear,
              editionInfo: widget.editionInfo ?? 'Cetakan 2020',
              language: language,
              physicalDesc: physicalDesc,
              subjects: subjects,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: BookBottomActionBar(
        currentPage: currentPage,
        totalPage: totalPage,
        onOpenSession: () => _navigateToSessionScreen(context),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, String title) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        },
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Detail Buku',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.share_outlined,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tautan buku disalin'),
                duration: Duration(seconds: 1),
              ),
            );
          },
        ),
        IconButton(
          icon: Icon(
            _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            color: _isBookmarked ? AppColors.primary : AppColors.textPrimary,
            size: 22,
          ),
          onPressed: () {
            setState(() {
              _isBookmarked = !_isBookmarked;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isBookmarked
                      ? 'Buku disimpan ke bookmark'
                      : 'Bookmark dihapus',
                ),
                duration: const Duration(seconds: 1),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _navigateToSessionScreen(BuildContext context) {
    final title = widget.book?.title ?? widget.title ?? 'Filosofi Teras';
    final author = widget.author ?? 'Henry Manampiring';
    final totalPage = widget.book?.pageCount ?? widget.totalPage ?? 320;
    final currentPage = widget.currentPage ?? 142;
    final coverUrl = widget.coverUrl ??
        (widget.book?.coverId.isNotEmpty == true
            ? 'https://covers.openlibrary.org/b/id/${widget.book!.coverId}-L.jpg'
            : '');

    ReadingSessionManager.instance.startSession(
      title: title,
      author: author,
      coverUrl: coverUrl,
      startPage: currentPage,
      totalPage: totalPage,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SessionScreen(),
      ),
    );
  }
}

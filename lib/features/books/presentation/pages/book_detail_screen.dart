import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../home/data/home_service.dart';
import '../../../profile/data/profile_repository.dart';
import '../../../reading_session/presentation/reading_session_screen.dart';
import '../../data/book_model.dart';
import '../../data/book_repository.dart';
import '../widgets/book_about_section.dart';
import '../widgets/book_bottom_action_bar.dart';
import '../widgets/book_cover_3d.dart';
import '../widgets/book_header_info.dart';
import '../widgets/book_reading_progress_card.dart';
import '../widgets/book_specifications_section.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final BookModel? book;
  final int? bookId;
  final String? workKey;
  final ValueChanged<BookModel>? onBookUpdated;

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
    this.bookId,
    this.workKey,
    this.onBookUpdated,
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
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  BookModel? _book;
  bool _isBookmarked = false;
  bool _isTogglingBookmark = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _isBookmarked = _resolveFavoriteFromBook(widget.book, fallback: false);

    final hasTarget =
        (_effectiveBookId != null && _effectiveBookId! > 0) ||
        (_effectiveWorkKey != null && _effectiveWorkKey!.isNotEmpty);

    if (hasTarget) {
      _isLoadingDetail = _book == null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fetchBookDetail();
        }
      });
    }
  }

  int? get _effectiveBookId => widget.bookId ?? _book?.id ?? widget.book?.id;

  String? get _effectiveWorkKey {
    final key = widget.workKey ?? _book?.bookApiKey ?? widget.book?.bookApiKey;
    return (key != null && key.trim().isNotEmpty) ? key.trim() : null;
  }

  Future<void> _fetchBookDetail({bool refresh = false}) async {
    final id = _effectiveBookId;
    final workKey = _effectiveWorkKey;
    if ((id == null || id <= 0) && (workKey == null || workKey.isEmpty)) {
      return;
    }

    setState(() {
      _isLoadingDetail = true;
      _errorMessage = null;
    });

    try {
      final fetched = await ref
          .read(bookRepositoryProvider)
          .getBookDetail(
            id: (id != null && id > 0) ? id : null,
            workKey: workKey,
            refresh: refresh,
          );

      if (!mounted) {
        return;
      }

      if (fetched != null) {
        final resolvedFavorite = _resolveFavoriteFromBook(
          fetched,
          fallback: _isBookmarked,
        );
        setState(() {
          _book = fetched;
          _isBookmarked = resolvedFavorite;
          _isLoadingDetail = false;
        });
        widget.onBookUpdated?.call(fetched);
      } else {
        setState(() {
          _isLoadingDetail = false;
          if (_book == null) {
            _errorMessage = 'Detail buku tidak ditemukan.';
          }
        });
      }
    } on BookRepositoryException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingDetail = false;
        if (_book == null) {
          _errorMessage = e.message;
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingDetail = false;
        if (_book == null) {
          _errorMessage = 'Gagal memuat detail buku. Silakan coba lagi.';
        }
      });
    }
  }

  Future<void> _toggleBookmark() async {
    if (_isTogglingBookmark) return;

    final bookId = _effectiveBookId;
    if (bookId == null || bookId <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tunggu detail buku selesai dimuat sebelum memfavoritkan.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final previousValue = _isBookmarked;
    final nextValue = !previousValue;

    setState(() {
      _isBookmarked = nextValue;
      _isTogglingBookmark = true;
    });

    try {
      final savedFavorite = await ref
          .read(bookRepositoryProvider)
          .setBookFavorite(bookId: bookId, isFavorite: nextValue);

      if (!mounted) return;

      setState(() {
        _isBookmarked = savedFavorite;
        _isTogglingBookmark = false;
      });
      ref.invalidate(profileOverviewProvider(null));
      ref.invalidate(homeDataProvider);
      ref.read(readingDataVersionProvider.notifier).bump();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedFavorite
                ? 'Buku disimpan ke favorit'
                : 'Buku dihapus dari favorit',
          ),
          duration: const Duration(seconds: 1),
        ),
      );

      await _fetchBookDetail();
      if (!mounted) return;

      // Jika hasil fetch detail masih mengembalikan userBook.isFavorite == false
      // padahal mutasi baru saja menyimpan savedFavorite == true, pertahankan savedFavorite
      final fetchedFav = _book?.userBook?.isFavorite;
      setState(() {
        _isBookmarked = (savedFavorite && fetchedFav == false)
            ? true
            : (fetchedFav ?? savedFavorite);
      });
    } on BookRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _isBookmarked = previousValue;
        _isTogglingBookmark = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBookmarked = previousValue;
        _isTogglingBookmark = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status favorit.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool _resolveFavoriteFromBook(BookModel? book, {bool? fallback}) {
    if (book?.userBook?.isFavorite != null) {
      return book!.userBook!.isFavorite;
    }
    return fallback ?? _isBookmarked;
  }

  String get _resolvedTitle => _book?.title ?? widget.title ?? 'Detail Buku';

  String? get _resolvedSubtitle => widget.subtitle;

  String get _resolvedAuthor {
    if (_book != null) {
      return _book!.primaryAuthor;
    }
    return widget.author ?? 'Penulis tidak diketahui';
  }

  int get _resolvedTotalPage => _book?.pageCount ?? widget.totalPage ?? 0;

  int get _resolvedCurrentPage =>
      _book?.userBook?.currentPage ?? widget.currentPage ?? 0;

  /// Buku dianggap sudah dimulai jika statusnya READING/COMPLETED atau sudah ada progres halaman.
  bool get _hasStarted {
    final status = _book?.userBook?.status;
    return status == 'READING' ||
        status == 'COMPLETED' ||
        _resolvedCurrentPage > 0;
  }

  String get _resolvedReadingStatus {
    final status = _book?.userBook?.status;
    if (status != null && status.trim().isNotEmpty) {
      return status;
    }
    return _resolvedCurrentPage > 0 ? 'READING' : 'NEW';
  }

  int get _resolvedPublishYear =>
      _book?.firstPublishYear ?? widget.firstPublishYear ?? 0;

  String get _resolvedPublisher {
    final p = _book?.publisher ?? widget.publisher ?? '';
    return p.trim().isNotEmpty ? p.trim() : '-';
  }

  String get _resolvedIsbn13 {
    if (_book != null) {
      return _book!.displayIsbn13;
    }
    final v = widget.isbn13 ?? '';
    return v.trim().isNotEmpty ? v.trim() : '-';
  }

  String get _resolvedIsbn10 {
    if (_book != null) {
      return _book!.displayIsbn10;
    }
    final v = widget.isbn10 ?? '';
    return v.trim().isNotEmpty && !v.startsWith('OL-') ? v.trim() : '-';
  }

  String get _resolvedLanguage {
    if (_book != null) {
      return _book!.displayLanguage;
    }
    final v = widget.language ?? '';
    return v.trim().isNotEmpty ? v.trim() : '-';
  }

  String get _resolvedPhysicalDesc {
    if (widget.physicalDescription != null &&
        widget.physicalDescription!.trim().isNotEmpty) {
      return widget.physicalDescription!.trim();
    }
    if (_resolvedTotalPage > 0) {
      return '$_resolvedTotalPage halaman';
    }
    return '-';
  }

  List<String> get _resolvedSubjects {
    if (_book != null) {
      return _book!.subjects.take(5).map((s) => s.name).toList();
    }
    return (widget.subjects ?? const []).take(5).toList();
  }

  List<String> get _resolvedTags {
    if (_book != null && _book!.subjects.isNotEmpty) {
      return _book!.subjects.take(3).map((s) => s.name).toList();
    }
    return widget.tags ?? const [];
  }

  double? get _resolvedRating => _book?.bookRate ?? widget.rating;

  String get _resolvedDescription {
    if (_book != null && _book!.description.trim().isNotEmpty) {
      return _book!.description.trim();
    }
    if (widget.description != null && widget.description!.trim().isNotEmpty) {
      return widget.description!.trim();
    }
    return 'Deskripsi buku belum tersedia.';
  }

  String? get _resolvedCoverUrl =>
      _book?.resolvedLargeCoverUrl ?? widget.coverUrl;

  @override
  Widget build(BuildContext context) {
    final hasBook = _book != null || widget.title != null;

    if (!hasBook && _isLoadingDetail) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(context, 'Detail Buku'),
        body: const BookDetailSkeleton(),
      );
    }

    if (!hasBook && _errorMessage != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(context, 'Detail Buku'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _fetchBookDetail(refresh: true),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Muat Ulang'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final title = _resolvedTitle;
    final currentPage = _resolvedCurrentPage;
    final totalPage = _resolvedTotalPage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, title),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _fetchBookDetail(refresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_isLoadingDetail) ...[
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primary,
                  backgroundColor: Color(0xFFE8E2DC),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 12),

              BookCover3D(coverUrl: _resolvedCoverUrl, title: title),
              const SizedBox(height: 24),

              BookHeaderInfo(
                title: title,
                subtitle: _resolvedSubtitle,
                author: _resolvedAuthor,
                totalPage: totalPage,
                publishYear: _resolvedPublishYear,
                tags: _resolvedTags,
                rating: _resolvedRating,
                ratingCount: widget.ratingCount,
                readingStatus: _resolvedReadingStatus,
              ),
              const SizedBox(height: 24),

              BookReadingProgressCard(
                currentPage: currentPage,
                totalPage: totalPage,
                onContinue: () => _navigateToSessionScreen(context),
                hasStarted: _hasStarted,
                readingStatus: _resolvedReadingStatus,
              ),
              const SizedBox(height: 24),

              BookAboutSection(description: _resolvedDescription),
              const SizedBox(height: 24),

              BookSpecificationsSection(
                isbn13: _resolvedIsbn13,
                isbn10: _resolvedIsbn10,
                publisher: _resolvedPublisher,
                publishYear: _resolvedPublishYear,
                editionInfo: widget.editionInfo,
                language: _resolvedLanguage,
                physicalDesc: _resolvedPhysicalDesc,
                subjects: _resolvedSubjects,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BookBottomActionBar(
        currentPage: currentPage,
        totalPage: totalPage,
        onOpenSession: () => _navigateToSessionScreen(context),
        hasStarted: _hasStarted,
        readingStatus: _resolvedReadingStatus,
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
            Navigator.pop(context, _book);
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
          onPressed: () async {
            final workKey = _effectiveWorkKey;
            final link = (workKey != null && workKey.startsWith('/works/'))
                ? 'https://openlibrary.org$workKey'
                : '';
            final shareText = link.isNotEmpty
                ? '$_resolvedTitle oleh $_resolvedAuthor\n$link'
                : '$_resolvedTitle oleh $_resolvedAuthor';
            await Clipboard.setData(ClipboardData(text: shareText));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tautan buku disalin'),
                  duration: Duration(seconds: 1),
                ),
              );
            }
          },
        ),
        IconButton(
          icon: _isTogglingBookmark
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : Icon(
                  _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: _isBookmarked
                      ? AppColors.primary
                      : AppColors.textPrimary,
                  size: 22,
                ),
          onPressed: _isTogglingBookmark ? null : _toggleBookmark,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _navigateToSessionScreen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SessionScreen(bookId: _effectiveBookId?.toString()),
      ),
    );
  }
}

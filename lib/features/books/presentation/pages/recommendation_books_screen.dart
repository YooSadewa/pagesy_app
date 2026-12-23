import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:pagesy_frontend/core/navigation/app_navigation.dart';
import 'package:pagesy_frontend/core/widgets/app_bottom_nav_bar.dart';
import 'package:pagesy_frontend/core/widgets/app_skeleton.dart';
import 'package:pagesy_frontend/core/widgets/book_status_badge.dart';

import '../../../home/data/home_service.dart';
import '../../../profile/data/profile_repository.dart';
import '../../data/book_model.dart';
import '../../data/book_repository.dart';
import 'book_detail_screen.dart';

class RecommendationBooksScreen extends ConsumerStatefulWidget {
  final RecommendationType type;

  const RecommendationBooksScreen({super.key, required this.type});

  @override
  ConsumerState<RecommendationBooksScreen> createState() =>
      _RecommendationBooksScreenState();
}

class _RecommendationBooksScreenState
    extends ConsumerState<RecommendationBooksScreen> {
  static const int _perPage = 10;

  final ScrollController _scrollController = ScrollController();
  final Set<int> _bookmarkedIds = <int>{};
  final Set<int> _togglingBookmarkIds = <int>{};

  late RecommendationType _selectedType;
  List<BookModel> _books = const [];
  SearchPaginatorInfo _paginatorInfo = const SearchPaginatorInfo();
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _requestSequence = 0;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.type;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadRecommendations(resetPage: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoading || _isLoadingMore) {
      return;
    }
    if (!_paginatorInfo.hasMorePages) {
      return;
    }

    final threshold = _scrollController.position.maxScrollExtent - 200;
    if (_scrollController.position.pixels >= threshold) {
      _loadRecommendations(resetPage: false);
    }
  }

  Future<void> _loadRecommendations({required bool resetPage}) async {
    final requestId = ++_requestSequence;
    final nextPage = resetPage ? 1 : (_paginatorInfo.currentPage + 1);

    setState(() {
      if (resetPage) {
        _isLoading = true;
      } else {
        _isLoadingMore = true;
      }
      _errorMessage = null;
    });

    try {
      final response = await ref
          .read(bookRepositoryProvider)
          .getRecommendationList(
            type: _selectedType,
            page: nextPage,
            perPage: _perPage,
          );

      if (!mounted || requestId != _requestSequence) {
        return;
      }

      setState(() {
        _books = resetPage ? response.books : [..._books, ...response.books];
        _paginatorInfo = response.paginatorInfo;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } on BookRepositoryException catch (e) {
      if (!mounted || requestId != _requestSequence) {
        return;
      }
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } on TimeoutException {
      if (!mounted || requestId != _requestSequence) {
        return;
      }
      setState(() {
        _errorMessage = 'Waktu permintaan habis. Silakan muat ulang.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestSequence) {
        return;
      }
      setState(() {
        _errorMessage = 'Gagal memuat rekomendasi buku. Silakan muat ulang.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _syncBookFromDetail(BookModel updatedBook) {
    if (!mounted) {
      return;
    }
    setState(() {
      _books = _books
          .map((item) => item.id == updatedBook.id ? updatedBook : item)
          .toList();
    });
  }

  Future<void> _openBookDetail(BookModel book) async {
    final result = await Navigator.push<BookModel>(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(
          book: book,
          bookId: book.id > 0 ? book.id : null,
          workKey: book.bookApiKey.isNotEmpty ? book.bookApiKey : null,
          onBookUpdated: _syncBookFromDetail,
          currentPage: book.userBook?.currentPage,
        ),
      ),
    );
    if (result != null) {
      _syncBookFromDetail(result);
    }
  }

  Future<void> _toggleBookmark(BookModel book) async {
    if (book.id <= 0 || _togglingBookmarkIds.contains(book.id)) {
      return;
    }

    final currentlySaved =
        _bookmarkedIds.contains(book.id) ||
        (book.userBook?.isFavorite ?? false);
    final nextSaved = !currentlySaved;
    final serverBaseSaved = book.userBook?.isFavorite ?? false;

    setState(() {
      _togglingBookmarkIds.add(book.id);
      if (nextSaved != serverBaseSaved) {
        _bookmarkedIds.add(book.id);
      } else {
        _bookmarkedIds.remove(book.id);
      }
    });

    try {
      final savedFavorite = await ref
          .read(bookRepositoryProvider)
          .setBookFavorite(bookId: book.id, isFavorite: nextSaved);

      if (!mounted) return;

      setState(() {
        _togglingBookmarkIds.remove(book.id);
        if (savedFavorite != serverBaseSaved) {
          _bookmarkedIds.add(book.id);
        } else {
          _bookmarkedIds.remove(book.id);
        }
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
    } on BookRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _togglingBookmarkIds.remove(book.id);
        if (currentlySaved != serverBaseSaved) {
          _bookmarkedIds.add(book.id);
        } else {
          _bookmarkedIds.remove(book.id);
        }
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
        _togglingBookmarkIds.remove(book.id);
        if (currentlySaved != serverBaseSaved) {
          _bookmarkedIds.add(book.id);
        } else {
          _bookmarkedIds.remove(book.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status favorit.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  String? _formatEstimatedHours(int pageCount) {
    if (pageCount <= 0) {
      return null;
    }
    final hours = (pageCount / 65).clamp(0.5, 99.9);
    return '~${hours.toStringAsFixed(1)} Jam';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        shape: const Border(
          bottom: BorderSide(color: AppColors.border, width: 0.8),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            size: 22,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedType.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              _selectedType.subtitle,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildCategoryTabs(),
          Expanded(child: _buildBody()),
        ],
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.home),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: const BoxDecoration(
        color: AppColors.background,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final type in RecommendationType.values) ...[
              if (type != RecommendationType.values.first)
                const SizedBox(width: 8),
              ChoiceChip(
                label: Text(
                  type.chipLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _selectedType == type
                        ? Colors.white
                        : AppColors.textSecondary,
                  ),
                ),
                selected: _selectedType == type,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                side: BorderSide(
                  color: _selectedType == type
                      ? AppColors.primary
                      : AppColors.border,
                ),
                showCheckmark: false,
                onSelected: (selected) {
                  if (!selected || _selectedType == type) return;
                  setState(() {
                    _selectedType = type;
                    _books = const [];
                    _paginatorInfo = const SearchPaginatorInfo();
                  });
                  _loadRecommendations(resetPage: true);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _books.isEmpty) {
      return const BookGridSkeleton(itemCount: 6);
    }

    if (_errorMessage != null && _books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _loadRecommendations(resetPage: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_books.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Belum ada rekomendasi buku tersedia saat ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadRecommendations(resetPage: true),
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 14,
                childAspectRatio: 0.60,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildBookGridCard(_books[index]),
                childCount: _books.length,
              ),
            ),
          ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: BookGridSkeleton(
                itemCount: 2,
                padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
                shrinkWrap: true,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBookGridCard(BookModel book) {
    final coverUrl = book.resolvedCoverUrl;
    final estimatedHours = _formatEstimatedHours(book.pageCount);
    final isBookmarked =
        _bookmarkedIds.contains(book.id) ||
        (book.userBook?.isFavorite ?? false);

    return Material(
      color: AppColors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openBookDetail(book),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: const Color(0xFFF3EFEA)),
                      if (coverUrl != null && coverUrl.isNotEmpty)
                        Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.menu_book_outlined,
                              color: AppColors.textMuted,
                              size: 28,
                            ),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: BookStatusBadge(
                          status: book.userBook?.status ?? 'NEW',
                          compact: true,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: const CircleBorder(
                            side: BorderSide(color: AppColors.border),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _togglingBookmarkIds.contains(book.id)
                                ? null
                                : () => _toggleBookmark(book),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: _togglingBookmarkIds.contains(book.id)
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : Icon(
                                      isBookmarked
                                          ? Icons.bookmark
                                          : Icons.bookmark_add_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                            ),
                          ),
                        ),
                      ),
                      if (estimatedHours != null)
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC3C3633),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              estimatedHours,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                book.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                book.primaryAuthor,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (book.bookRate != null) ...[
                    const Icon(Icons.star, color: Color(0xFFD98A2B), size: 14),
                    const SizedBox(width: 4),
                    Text(
                      book.bookRate!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    book.pageCount > 0 ? '${book.pageCount} Hal' : '-',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

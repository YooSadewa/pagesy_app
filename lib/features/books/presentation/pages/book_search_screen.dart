import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:pagesy_frontend/core/navigation/app_navigation.dart';
import 'package:pagesy_frontend/core/widgets/app_bottom_nav_bar.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_manager.dart';

import '../../data/book_model.dart';
import '../../data/book_repository.dart';
import '../widgets/book_cover_image.dart';
import 'book_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const int _perPage = 10;

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  BookSearchSort _selectedSort = BookSearchSort.relevance;

  List<BookModel> _books = const [];
  SearchPaginatorInfo _paginatorInfo = const SearchPaginatorInfo();
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _requestSequence = 0;

  // Simpan status favorit lokal sementara (hingga mutasi toggle favorite tersedia)
  final Set<int> _localFavoriteOverrides = {};
  final Set<int> _togglingFavoriteIds = {};
  final Map<int, String> _localStatusOverrides = {};
  final Map<int, int> _localPageOverrides = {};

  @override
  void initState() {
    super.initState();
    ReadingSessionManager.instance.addListener(_onSessionStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _performSearch(resetPage: true);
    });
  }

  void _onSessionStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _performSearch({bool resetPage = true}) async {
    final requestId = ++_requestSequence;
    final cleanQuery = _searchController.text.trim();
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
      final repo = ref.read(bookRepositoryProvider);

      final SearchBooksResult response;
      if (cleanQuery.isNotEmpty) {
        response = await repo.searchAndCacheBooks(
          query: cleanQuery,
          sort: _selectedSort,
          page: nextPage,
          perPage: _perPage,
        );
      } else if (_selectedSort == BookSearchSort.relevance && resetPage) {
        final recommended = await repo.getRecommendedBooks(limit: _perPage);
        response = SearchBooksResult(
          books: recommended,
          paginatorInfo: SearchPaginatorInfo(
            total: recommended.length,
            currentPage: 1,
            lastPage: 1,
            perPage: _perPage,
            hasMorePages: false,
          ),
        );
      } else {
        response = await repo.searchBooks(
          sort: _selectedSort,
          page: nextPage,
          perPage: _perPage,
        );
      }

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
        _errorMessage = 'Waktu pencarian habis. Silakan muat ulang.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestSequence) {
        return;
      }
      setState(() {
        _errorMessage = 'Gagal memuat hasil pencarian. Silakan muat ulang.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onSearchQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        _performSearch(resetPage: true);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ReadingSessionManager.instance.removeListener(_onSessionStateChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasSearchQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _performSearch(resetPage: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header Top Bar
                _buildHeader(),
                const SizedBox(height: 16),

                // 2. Search Bar & Filter Button
                _buildSearchBar(),
                const SizedBox(height: 16),

                // 3. Header Rekomendasi Pilihan / Hasil Pencarian
                if (!hasSearchQuery &&
                    _selectedSort == BookSearchSort.relevance) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rekomendasi Pilihan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${_paginatorInfo.total} Buku Pilihan',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  _buildResultHeader(_paginatorInfo.total),
                  const SizedBox(height: 14),
                ],

                if (_isLoading && _books.isNotEmpty) ...[
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.primary,
                    backgroundColor: Color(0xFFE8E2DC),
                  ),
                  const SizedBox(height: 12),
                ],

                if (_errorMessage != null) _buildErrorBanner(),

                // 4. Daftar Buku Hasil Pencarian / Rekomendasi
                if (_isLoading && _books.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_books.isEmpty)
                  _buildEmptyState(hasSearchQuery)
                else ...[
                  ..._books.map(
                    (book) => Padding(
                      padding: const EdgeInsets.only(bottom: 14.0),
                      child: _buildBookCard(book),
                    ),
                  ),
                  if (_paginatorInfo.hasMorePages) _buildLoadMoreButton(),
                ],

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.search),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildHeader() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 20,
          backgroundColor: Color(0xFFEAD8CD),
          child: Text(
            'P',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pagesy',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Jelajahi Katalog Buku',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_fire_department,
                color: ReadingSessionManager.instance.isStreakCompletedToday
                    ? AppColors.streakGreen
                    : AppColors.primary,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                '${ReadingSessionManager.instance.currentStreak}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    final hasText = _searchController.text.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchQueryChanged,
                    onSubmitted: (_) {
                      _debounce?.cancel();
                      _performSearch(resetPage: true);
                    },
                    decoration: const InputDecoration(
                      hintText: 'Cari judul buku...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (hasText)
                  GestureDetector(
                    onTap: () {
                      _debounce?.cancel();
                      _searchController.clear();
                      _performSearch(resetPage: true);
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _showSortBottomSheet,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCECEC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5A9A9)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFB3261E),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage ?? 'Terjadi kesalahan',
              style: const TextStyle(fontSize: 12, color: Color(0xFF7A1C16)),
            ),
          ),
          TextButton.icon(
            onPressed: () => _performSearch(resetPage: true),
            icon: const Icon(
              Icons.refresh_rounded,
              size: 15,
              color: AppColors.primary,
            ),
            label: const Text(
              'Muat Ulang',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- RESULT HEADER & SORT ---

  Widget _buildResultHeader(int totalCount) {
    final query = _searchController.text.trim();

    final String resultText = query.isNotEmpty
        ? 'Hasil "$query" ($totalCount)'
        : 'Menampilkan $totalCount buku';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            resultText,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        GestureDetector(
          onTap: _showSortBottomSheet,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Text(
                  'Urutkan: ${_selectedSort.label}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showSortBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 16.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Urutkan Berdasarkan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                ...BookSearchSort.values.map((option) {
                  final isSelected = _selectedSort == option;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option.label,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedSort = option;
                      });
                      Navigator.pop(context);
                      _performSearch(resetPage: true);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- PAGINATION ---

  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: OutlinedButton(
          onPressed: _isLoadingMore
              ? null
              : () => _performSearch(resetPage: false),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          ),
          child: _isLoadingMore
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : const Text(
                  'Muat Lebih Banyak',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
        ),
      ),
    );
  }

  // --- EMPTY STATE ---

  Widget _buildEmptyState(bool hasSearchQuery) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFF7ECE4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Buku Tidak Ditemukan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasSearchQuery
                ? 'Tidak ada buku yang cocok dengan "${_searchController.text}". '
                      'Coba periksa ejaan atau muat ulang.'
                : 'Belum ada buku yang tersedia saat ini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => _performSearch(resetPage: true),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Muat Ulang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              if (hasSearchQuery)
                OutlinedButton.icon(
                  onPressed: () {
                    _debounce?.cancel();
                    _searchController.clear();
                    _performSearch(resetPage: true);
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Reset Pencarian'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // --- CARD BUKU DINAMIS ---

  String _effectiveStatus(BookModel book) {
    return _localStatusOverrides[book.id] ?? book.userBook?.status ?? 'NEW';
  }

  int _effectiveCurrentPage(BookModel book) {
    return _localPageOverrides[book.id] ?? book.userBook?.currentPage ?? 0;
  }

  bool _effectiveFavorite(BookModel book) {
    final base = book.userBook?.isFavorite ?? false;
    return _localFavoriteOverrides.contains(book.id) ? !base : base;
  }

  Future<void> _toggleFavorite(BookModel book) async {
    if (book.id <= 0 || _togglingFavoriteIds.contains(book.id)) {
      return;
    }

    final previousFavorite = _effectiveFavorite(book);
    final nextFavorite = !previousFavorite;

    setState(() {
      _togglingFavoriteIds.add(book.id);
      if (_localFavoriteOverrides.contains(book.id)) {
        _localFavoriteOverrides.remove(book.id);
      } else {
        _localFavoriteOverrides.add(book.id);
      }
    });

    try {
      final savedFavorite = await ref
          .read(bookRepositoryProvider)
          .setBookFavorite(bookId: book.id, isFavorite: nextFavorite);

      if (!mounted) return;

      final base = book.userBook?.isFavorite ?? false;
      setState(() {
        _togglingFavoriteIds.remove(book.id);
        if (savedFavorite != base) {
          _localFavoriteOverrides.add(book.id);
        } else {
          _localFavoriteOverrides.remove(book.id);
        }
      });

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
        _togglingFavoriteIds.remove(book.id);
        if (_localFavoriteOverrides.contains(book.id)) {
          _localFavoriteOverrides.remove(book.id);
        } else {
          _localFavoriteOverrides.add(book.id);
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
        _togglingFavoriteIds.remove(book.id);
        if (_localFavoriteOverrides.contains(book.id)) {
          _localFavoriteOverrides.remove(book.id);
        } else {
          _localFavoriteOverrides.add(book.id);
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
          currentPage: _effectiveCurrentPage(book),
        ),
      ),
    );
    if (result != null) {
      _syncBookFromDetail(result);
    }
  }

  Widget _buildBookCard(BookModel book) {
    final status = _effectiveStatus(book);
    final currentPage = _effectiveCurrentPage(book);
    final isFavorite = _effectiveFavorite(book);
    final isReading = status == 'READING';

    final double progress = book.pageCount > 0
        ? (currentPage / book.pageCount).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (progress * 100).toInt();

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openBookDetail(book),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverImage(
                  imageUrl: book.resolvedCoverUrl,
                  width: 75,
                  height: 110,
                  borderRadius: BorderRadius.circular(8),
                  fallbackTitle: book.title,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStatusBadge(book, status, currentPage),
                          GestureDetector(
                            onTap: _togglingFavoriteIds.contains(book.id)
                                ? null
                                : () => _toggleFavorite(book),
                            child: Icon(
                              isFavorite
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              color: isFavorite
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        book.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontFamily: 'Serif',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        book.primaryAuthor,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            book.bookRate != null
                                ? book.bookRate!.toStringAsFixed(1)
                                : '-',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (book.firstPublishYear > 0)
                            Text(
                              ' · ${book.firstPublishYear}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                      if (isReading) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            backgroundColor: const Color(0xFFE8E2DC),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$percent% selesai',
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              book.pageCount > 0
                                  ? '$currentPage/${book.pageCount} hal'
                                  : '$currentPage hal',
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.category_outlined,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          book.primaryCategory,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (book.pageCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '• ${book.pageCount} Hal',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildActionButton(book, status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BookModel book, String status, int currentPage) {
    if (status == 'READING') {
      final pageText = book.pageCount > 0
          ? 'hal $currentPage/${book.pageCount}'
          : 'hal $currentPage';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.streakGreenBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Sedang Dibaca ($pageText)',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AppColors.streakGreen,
          ),
        ),
      );
    } else if (status == 'COMPLETED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF1FA),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 11, color: Color(0xFF3B71CA)),
            SizedBox(width: 3),
            Text(
              'Selesai Dibaca',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3B71CA),
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.tagOrangeBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Buku Baru',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      );
    }
  }

  Widget _buildActionButton(BookModel book, String status) {
    if (status == 'READING') {
      return ElevatedButton.icon(
        onPressed: () => _openBookDetail(book),
        icon: const Icon(Icons.menu_book, size: 13, color: AppColors.primary),
        label: const Text(
          'Lanjut',
          style: TextStyle(fontSize: 11, color: AppColors.primary),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.tagOrangeBg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } else if (status == 'COMPLETED') {
      return ElevatedButton.icon(
        onPressed: () {
          setState(() {
            _localPageOverrides[book.id] = 0;
            _localStatusOverrides[book.id] = 'READING';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Mulai membaca ulang "${book.title}"'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        icon: const Icon(Icons.refresh, size: 13, color: Colors.white),
        label: const Text(
          'Baca Ulang',
          style: TextStyle(fontSize: 11, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.streakGreen,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } else {
      return ElevatedButton.icon(
        onPressed: () {
          setState(() {
            _localPageOverrides[book.id] = 1;
            _localStatusOverrides[book.id] = 'READING';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Buku "${book.title}" ditambahkan ke Sedang Dibaca!',
              ),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        icon: const Icon(
          Icons.bookmark_add_outlined,
          size: 13,
          color: AppColors.textPrimary,
        ),
        label: const Text(
          'Mulai Baca',
          style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEFE8E1),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }
}

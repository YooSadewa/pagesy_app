import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:pagesy_frontend/core/navigation/app_navigation.dart';
import 'package:pagesy_frontend/core/widgets/app_bottom_nav_bar.dart';
import 'package:pagesy_frontend/core/widgets/app_header.dart';
import 'package:pagesy_frontend/core/widgets/app_skeleton.dart';
import 'package:pagesy_frontend/core/widgets/book_status_badge.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/notifications/presentation/notifications_screen.dart';
import 'package:pagesy_frontend/features/profile/data/profile_repository.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_manager.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_session_screen.dart';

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
  String? _selectedSubjectId;
  String? _selectedSubjectName;
  String? _selectedReadingStatus;
  List<SubjectModel> _subjects = const [];
  bool _subjectsLoaded = false;
  bool _loadingSubjects = false;

  List<BookModel> _books = const [];
  SearchPaginatorInfo _paginatorInfo = const SearchPaginatorInfo();
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _requestSequence = 0;

  final Set<int> _localFavoriteOverrides = {};
  final Set<int> _togglingFavoriteIds = {};
  int _seenDataVersion = 0;
  bool _pendingRefresh = false;

  bool get _hasActiveFilters =>
      _selectedSubjectId != null ||
      _selectedReadingStatus != null ||
      _selectedSort != BookSearchSort.relevance;

  @override
  void initState() {
    super.initState();
    _seenDataVersion = ref.read(readingDataVersionProvider);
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
          subjectId: _selectedSubjectId,
          readingStatus: _selectedReadingStatus,
          sort: _selectedSort,
          page: nextPage,
          perPage: _perPage,
        );
      } else if (!_hasActiveFilters && resetPage) {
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
          subjectId: _selectedSubjectId,
          readingStatus: _selectedReadingStatus,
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
    ref.listen<int>(readingDataVersionProvider, (previous, next) {
      if (next != _seenDataVersion) {
        _pendingRefresh = true;
        if (ref.read(mainTabProvider) == MainTab.search && mounted) {
          _pendingRefresh = false;
          _seenDataVersion = next;
          _performSearch(resetPage: true);
        }
      }
    });
    ref.listen<MainTab>(mainTabProvider, (previous, next) {
      if (next == MainTab.search && _pendingRefresh && mounted) {
        _pendingRefresh = false;
        _seenDataVersion = ref.read(readingDataVersionProvider);
        _performSearch(resetPage: true);
      }
    });

    final hasSearchQuery = _searchController.text.trim().isNotEmpty;
    final homeDataAsync = ref.watch(homeDataProvider);
    final homeData = homeDataAsync.maybeWhen(
      data: (d) => d,
      orElse: () => null,
    );
    final showHeaderSkeleton = homeDataAsync.isLoading && homeData == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(homeDataProvider);
            await _performSearch(resetPage: true);
          },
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
                if (showHeaderSkeleton)
                  const AppSkeletonScope(child: AppHeaderSkeleton())
                else
                  _buildHeader(homeData),
                const SizedBox(height: 16),

                // 2. Search Bar & Filter Button
                _buildSearchBar(),
                if (_selectedSubjectName != null ||
                    _selectedReadingStatus != null) ...[
                  const SizedBox(height: 10),
                  _buildActiveFilterChips(),
                ],
                const SizedBox(height: 16),

                // 3. Header Rekomendasi Pilihan / Hasil Pencarian
                if (!hasSearchQuery && !_hasActiveFilters) ...[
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
                  const BookListSkeleton(itemCount: 4)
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

  Widget _buildHeader(Map<String, dynamic>? homeData) {
    final user = homeData?['user'] as Map<String, dynamic>?;
    final streak = homeData?['streak'] as Map<String, dynamic>?;
    final username = (user?['username'] ?? user?['name'] ?? '').toString();
    final avatarPath = user?['avatarPath'] as String?;
    final streakCount =
        (streak?['currentStreak'] as num?)?.toInt() ??
        ReadingSessionManager.instance.currentStreak;
    final unreadCount =
        (homeData?['unreadNotificationsCount'] as num?)?.toInt() ?? 0;

    return AppHeader(
      username: username,
      streakCount: streakCount,
      avatarPath: avatarPath,
      unreadNotificationCount: unreadCount,
      onNotificationTap: () async {
        final changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
        if (mounted && changed == true) {
          ref.invalidate(homeDataProvider);
        }
      },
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
                      hintText: 'Cari judul buku atau nama penulis...',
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
          onTap: _showFilterBottomSheet,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _hasActiveFilters ? AppColors.tagOrangeBg : AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _hasActiveFilters ? AppColors.primary : AppColors.border,
              ),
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

  String _readingStatusLabel(String status) {
    return switch (status) {
      'NEW' => 'Baru',
      'READING' => 'Sedang Dibaca',
      'COMPLETED' => 'Selesai',
      _ => 'Semua',
    };
  }

  Widget _buildActiveFilterChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (_selectedSubjectName != null)
          InputChip(
            label: Text(
              'Kategori: $_selectedSubjectName',
              style: const TextStyle(fontSize: 11.5, color: AppColors.primary),
            ),
            backgroundColor: AppColors.tagOrangeBg,
            deleteIconColor: AppColors.primary,
            onDeleted: () {
              setState(() {
                _selectedSubjectId = null;
                _selectedSubjectName = null;
              });
              _performSearch(resetPage: true);
            },
          ),
        if (_selectedReadingStatus != null)
          InputChip(
            label: Text(
              'Status: ${_readingStatusLabel(_selectedReadingStatus!)}',
              style: const TextStyle(fontSize: 11.5, color: AppColors.primary),
            ),
            backgroundColor: AppColors.tagOrangeBg,
            deleteIconColor: AppColors.primary,
            onDeleted: () {
              setState(() => _selectedReadingStatus = null);
              _performSearch(resetPage: true);
            },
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
          onTap: _showFilterBottomSheet,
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

  Future<void> _ensureSubjectsLoaded(StateSetter setModalState) async {
    if (_subjectsLoaded || _loadingSubjects) return;
    _loadingSubjects = true;
    try {
      final list = await ref.read(bookRepositoryProvider).getSubjects();
      if (!mounted) return;
      setState(() {
        _subjects = list;
        _subjectsLoaded = true;
        _loadingSubjects = false;
      });
      setModalState(() {});
    } catch (_) {
      if (!mounted) return;
      _loadingSubjects = false;
      setModalState(() {});
    }
  }

  void _showFilterBottomSheet() {
    String? tempSubjectId = _selectedSubjectId;
    String? tempSubjectName = _selectedSubjectName;
    String? tempStatus = _selectedReadingStatus;
    BookSearchSort tempSort = _selectedSort;
    bool requestedSubjects = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (!requestedSubjects) {
              requestedSubjects = true;
              _ensureSubjectsLoaded(setModalState);
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Filter & Urutkan',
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
                      const SizedBox(height: 6),
                      const Text(
                        'Kategori / Subject',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_loadingSubjects && _subjects.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: SkeletonChipRow(count: 5),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Semua'),
                              selected: tempSubjectId == null,
                              selectedColor: AppColors.tagOrangeBg,
                              onSelected: (_) {
                                setModalState(() {
                                  tempSubjectId = null;
                                  tempSubjectName = null;
                                });
                              },
                            ),
                            ..._subjects.map((subj) {
                              final selected = tempSubjectId == subj.id;
                              return ChoiceChip(
                                label: Text(subj.name),
                                selected: selected,
                                selectedColor: AppColors.tagOrangeBg,
                                onSelected: (_) {
                                  setModalState(() {
                                    tempSubjectId = selected ? null : subj.id;
                                    tempSubjectName = selected ? null : subj.name;
                                  });
                                },
                              );
                            }),
                          ],
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'Status Baca',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in <String?, String>{
                            null: 'Semua',
                            'NEW': 'Baru',
                            'READING': 'Sedang Dibaca',
                            'COMPLETED': 'Selesai',
                          }.entries)
                            ChoiceChip(
                              label: Text(entry.value),
                              selected: tempStatus == entry.key,
                              selectedColor: AppColors.tagOrangeBg,
                              onSelected: (_) {
                                setModalState(() => tempStatus = entry.key);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Urutkan Berdasarkan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...BookSearchSort.values.map((option) {
                        final isSelected = tempSort == option;
                        return ListTile(
                          dense: true,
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
                            setModalState(() => tempSort = option);
                          },
                        );
                      }),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedSubjectId = null;
                                  _selectedSubjectName = null;
                                  _selectedReadingStatus = null;
                                  _selectedSort = BookSearchSort.relevance;
                                });
                                Navigator.pop(context);
                                _performSearch(resetPage: true);
                              },
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedSubjectId = tempSubjectId;
                                  _selectedSubjectName = tempSubjectName;
                                  _selectedReadingStatus = tempStatus;
                                  _selectedSort = tempSort;
                                });
                                Navigator.pop(context);
                                _performSearch(resetPage: true);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Terapkan'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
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
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Memuat lebih banyak...',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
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
    return book.userBook?.status ?? 'NEW';
  }

  int _effectiveCurrentPage(BookModel book) {
    return book.userBook?.currentPage ?? 0;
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
      ref.invalidate(profileOverviewProvider(null));
      ref.invalidate(homeDataProvider);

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
                            child: _togglingFavoriteIds.contains(book.id)
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : Icon(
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
    return BookStatusBadge(
      status: status,
      currentPage: currentPage,
      totalPage: book.pageCount,
    );
  }

  Future<void> _startReadingSession(BookModel book) async {
    if (book.id <= 0) {
      await _openBookDetail(book);
      return;
    }

    final beforeVersion = ref.read(readingDataVersionProvider);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionScreen(bookId: book.id.toString()),
      ),
    );
    if (mounted && ref.read(readingDataVersionProvider) != beforeVersion) {
      _pendingRefresh = false;
      _seenDataVersion = ref.read(readingDataVersionProvider);
      _performSearch(resetPage: true);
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
        onPressed: () => _startReadingSession(book),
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
        onPressed: () => _startReadingSession(book),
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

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

enum FavoriteSort { newest, title, author }

class FavoriteBooksScreen extends ConsumerStatefulWidget {
  final ValueChanged<BookModel>? onBookTap;

  const FavoriteBooksScreen({super.key, this.onBookTap});

  @override
  ConsumerState<FavoriteBooksScreen> createState() =>
      _FavoriteBooksScreenState();
}

class _FavoriteBooksScreenState extends ConsumerState<FavoriteBooksScreen> {
  static const Color _spine = Color(0xFFEFEAE4);
  static const Color _star = Color(0xFFF2A516);
  static const int _maxPinned = 3;

  final TextEditingController _searchController = TextEditingController();
  FavoriteSort _sort = FavoriteSort.newest;
  String? _statusFilter;

  List<UserBookFavoriteItem> _items = const [];
  final Set<int> _pinningBookIds = {};
  final Set<int> _removingBookIds = {};
  bool _isLoading = true;
  String? _errorMessage;
  int _requestSequence = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadFavorites();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _pinnedCount => _items.where((e) => e.isPinned).length;

  Future<void> _loadFavorites() async {
    final requestId = ++_requestSequence;
    final query = _searchController.text.trim();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(bookRepositoryProvider)
          .getFavoriteBooks(search: query.isEmpty ? null : query);
      if (!mounted || requestId != _requestSequence) return;

      setState(() {
        _items = result;
        _isLoading = false;
      });
    } on BookRepositoryException catch (e) {
      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar buku favorit.';
        _isLoading = false;
      });
    }
  }

  Future<void> _togglePin(UserBookFavoriteItem item) async {
    final bookId = item.book.id;
    if (bookId <= 0 ||
        _pinningBookIds.contains(bookId) ||
        _removingBookIds.contains(bookId)) {
      return;
    }

    final nextPinned = !item.isPinned;
    if (nextPinned && _pinnedCount >= _maxPinned) {
      _showMessage('Maksimal $_maxPinned buku dapat disematkan ke profil.');
      return;
    }

    final previousItems = List<UserBookFavoriteItem>.from(_items);

    setState(() {
      _pinningBookIds.add(bookId);
      _items = _items
          .map(
            (e) => e.book.id == bookId ? e.copyWith(isPinned: nextPinned) : e,
          )
          .toList();
    });

    try {
      await ref
          .read(bookRepositoryProvider)
          .setBookPinned(bookId: bookId, isPinned: nextPinned);

      ref.invalidate(profileOverviewProvider(null));

      if (!mounted) return;
      _showMessage(
        nextPinned
            ? 'Buku disematkan ke profil ($_pinnedCount/$_maxPinned).'
            : 'Sematan buku dilepas ($_pinnedCount/$_maxPinned).',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _items = previousItems;
      });
      final text = e.toString().replaceFirst('Exception: ', '');
      _showMessage(text.isEmpty ? 'Gagal mengubah sematan buku.' : text);
    } finally {
      if (mounted) {
        setState(() {
          _pinningBookIds.remove(bookId);
        });
      }
    }
  }

  Future<void> _removeFavorite(UserBookFavoriteItem item) async {
    final bookId = item.book.id;
    if (bookId <= 0 ||
        _removingBookIds.contains(bookId) ||
        _pinningBookIds.contains(bookId)) {
      return;
    }

    setState(() {
      _removingBookIds.add(bookId);
    });

    try {
      await ref
          .read(bookRepositoryProvider)
          .setBookFavorite(bookId: bookId, isFavorite: false);

      if (!mounted) return;

      setState(() {
        _removingBookIds.remove(bookId);
        _items = _items.where((e) => e.book.id != bookId).toList();
      });

      ref.invalidate(profileOverviewProvider(null));
      ref.invalidate(homeDataProvider);
      ref.read(readingDataVersionProvider.notifier).bump();

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${item.book.title} dihapus dari favorit'),
            action: SnackBarAction(
              label: 'Urungkan',
              onPressed: () async {
                try {
                  await ref
                      .read(bookRepositoryProvider)
                      .setBookFavorite(bookId: bookId, isFavorite: true);
                  if (item.isPinned) {
                    await ref
                        .read(bookRepositoryProvider)
                        .setBookPinned(bookId: bookId, isPinned: true);
                  }
                  ref.invalidate(profileOverviewProvider(null));
                  ref.invalidate(homeDataProvider);
                  ref.read(readingDataVersionProvider.notifier).bump();
                  if (mounted) {
                    _loadFavorites();
                  }
                } catch (_) {}
              },
            ),
          ),
        );
    } on BookRepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _removingBookIds.remove(bookId));
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _removingBookIds.remove(bookId));
      _showMessage('Gagal menghapus buku dari favorit.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<UserBookFavoriteItem> get _visibleItems {
    final query = _searchController.text.trim().toLowerCase();
    final list = _items.where((item) {
      if (_statusFilter != null) {
        final normalized = BookReadingStatus.fromRaw(item.status).apiValue;
        if (normalized != _statusFilter) return false;
      }
      if (query.isEmpty) return true;
      final titleMatch = item.book.title.toLowerCase().contains(query);
      final authorMatch = item.book.primaryAuthor.toLowerCase().contains(query);
      return titleMatch || authorMatch;
    }).toList();

    switch (_sort) {
      case FavoriteSort.newest:
        list.sort((a, b) {
          final aDate =
              DateTime.tryParse(a.lastSessionAt ?? a.estimatedDate ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final bDate =
              DateTime.tryParse(b.lastSessionAt ?? b.estimatedDate ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });
        break;
      case FavoriteSort.title:
        list.sort(
          (a, b) =>
              a.book.title.toLowerCase().compareTo(b.book.title.toLowerCase()),
        );
        break;
      case FavoriteSort.author:
        list.sort(
          (a, b) => a.book.primaryAuthor.toLowerCase().compareTo(
            b.book.primaryAuthor.toLowerCase(),
          ),
        );
        break;
    }
    return list;
  }

  Future<void> _openItemDetail(UserBookFavoriteItem item) async {
    if (widget.onBookTap != null) {
      widget.onBookTap!(item.book);
      return;
    }

    final beforeVer = ref.read(readingDataVersionProvider);
    final updated = await Navigator.push<BookModel>(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(
          book: item.book,
          bookId: item.book.id > 0 ? item.book.id : null,
          workKey: item.book.bookApiKey.isNotEmpty
              ? item.book.bookApiKey
              : null,
          currentPage: item.currentPage,
        ),
      ),
    );

    if (!mounted) return;
    final afterVer = ref.read(readingDataVersionProvider);
    if (afterVer != beforeVer ||
        (updated != null && updated.userBook?.isFavorite == false)) {
      ref.invalidate(profileOverviewProvider(null));
      _loadFavorites();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final searching = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: _buildHeader(context),
            ),
            Expanded(child: _buildContent(items, searching)),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.profile),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Buku Favorit',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '${_items.length} buku · $_pinnedCount/$_maxPinned pin',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _loadFavorites(),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Cari di favorit...',
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                  _loadFavorites();
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textMuted,
                tooltip: 'Hapus',
              ),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary, 1.5),
      ),
    );
  }

  Widget _buildSortRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Urutkan:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 8),
              _buildSortChip('Terbaru', FavoriteSort.newest),
              const SizedBox(width: 8),
              _buildSortChip('Judul', FavoriteSort.title),
              const SizedBox(width: 8),
              _buildSortChip('Penulis', FavoriteSort.author),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Status:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 8),
              _buildStatusFilterChip('Semua', null),
              const SizedBox(width: 8),
              _buildStatusFilterChip('New', 'NEW'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('Progres', 'READING'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('Selesai', 'COMPLETED'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilterChip(String label, String? statusValue) {
    final selected = _statusFilter == statusValue;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = statusValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSortChip(String label, FavoriteSort value) {
    final selected = _sort == value;
    return GestureDetector(
      onTap: () => setState(() => _sort = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List<UserBookFavoriteItem> items, bool searching) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const hPad = 16.0;
        const gap = 12.0;
        final itemWidth = (constraints.maxWidth - hPad * 2 - gap * 2) / 3;
        final coverHeight = itemWidth / 0.7;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadFavorites,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(hPad, 8, hPad, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSearchField(),
                      const SizedBox(height: 14),
                      _buildSortRow(),
                    ],
                  ),
                ),
              ),
              if (_isLoading)
                const SliverToBoxAdapter(
                  child: BookListSkeleton(
                    itemCount: 4,
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildErrorState(_errorMessage!),
                )
              else if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(searching),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(hPad, 0, hPad, 24),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: 16,
                      mainAxisExtent: coverHeight + 56,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _buildBookItem(items[i]),
                      childCount: items.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookItem(UserBookFavoriteItem item) {
    final book = item.book;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openItemDetail(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 0.7, child: _buildCover(item)),
          const SizedBox(height: 8),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            book.primaryAuthor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCover(UserBookFavoriteItem item) {
    final coverUrl = item.book.resolvedCoverUrl;
    final hasImage = coverUrl != null && coverUrl.isNotEmpty;
    final isBusy = _pinningBookIds.contains(item.book.id);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 6, color: _spine),
                ),
                if (!hasImage)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 0),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        item.book.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontFamily: 'Serif',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (item.book.bookRate != null)
            Positioned(
              left: 10,
              bottom: 8,
              child: _buildRatingChip(item.book.bookRate!),
            ),
          Positioned(
            left: 10,
            top: 8,
            child: BookStatusBadge(status: item.status, compact: true),
          ),
          Positioned(top: 6, right: 6, child: _buildPinButton(item, isBusy)),
          Positioned(
            bottom: 6,
            right: 6,
            child: _buildRemoveFavoriteButton(item),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoveFavoriteButton(UserBookFavoriteItem item) {
    final isRemoving = _removingBookIds.contains(item.book.id);
    final isPinning = _pinningBookIds.contains(item.book.id);

    return Tooltip(
      message: 'Hapus dari favorit',
      child: Material(
        color: Colors.white.withAlpha(235),
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: (isRemoving || isPinning) ? null : () => _removeFavorite(item),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Center(
              child: isRemoving
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFC0392B),
                      ),
                    )
                  : const Icon(
                      Icons.delete_outline_rounded,
                      size: 15,
                      color: Color(0xFFC0392B),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRatingChip(double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: _spine,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 12, color: _star),
          const SizedBox(width: 3),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinButton(UserBookFavoriteItem item, bool isBusy) {
    final pinned = item.isPinned;
    return Material(
      color: pinned
          ? AppColors.primary
          : AppColors.cardBackground.withAlpha(235),
      shape: CircleBorder(
        side: BorderSide(
          color: pinned ? AppColors.cardBackground : AppColors.border,
          width: pinned ? 2 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: isBusy ? null : () => _togglePin(item),
        child: SizedBox(
          width: 28,
          height: 28,
          child: Center(
            child: isBusy
                ? SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: pinned ? Colors.white : AppColors.primary,
                    ),
                  )
                : Icon(
                    pinned ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 14,
                    color: pinned ? Colors.white : AppColors.textSecondary,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _loadFavorites,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool searching) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              searching
                  ? Icons.search_off_rounded
                  : Icons.bookmark_border_rounded,
              size: 44,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              searching ? 'Buku tidak ditemukan' : 'Belum ada buku favorit',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              searching
                  ? 'Coba judul atau penulis lain.'
                  : 'Tandai buku sebagai favorit agar muncul di sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

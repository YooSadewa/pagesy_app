import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';

class FavoriteBook {
  final String id;
  final String title;
  final String author;
  final double? rating;
  final String? coverUrl;
  final bool isPinned;
  final DateTime addedAt;

  const FavoriteBook({
    required this.id,
    required this.title,
    required this.author,
    this.rating,
    this.coverUrl,
    this.isPinned = false,
    required this.addedAt,
  });
}

enum FavoriteSort { newest, title, author }

class FavoriteBooksScreen extends StatefulWidget {
  final List<FavoriteBook>? books;

  final ValueChanged<FavoriteBook>? onBookTap;

  const FavoriteBooksScreen({super.key, this.books, this.onBookTap});

  @override
  State<FavoriteBooksScreen> createState() => _FavoriteBooksScreenState();
}

class _FavoriteBooksScreenState extends State<FavoriteBooksScreen> {
  static const Color _spine = Color(0xFFEFEAE4);
  static const Color _star = Color(0xFFF2A516);

  static final List<FavoriteBook> _sampleBooks = [
    FavoriteBook(
      id: '1',
      title: 'Bumi Manusia',
      author: 'P. A. Toer',
      rating: 4.8,
      isPinned: true,
      addedAt: DateTime(2026, 10, 30),
    ),
    FavoriteBook(
      id: '2',
      title: 'Filosofi Teras',
      author: 'H. Manampiring',
      rating: 4.8,
      isPinned: true,
      addedAt: DateTime(2026, 10, 29),
    ),
    FavoriteBook(
      id: '3',
      title: 'Laut Bercerita',
      author: 'Leila S. Chudori',
      rating: 4.8,
      isPinned: true,
      addedAt: DateTime(2026, 10, 28),
    ),
    FavoriteBook(
      id: '4',
      title: 'Negeri 5 Menara',
      author: 'A. Fuadi',
      rating: 4.8,
      addedAt: DateTime(2026, 10, 20),
    ),
    FavoriteBook(
      id: '5',
      title: 'Laskar Pelangi',
      author: 'Andrea Hirata',
      rating: 4.8,
      addedAt: DateTime(2026, 10, 15),
    ),
    FavoriteBook(
      id: '6',
      title: 'Cantik Itu Luka',
      author: 'Eka Kurniawan',
      rating: 4.8,
      addedAt: DateTime(2026, 10, 10),
    ),
    FavoriteBook(
      id: '7',
      title: 'Pulang',
      author: 'Tere Liye',
      rating: 4.8,
      addedAt: DateTime(2026, 9, 28),
    ),
    FavoriteBook(
      id: '8',
      title: 'Atomic Habits',
      author: 'James Clear',
      rating: 4.8,
      addedAt: DateTime(2026, 9, 20),
    ),
    FavoriteBook(
      id: '9',
      title: 'Sapiens',
      author: 'Yuval Noah Harari',
      rating: 4.8,
      addedAt: DateTime(2026, 9, 5),
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  FavoriteSort _sort = FavoriteSort.newest;

  List<FavoriteBook> get _allBooks => widget.books ?? _sampleBooks;

  List<FavoriteBook> get _visibleBooks {
    final query = _searchController.text.trim().toLowerCase();
    final list = _allBooks.where((b) {
      if (query.isEmpty) return true;
      return b.title.toLowerCase().contains(query) ||
          b.author.toLowerCase().contains(query);
    }).toList();

    switch (_sort) {
      case FavoriteSort.newest:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
        break;
      case FavoriteSort.title:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        break;
      case FavoriteSort.author:
        list.sort(
          (a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()),
        );
        break;
    }
    return list;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final books = _visibleBooks;
    final searching = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: _buildHeader(context),
            ),
            Expanded(child: _buildContent(books, searching)),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.profile),
    );
  }

  // Header polos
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
    return SingleChildScrollView(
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

  // Pencarian, urutan, dan grid
  Widget _buildContent(List<FavoriteBook> books, bool searching) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const hPad = 16.0;
        const gap = 12.0;
        final itemWidth = (constraints.maxWidth - hPad * 2 - gap * 2) / 3;
        final coverHeight = itemWidth / 0.7;

        return CustomScrollView(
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
            if (books.isEmpty)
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
                    // tinggi sampul + ruang untuk judul dan penulis
                    mainAxisExtent: coverHeight + 56,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _buildBookItem(books[i]),
                    childCount: books.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildBookItem(FavoriteBook book) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onBookTap == null ? null : () => widget.onBookTap!(book),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 0.7, child: _buildCover(book)),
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
            book.author,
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

  Widget _buildCover(FavoriteBook book) {
    final hasImage = book.coverUrl != null && book.coverUrl!.isNotEmpty;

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
                    book.coverUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
                        book.title,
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
          if (book.rating != null)
            Positioned(
              left: 10,
              bottom: 8,
              child: _buildRatingChip(book.rating!),
            ),
          if (book.isPinned)
            Positioned(top: 6, right: 6, child: _buildPinBadge()),
        ],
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

  Widget _buildPinBadge() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBackground, width: 2),
      ),
      child: const Icon(Icons.push_pin, size: 13, color: Colors.white),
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
              searching ? Icons.search_off_rounded : Icons.bookmark_border_rounded,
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
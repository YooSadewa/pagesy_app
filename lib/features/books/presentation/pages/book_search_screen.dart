import 'package:flutter/material.dart';

import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:pagesy_frontend/core/navigation/app_navigation.dart';
import 'package:pagesy_frontend/core/widgets/app_bottom_nav_bar.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_manager.dart';
import '../widgets/book_cover_image.dart';
import 'book_detail_screen.dart';

// Model data buku dinamis untuk halaman pencarian
class SearchBookModel {
  final String id;
  final String title;
  final String author;
  final String category; // 'Fiksi', 'Sejarah', 'Filosofi', 'Sains'
  final int totalPage;
  int currentPage;
  String status; // 'READING', 'NEW', 'COMPLETED'
  final String coverUrl;
  final double rating;
  final String reviewCount;
  final String summary;
  final List<String> tags;
  final int publishYear;
  final String publisher;
  bool isFavorite;

  SearchBookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.totalPage,
    this.currentPage = 0,
    required this.status,
    required this.coverUrl,
    required this.rating,
    required this.reviewCount,
    required this.summary,
    required this.tags,
    required this.publishYear,
    required this.publisher,
    this.isFavorite = false,
  });
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  int _selectedCategoryIndex = 0;
  String _selectedSort = 'Relevansi';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = [
    'Semua',
    'Fiksi',
    'Sejarah',
    'Filosofi',
    'Sains',
  ];

  final List<String> _popularKeywords = [
    'Harari',
    'Atomic Habits',
    'Filosofi Teras',
    'Stoikisme',
    'Bumi Manusia',
    'Psikologi',
    'Sains',
  ];

  final List<String> _sortOptions = [
    'Relevansi',
    'Rating Tertinggi',
    'Halaman Terbanyak',
    'Terbaru',
  ];

  // Dataset buku dinamis
  late List<SearchBookModel> _allBooks;

  @override
  void initState() {
    super.initState();
    ReadingSessionManager.instance.addListener(_onSessionStateChanged);
    _initBooksData();
  }

  void _onSessionStateChanged() {
    if (mounted) setState(() {});
  }

  void _initBooksData() {
    _allBooks = [
      SearchBookModel(
        id: '1',
        title: 'Sapiens: Riwayat Singkat Umat Manusia',
        author: 'Yuval Noah Harari',
        category: 'Sejarah',
        totalPage: 512,
        currentPage: 120,
        status: 'READING',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-M.jpg',
        rating: 4.8,
        reviewCount: '14.2k ulasan',
        summary:
            'Menelusuri sejarah evolusi umat manusia dari zaman batu hingga abad modern.',
        tags: ['Sejarah', 'Antropologi', 'Sains'],
        publishYear: 2014,
        publisher: 'Kepustakaan Populer Gramedia',
        isFavorite: true,
      ),
      SearchBookModel(
        id: '2',
        title: 'Homo Deus: Masa Depan Umat Manusia',
        author: 'Yuval Noah Harari',
        category: 'Sejarah',
        totalPage: 448,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062464316-M.jpg',
        rating: 4.6,
        reviewCount: '9.8k ulasan',
        summary:
            'Melihat masa depan peradaban manusia yang bergerak menuju keabadian dan kecerdasan buatan.',
        tags: ['Filsafat Masa Depan', 'Teknologi'],
        publishYear: 2016,
        publisher: 'Pustaka Alvabet',
        isFavorite: false,
      ),
      SearchBookModel(
        id: '3',
        title: '21 Lessons for the 21st Century',
        author: 'Yuval Noah Harari',
        category: 'Sains',
        totalPage: 372,
        currentPage: 372,
        status: 'COMPLETED',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780525512172-M.jpg',
        rating: 4.7,
        reviewCount: '8.1k ulasan',
        summary:
            'Pelajaran berharga mengenai disrupsi teknologi, kebenaran informasi, dan ketahanan mental masa kini.',
        tags: ['Sains Sosial', 'Teknologi'],
        publishYear: 2018,
        publisher: 'Gramedia Pustaka Utama',
        isFavorite: false,
      ),
      SearchBookModel(
        id: '4',
        title: 'Atomic Habits',
        author: 'James Clear',
        category: 'Filosofi',
        totalPage: 320,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-M.jpg',
        rating: 4.9,
        reviewCount: '32.5k ulasan',
        summary:
            'Perubahan kecil yang memberikan hasil luar biasa dalam membangun kebiasaan baik dan menghentikan kebiasaan buruk.',
        tags: ['Pengembangan Diri', 'Psikologi'],
        publishYear: 2018,
        publisher: 'Gramedia Pustaka Utama',
        isFavorite: true,
      ),
      SearchBookModel(
        id: '5',
        title: 'Filosofi Teras',
        author: 'Henry Manampiring',
        category: 'Filosofi',
        totalPage: 346,
        currentPage: 142,
        status: 'READING',
        coverUrl:
            'https://images-na.ssl-images-amazon.com/images/S/compressed.photo.goodreads.com/books/1544837517i/43234971.jpg',
        rating: 4.8,
        reviewCount: '12.1k ulasan',
        summary:
            'Filsafat Yunani-Romawi Kuno Stoikisme untuk mental tangguh menghadapi naik turun kehidupan modern.',
        tags: ['Stoisisme', 'Filsafat Praktis'],
        publishYear: 2019,
        publisher: 'Penerbit Buku Kompas',
        isFavorite: true,
      ),
      SearchBookModel(
        id: '6',
        title: 'The Psychology of Money',
        author: 'Morgan Housel',
        category: 'Sains',
        totalPage: 250,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780857197689-M.jpg',
        rating: 4.8,
        reviewCount: '19.4k ulasan',
        summary:
            'Pelajaran abadi mengenai kekayaan, keserakahan, dan kebahagiaan dari sudut pandang perilaku psikologis manusia.',
        tags: ['Psikologi Finansial', 'Investasi'],
        publishYear: 2020,
        publisher: 'Penerbit Baca',
        isFavorite: false,
      ),
      SearchBookModel(
        id: '7',
        title: 'Bumi Manusia',
        author: 'Pramoedya Ananta Toer',
        category: 'Fiksi',
        totalPage: 535,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9789799731234-M.jpg',
        rating: 4.9,
        reviewCount: '25.3k ulasan',
        summary:
            'Kisah Minke di masa kolonial Hindia Belanda yang memperjuangkan martabat bangsa dan cintanya pada Annelies.',
        tags: ['Sastra Klasik', 'Sejarah'],
        publishYear: 1980,
        publisher: 'Lentera Dipantara',
        isFavorite: false,
      ),
      SearchBookModel(
        id: '8',
        title: 'Laut Bercerita',
        author: 'Leila S. Chudori',
        category: 'Fiksi',
        totalPage: 379,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9786024246945-M.jpg',
        rating: 4.8,
        reviewCount: '18.7k ulasan',
        summary:
            'Kisah tentang kehilangan, aktivis mahasiswa yang dihilangkan secara paksa, dan keluarga yang terus menanti kepastian.',
        tags: ['Fiksi Sejarah', 'Drama'],
        publishYear: 2017,
        publisher: 'Kepustakaan Populer Gramedia',
        isFavorite: true,
      ),
      SearchBookModel(
        id: '9',
        title: 'Cosmos',
        author: 'Carl Sagan',
        category: 'Sains',
        totalPage: 365,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9780345331359-M.jpg',
        rating: 4.9,
        reviewCount: '15.6k ulasan',
        summary:
            'Eksplorasi memukau tentang alam semesta, sains, dan tempat umat manusia di tengah luasnya kosmos.',
        tags: ['Astronomi', 'Sains Populer'],
        publishYear: 1980,
        publisher: 'Kepustakaan Populer Gramedia',
        isFavorite: false,
      ),
      SearchBookModel(
        id: '10',
        title: 'Dunia Sophie',
        author: 'Jostein Gaarder',
        category: 'Filosofi',
        totalPage: 798,
        currentPage: 0,
        status: 'NEW',
        coverUrl: 'https://covers.openlibrary.org/b/isbn/9789794335444-M.jpg',
        rating: 4.7,
        reviewCount: '21.0k ulasan',
        summary:
            'Sebuah novel tentang sejarah filsafat yang dibungkus dalam petualangan misterius seorang gadis bernama Sophie.',
        tags: ['Filsafat', 'Misteri'],
        publishYear: 1991,
        publisher: 'Mizan',
        isFavorite: false,
      ),
    ];
  }

  // Filter dan sorting buku dinamis
  List<SearchBookModel> get _filteredBooks {
    final query = _searchController.text.trim().toLowerCase();
    final selectedCategory = _categories[_selectedCategoryIndex];

    var list = _allBooks.where((book) {
      final matchesQuery = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.tags.any((tag) => tag.toLowerCase().contains(query));

      final matchesCategory =
          selectedCategory == 'Semua' || book.category == selectedCategory;

      return matchesQuery && matchesCategory;
    }).toList();

    if (_selectedSort == 'Rating Tertinggi') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (_selectedSort == 'Halaman Terbanyak') {
      list.sort((a, b) => b.totalPage.compareTo(a.totalPage));
    } else if (_selectedSort == 'Terbaru') {
      list.sort((a, b) => b.publishYear.compareTo(a.publishYear));
    }

    return list;
  }

  @override
  void dispose() {
    ReadingSessionManager.instance.removeListener(_onSessionStateChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasSearchQuery = _searchController.text.trim().isNotEmpty;
    final isCategoryFiltered = _selectedCategoryIndex != 0;
    final books = _filteredBooks;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Top Bar
              _buildHeader(),
              const SizedBox(height: 16),

              // 2. Search Bar & Filter Button
              _buildSearchBar(),
              const SizedBox(height: 14),

              // 3. Category Horizontal Chips
              _buildCategoryChips(),
              const SizedBox(height: 16),

              // 4. Kondisi ketika pengguna BELUM mencari kata kunci & BELUM filter kategori
              if (!hasSearchQuery && !isCategoryFiltered) ...[
                // Pencarian Populer
                _buildPopularSearchesSection(),
                const SizedBox(height: 20),

                // Jelajahi Kategori Cepat
                _buildBrowseCategoriesGrid(),
                const SizedBox(height: 20),

                // Header Rekomendasi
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
                      '${_allBooks.length} Buku Tersedia',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ] else ...[
                // Info Hasil Pencarian / Kategori & Sort Dropdown
                _buildResultHeader(books.length),
                const SizedBox(height: 14),
              ],

              // 5. Daftar Buku Hasil Pencarian / Rekomendasi
              if (books.isEmpty)
                _buildEmptyState()
              else
                ...books.map((book) => Padding(
                      padding: const EdgeInsets.only(bottom: 14.0),
                      child: _buildBookCard(book),
                    )),

              const SizedBox(height: 20),
            ],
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
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFEAD8CD),
          child: const Text(
            'B',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Pagesy',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Halo, Bima',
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
                    onChanged: (val) {
                      setState(() {});
                    },
                    decoration: const InputDecoration(
                      hintText: 'Cari judul, penulis, topik...',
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
                      _searchController.clear();
                      setState(() {});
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

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final isSelected = _selectedCategoryIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategoryIndex = index;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                _categories[index],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --- SEKSI DISCOVERY KETIKA BELUM ADA PENCARIAN ---

  Widget _buildPopularSearchesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.trending_up_rounded, color: AppColors.primary, size: 16),
            SizedBox(width: 6),
            Text(
              'Pencarian Populer',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _popularKeywords.map((keyword) {
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                _searchController.text = keyword;
                setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      keyword,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBrowseCategoriesGrid() {
    final categoriesData = [
      {
        'title': 'Sejarah',
        'subtitle': 'Peradaban & Evolusi',
        'icon': Icons.history_edu_rounded,
        'index': 2,
        'color': const Color(0xFFC06B4E),
        'bg': const Color(0xFFF9ECE6),
      },
      {
        'title': 'Filosofi',
        'subtitle': 'Stoikisme & Mindset',
        'icon': Icons.psychology_rounded,
        'index': 3,
        'color': const Color(0xFF4A7C59),
        'bg': const Color(0xFFE8F2EC),
      },
      {
        'title': 'Fiksi',
        'subtitle': 'Sastra & Cerita Populer',
        'icon': Icons.auto_stories_rounded,
        'index': 1,
        'color': const Color(0xFF536B9B),
        'bg': const Color(0xFFEBF0FA),
      },
      {
        'title': 'Sains',
        'subtitle': 'Kosmos & Finansial',
        'icon': Icons.biotech_rounded,
        'index': 4,
        'color': const Color(0xFF9B6B4A),
        'bg': const Color(0xFFFAF1E8),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jelajahi Kategori',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildCategoryCard(categoriesData[0])),
            const SizedBox(width: 10),
            Expanded(child: _buildCategoryCard(categoriesData[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildCategoryCard(categoriesData[2])),
            const SizedBox(width: 10),
            Expanded(child: _buildCategoryCard(categoriesData[3])),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> item) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() {
          _selectedCategoryIndex = item['index'] as int;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: item['bg'] as Color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: (item['color'] as Color).withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: (item['color'] as Color).withOpacity(0.15),
                ),
              ),
              child: Icon(
                item['icon'] as IconData,
                color: item['color'] as Color,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    item['subtitle'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- RESULT HEADER & SORT ---

  Widget _buildResultHeader(int totalCount) {
    final query = _searchController.text.trim();
    final category = _categories[_selectedCategoryIndex];

    String resultText = 'Menampilkan $totalCount buku';
    if (query.isNotEmpty) {
      resultText = 'Hasil "$query" ($totalCount)';
    } else if (category != 'Semua') {
      resultText = 'Kategori "$category" ($totalCount)';
    }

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
                  'Urutkan: $_selectedSort',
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
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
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
                ..._sortOptions.map((option) {
                  final isSelected = _selectedSort == option;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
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

  // --- EMPTY STATE ---

  Widget _buildEmptyState() {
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
            'Tidak ada buku yang cocok dengan "${_searchController.text}". '
            'Coba periksa ejaan atau ubah pilihan kategori.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _selectedCategoryIndex = 0;
              });
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Reset Pencarian'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- CARD BUKU DINAMIS ---

  Widget _buildBookCard(SearchBookModel book) {
    final isReading = book.status == 'READING';
    final isCompleted = book.status == 'COMPLETED';

    final double progress = book.totalPage > 0
        ? (book.currentPage / book.totalPage).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (progress * 100).toInt();

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookDetailScreen(
              title: book.title,
              author: book.author,
              totalPage: book.totalPage,
              currentPage: book.currentPage,
              publisher: book.publisher,
              firstPublishYear: book.publishYear,
              tags: book.tags,
              rating: book.rating,
              ratingCount: book.reviewCount,
              description: book.summary,
              coverUrl: book.coverUrl,
            ),
          ),
        );
      },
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
                // Cover Buku
                BookCoverImage(
                  imageUrl: book.coverUrl,
                  width: 75,
                  height: 110,
                  borderRadius: BorderRadius.circular(8),
                  fallbackTitle: book.title,
                ),
                const SizedBox(width: 12),
                // Informasi Buku
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Status Badge
                          _buildStatusBadge(book),
                          // Tombol Favorit Interaktif
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                book.isFavorite = !book.isFavorite;
                              });
                            },
                            child: Icon(
                              book.isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: book.isFavorite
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
                        book.author,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      // Rating & Ulasan
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            book.rating.toString(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            ' · ${book.reviewCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      // Progress Bar untuk buku yang sedang dibaca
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
                              '${book.currentPage}/${book.totalPage} hal',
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
            // Tombol Aksi Bawah Card
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.category_outlined,
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      book.category,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• ${book.totalPage} Hal',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                _buildActionButton(book),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(SearchBookModel book) {
    if (book.status == 'READING') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.streakGreenBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Sedang Dibaca (hal ${book.currentPage}/${book.totalPage})',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AppColors.streakGreen,
          ),
        ),
      );
    } else if (book.status == 'COMPLETED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF1FA),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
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

  Widget _buildActionButton(SearchBookModel book) {
    if (book.status == 'READING') {
      return ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BookDetailScreen(
                title: book.title,
                author: book.author,
                totalPage: book.totalPage,
                currentPage: book.currentPage,
                publisher: book.publisher,
                firstPublishYear: book.publishYear,
                tags: book.tags,
                rating: book.rating,
                ratingCount: book.reviewCount,
                description: book.summary,
                coverUrl: book.coverUrl,
              ),
            ),
          );
        },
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } else if (book.status == 'COMPLETED') {
      return ElevatedButton.icon(
        onPressed: () {
          setState(() {
            book.currentPage = 0;
            book.status = 'READING';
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } else {
      return ElevatedButton.icon(
        onPressed: () {
          setState(() {
            book.currentPage = 1;
            book.status = 'READING';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Buku "${book.title}" ditambahkan ke Sedang Dibaca!'),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }
}

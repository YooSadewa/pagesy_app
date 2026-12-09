import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pagesy_frontend/core/constants/app_colors.dart';

import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../auth/data/auth_service.dart' show ApiException;
import '../../books/data/book_model.dart';
import '../../books/data/book_repository.dart';
import '../../books/presentation/pages/book_detail_screen.dart';
import '../../books/presentation/pages/recommendation_books_screen.dart';
import '../../reading_session/data/reading_session_manager.dart';
import '../../reading_session/presentation/reading_session_screen.dart';
import '../data/home_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final Map<int, bool> _bookmarkedOverrides = <int, bool>{};
  final Set<int> _togglingBookmarkIds = <int>{};

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeDataProvider);

    return homeAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is ApiException
                      ? error.message
                      : 'Terjadi kesalahan. Coba lagi.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.invalidate(homeDataProvider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (data) => _buildHomeFromData(context, data),
    );
  }

  Widget _buildHomeFromData(BuildContext context, Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>;
    final streak = data['streak'] as Map<String, dynamic>?;
    final readingBooks = data['readingBooks'] as List? ?? [];
    final genreBooks = data['genreRecommendations'] as List? ?? [];
    final trendBooks = data['trendRecommendations'] as List? ?? [];

    final String username = user['username'] ?? '';
    final String? avatarPath = user['avatarPath'] as String?;
    final int currentStreak = streak?['currentStreak'] ?? 0;
    final int revivalQuota = streak?['revivalQuotaRemaining'] ?? 0;

    final activeReadingBook = readingBooks.isNotEmpty ? readingBooks[0] : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header
              AppHeader(
                username: username,
                streakCount: currentStreak,
                avatarPath: avatarPath,
              ),
              const SizedBox(height: 16),

              // 2. Reading Streak Card
              _buildStreakCard(currentStreak, revivalQuota),
              const SizedBox(height: 20),

              // 3. Currently Reading Section
              _buildCurrentlyReadingCard(context, activeReadingBook),
              const SizedBox(height: 24),

              // 4. Recommendation by Genre
              _buildBookSectionFromApi(
                context,
                title: RecommendationType.genre.title,
                subtitle: RecommendationType.genre.subtitle,
                rawBooks: genreBooks,
                onSeeAll: () =>
                    _openRecommendations(context, RecommendationType.genre),
              ),
              if (genreBooks.isNotEmpty) const SizedBox(height: 24),

              // 5. Recommendation by Trend
              _buildBookSectionFromApi(
                context,
                title: RecommendationType.trend.title,
                subtitle: RecommendationType.trend.subtitle,
                rawBooks: trendBooks,
                onSeeAll: () =>
                    _openRecommendations(context, RecommendationType.trend),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      // 6. Bottom Navigation Bar
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.home),
    );
  }

  // --- NAVIGATION ---

  void _openRecommendations(BuildContext context, RecommendationType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RecommendationBooksScreen(type: type),
      ),
    );
  }

  // Sama persis dengan SearchScreen._openBookDetail
  void _openBookDetail(
    BuildContext context,
    BookModel book, {
    int? currentPage,
  }) {
    Navigator.push<BookModel>(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(
          book: book,
          bookId: book.id > 0 ? book.id : null,
          workKey: book.bookApiKey.isNotEmpty ? book.bookApiKey : null,
          currentPage: currentPage ?? book.userBook?.currentPage,
          onBookUpdated: (updatedBook) {
            if (!mounted || updatedBook.id <= 0 || updatedBook.userBook == null) {
              return;
            }
            setState(() {
              _bookmarkedOverrides[updatedBook.id] =
                  updatedBook.userBook!.isFavorite;
            });
          },
        ),
      ),
    );
  }

  Future<void> _toggleBookmark(int bookId, bool baseFavorite) async {
    if (bookId <= 0 || _togglingBookmarkIds.contains(bookId)) {
      return;
    }

    final currentSaved = _bookmarkedOverrides[bookId] ?? baseFavorite;
    final nextSaved = !currentSaved;

    setState(() {
      _togglingBookmarkIds.add(bookId);
      _bookmarkedOverrides[bookId] = nextSaved;
    });

    try {
      final savedFavorite = await ref
          .read(bookRepositoryProvider)
          .setBookFavorite(bookId: bookId, isFavorite: nextSaved);

      if (!mounted) return;

      setState(() {
        _togglingBookmarkIds.remove(bookId);
        _bookmarkedOverrides[bookId] = savedFavorite;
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
        _togglingBookmarkIds.remove(bookId);
        _bookmarkedOverrides[bookId] = currentSaved;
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
        _togglingBookmarkIds.remove(bookId);
        _bookmarkedOverrides[bookId] = currentSaved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui favorit. Coba lagi.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openBookDetailFromMap(
    BuildContext context,
    Map<String, dynamic> rawBook, {
    Map<String, dynamic>? rawUserBook,
  }) {
    final normalizedBook = Map<String, dynamic>.from(rawBook);
    if (normalizedBook['page_count'] == null &&
        normalizedBook['pageCount'] != null) {
      normalizedBook['page_count'] = normalizedBook['pageCount'];
    }
    if (rawUserBook != null) {
      normalizedBook['user_book'] = Map<String, dynamic>.from(rawUserBook);
    }

    final book = BookModel.fromJson(normalizedBook);
    _openBookDetail(context, book);
  }

  // --- WIDGET BUILDERS ---

  Widget _buildStreakCard(int currentStreak, int revivalQuota) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3EC), Color(0xFFFFF9F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3E3D8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xFFEED5C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_fire_department,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$currentStreak Hari Beruntun',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentStreak > 0
                          ? 'Tetap jaga konsistensi membaca harianmu'
                          : 'Baca hari ini untuk memulai streak barumu',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStreakBadge(currentStreak),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEED5C7)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.refresh, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              const Text(
                'Jatah Revival Bulanan:',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.tagOrangeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Sisa ${revivalQuota}x Revival Bulan Ini',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakBadge(int currentStreak) {
    final bool isAlive = currentStreak > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAlive ? AppColors.streakGreenBg : AppColors.tagOrangeBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAlive ? Icons.check_circle : Icons.play_circle_outline,
            size: 12,
            color: isAlive ? AppColors.streakGreen : AppColors.primary,
          ),
          const SizedBox(width: 4),
          Text(
            isAlive ? 'Streak Hidup' : 'Mulai Streak',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isAlive ? AppColors.streakGreen : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  /// Buka layar sesi membaca untuk buku yang sedang dibaca.
  void _startReading(
    BuildContext context,
    Map<String, dynamic> bookJson,
    int currentPage,
  ) {
    final book = BookModel.fromJson(bookJson);

    ReadingSessionManager.instance.startSession(
      title: book.title,
      author: book.primaryAuthor,
      coverUrl: book.resolvedCoverUrl ?? '',
      startPage: currentPage,
      totalPage: book.pageCount,
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SessionScreen()),
    );
  }

  String _formatLastSession(String? raw) {
    if (raw == null || raw.isEmpty) return 'Belum ada sesi membaca';

    final iso = raw.replaceFirst(' ', 'T');
    final hasZone =
        iso.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(iso);
    final parsed = DateTime.tryParse(hasZone ? iso : '${iso}Z');
    if (parsed == null) return 'Belum ada sesi membaca';

    final diff = DateTime.now().toUtc().difference(parsed.toUtc());

    String ago;
    if (diff.inMinutes < 1) {
      ago = 'baru saja';
    } else if (diff.inMinutes < 60) {
      ago = '${diff.inMinutes} menit yang lalu';
    } else if (diff.inHours < 24) {
      ago = '${diff.inHours} jam yang lalu';
    } else if (diff.inDays < 30) {
      ago = '${diff.inDays} hari yang lalu';
    } else {
      ago = '${diff.inDays ~/ 30} bulan yang lalu';
    }
    return 'Sesi terakhir $ago';
  }

  Widget _buildCurrentlyReadingCard(
    BuildContext context,
    Map<String, dynamic>? activeBook,
  ) {
    if (activeBook == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'Belum ada buku yang sedang dibaca. Cari buku yuk!',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final Map bookInfo = (activeBook['book'] as Map?) ?? const {};
    final String title = bookInfo['title'] ?? '-';
    final int? pageCount = bookInfo['page_count'];
    final int currentPage = activeBook['currentPage'] ?? 0;
    final String? coverUrl = bookInfo['cover_url'];

    final authors = bookInfo['authors'] as List?;
    final String authorName = authors?.isNotEmpty == true
        ? authors![0]['author_name']
        : '-';

    final subjects = bookInfo['subjects'] as List?;
    final String? category = subjects?.isNotEmpty == true
        ? subjects![0]['name']?.toString()
        : null;

    final String lastSessionText = _formatLastSession(
      activeBook['lastSessionAt']?.toString(),
    );

    final double progress = (pageCount != null && pageCount > 0)
        ? (currentPage / pageCount).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (progress * 100).toInt();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.menu_book, color: AppColors.primary, size: 18),
                SizedBox(width: 8),
                Text(
                  'Sedang Dibaca',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.streakGreenBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Status: Progress',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.streakGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: bookInfo.isNotEmpty
              ? () => _openBookDetailFromMap(
                  context,
                  Map<String, dynamic>.from(bookInfo),
                  rawUserBook: activeBook,
                )
              : null,
          child: Container(
            padding: const EdgeInsets.all(16),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 90,
                        height: 125,
                        child: coverUrl == null
                            ? Container(color: const Color(0xFFE5E0DA))
                            : Image.network(
                                coverUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    Container(color: const Color(0xFFE5E0DA)),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (category != null) ...[
                            Text(
                              category.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                              fontFamily: 'Serif',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            authorName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Halaman $currentPage dari ${pageCount ?? '-'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '$percent%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFE8E2DC),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  lastSessionText,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _startReading(
                      context,
                      Map<String, dynamic>.from(bookInfo),
                      currentPage,
                    ),
                    icon: const Icon(Icons.timer, size: 20),
                    label: const Text(
                      'Mulai Baca',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookSectionFromApi(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<dynamic> rawBooks,
    VoidCallback? onSeeAll,
  }) {
    if (rawBooks.isEmpty) return const SizedBox.shrink();

    final displayBooks = rawBooks.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Tombol menuju halaman rekomendasi
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Semua',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (int i = 0; i < displayBooks.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: _buildRecommendationItem(context, displayBooks[i]),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRecommendationItem(BuildContext context, dynamic bookData) {
    final bookMap = Map<String, dynamic>.from(bookData as Map);
    final rawId = bookMap['id'];
    final int bookId = rawId is num
        ? rawId.toInt()
        : (int.tryParse(rawId?.toString() ?? '') ?? 0);
    final userBook = bookMap['user_book'] as Map?;
    final bool baseFavorite = userBook?['isFavorite'] == true;
    final bool isBookmarked =
        _bookmarkedOverrides[bookId] ?? baseFavorite;
    final bool isToggling = _togglingBookmarkIds.contains(bookId);

    final authors = bookMap['authors'] as List?;
    final String authorName = authors?.isNotEmpty == true
        ? authors![0]['author_name']
        : '-';
    final pageCount = bookMap['page_count'];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openBookDetailFromMap(context, bookMap),
      child: _buildBookCardItem(
        title: bookMap['title'] ?? '-',
        author: authorName,
        pages: pageCount != null ? '$pageCount Hal' : '-',
        coverUrl: bookMap['cover_url'],
        rating: (bookMap['book_rate'] as num?)?.toDouble(),
        isBookmarked: isBookmarked,
        isTogglingBookmark: isToggling,
        onToggleBookmark: bookId > 0
            ? () => _toggleBookmark(bookId, baseFavorite)
            : null,
      ),
    );
  }

  Widget _buildBookCardItem({
    required String title,
    required String author,
    required String pages,
    String? coverUrl,
    double? rating,
    bool isBookmarked = false,
    bool isTogglingBookmark = false,
    VoidCallback? onToggleBookmark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 140,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  coverUrl == null
                      ? Container(color: const Color(0xFFE8E3DD))
                      : Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: const Color(0xFFE8E3DD)),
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
                        onTap: isTogglingBookmark ? null : onToggleBookmark,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            isBookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            size: 16,
                            color: AppColors.primary,
                          ),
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
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            author,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (rating != null) ...[
                const Icon(Icons.star, color: Colors.amber, size: 14),
                const SizedBox(width: 4),
                Text(
                  rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                pages,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

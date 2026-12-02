import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:pagesy_frontend/core/constants/api_constants.dart';

import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../books/data/book_model.dart';
import '../../books/presentation/pages/book_detail_screen.dart';

// 1. Query GraphQL dengan Parameter Variabel userId
const String getHomeDataQuery = r"""
  query GetHomeData($userId: ID!) {
    homeData(user_id: $userId) {
      user {
        name
        username
      }
      streak {
        currentStreak
        longestStreak
        revivalQuotaRemaining
      }
      readingBooks {
        id
        currentPage
        status
        isFavorite
        isPinned
        estimatedDate
        book {
          id
          book_api_key
          title
          cover_id
          cover_url
          page_count
          publisher
          first_publish_year
          book_rate
          description
          language
          isbn_10
          isbn_13
          authors {
            author_name
          }
          subjects {
            id
            name
          }
        }
      }
      recommendations {
        id
        book_api_key
        title
        cover_id
        cover_url
        page_count
        publisher
        first_publish_year
        book_rate
        description
        language
        isbn_10
        isbn_13
        authors {
          author_name
        }
        subjects {
          id
          name
        }
      }
    }
  }
""";

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Data dummy/mock untuk mode offline / tanpa API backend
  static final Map<String, dynamic> _mockHomeData = {
    'user': {
      'name': 'Bima Satria',
      'username': 'bimasatria',
    },
    'streak': {
      'currentStreak': 7,
      'longestStreak': 14,
      'revivalQuotaRemaining': 2,
    },
    'readingBooks': [
      {
        'id': '1',
        'currentPage': 142,
        'status': 'READING',
        'book': {
          'title': 'Sapiens: Riwayat Singkat Umat Manusia',
          'page_count': 512,
          'pageCount': 512,
          'publisher': 'Kepustakaan Populer Gramedia',
          'authors': [
            {'author_name': 'Yuval Noah Harari'}
          ],
        },
      },
    ],
    'recommendations': [
      {
        'id': '2',
        'title': 'Atomic Habits',
        'page_count': 356,
        'pageCount': 356,
        'first_publish_year': 2018,
        'authors': [
          {'author_name': 'James Clear'}
        ],
      },
      {
        'id': '3',
        'title': 'Filosofi Teras',
        'page_count': 346,
        'pageCount': 346,
        'first_publish_year': 2019,
        'authors': [
          {'author_name': 'Henry Manampiring'}
        ],
      },
      {
        'id': '4',
        'title': 'Bumi Manusia',
        'page_count': 535,
        'pageCount': 535,
        'first_publish_year': 1980,
        'authors': [
          {'author_name': 'Pramoedya Ananta Toer'}
        ],
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    // Jika useMockApi aktif, tampilkan langsung tanpa memanggil API / server
    if (ApiConstants.useMockApi) {
      return _buildHomeFromData(_mockHomeData);
    }

    return Query(
      options: QueryOptions(
        document: gql(getHomeDataQuery),
        variables: const {
          'userId':
              '1', // Mengirim argumen user_id yang wajib di backend Laravel
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
      builder: (QueryResult result, {VoidCallback? refetch, FetchMore? fetchMore}) {
        // Handle Error State: fallback ke mock data jika koneksi API backend bermasalah
        if (result.hasException) {
          return _buildHomeFromData(_mockHomeData);
        }

        // Handle Loading State
        if (result.isLoading) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        // Ambil data hasil query GraphQL Laravel
        final data = result.data?['homeData'] ?? _mockHomeData;
        return _buildHomeFromData(data);
      },
    );
  }

  Widget _buildHomeFromData(Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>?;
    final streak = data['streak'] as Map<String, dynamic>?;
    final readingBooks = data['readingBooks'] as List? ?? [];
    final recommendations = data['recommendations'] as List? ?? [];

    final userName = user?['name'] ?? 'Bima';
    final currentStreak = streak?['currentStreak'] ?? 0;
    final revivalQuota = streak?['revivalQuotaRemaining'] ?? 3;

    // Ambil buku yang sedang dibaca pertama (jika ada)
    final activeReadingBook = readingBooks.isNotEmpty
        ? readingBooks[0]
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 16.0,
            vertical: 12.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Section (Dinamis dengan Data User & Streak)
              _buildHeader(userName, currentStreak),
              const SizedBox(height: 16),

              // 2. Reading Streak Card (Dinamis)
              _buildStreakCard(currentStreak, revivalQuota),
              const SizedBox(height: 20),

              // 3. Currently Reading Section (Dinamis dari Tabel user_books)
              _buildCurrentlyReadingCard(activeReadingBook),
              const SizedBox(height: 24),

              // 4. Recommendation by Genre (Dari Database)
              _buildBookSectionFromApi(
                title: 'Rekomendasi Berdasarkan Genre',
                subtitle: 'Buku yang Mungkin Cocok Untuk Kamu',
                rawBooks: recommendations,
              ),
              const SizedBox(height: 24),

              // 5. Recommendation by Trend (Dari Database)
              _buildBookSectionFromApi(
                title: 'Rekomendasi Berdasarkan Trend',
                subtitle: 'Koleksi Buku Favorit Pengguna Lainnya',
                rawBooks: recommendations,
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

  // --- WIDGET BUILDERS ---

  Widget _buildHeader(String userName, int streakCount) {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFEAD8CD),
          child: Text(
            userName.isNotEmpty ? userName[0].toUpperCase() : 'B',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pagesy',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Halo, $userName',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const Spacer(),
        // Streak Chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.local_fire_department,
                color: AppColors.primary,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                '$streakCount',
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '$currentStreak Hari Beruntun',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.streakGreenBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: const [
                            Icon(
                              Icons.check_circle,
                              size: 12,
                              color: AppColors.streakGreen,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Streak Hidup',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.streakGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tetap jaga konsistensi membaca harianmu',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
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

  void _openBookDetailFromMap(
    Map<String, dynamic> rawBook, {
    Map<String, dynamic>? rawUserBook,
  }) {
    final normalizedBook = Map<String, dynamic>.from(rawBook);
    if (normalizedBook['page_count'] == null && normalizedBook['pageCount'] != null) {
      normalizedBook['page_count'] = normalizedBook['pageCount'];
    }
    if (rawUserBook != null) {
      normalizedBook['user_book'] = Map<String, dynamic>.from(rawUserBook);
    }

    final book = BookModel.fromJson(normalizedBook);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(
          book: book,
          bookId: book.id > 0 ? book.id : null,
          workKey: book.bookApiKey.isNotEmpty ? book.bookApiKey : null,
        ),
      ),
    );
  }

  Widget _buildCurrentlyReadingCard(Map<String, dynamic>? activeBook) {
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

    final bookInfo = activeBook['book'];
    final title = bookInfo?['title'] ?? 'Tanpa Judul';
    final pageCount = bookInfo?['pageCount'] ?? bookInfo?['page_count'] ?? 100;
    final currentPage = activeBook['currentPage'] ?? 0;
    final authorName = (bookInfo?['authors'] as List?)?.isNotEmpty == true
        ? bookInfo['authors'][0]['author_name']
        : 'Penulis Tidak Diketahui';

    final double progress = pageCount > 0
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
          onTap: bookInfo is Map
              ? () => _openBookDetailFromMap(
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
                  Container(
                    width: 90,
                    height: 125,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E0DA),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BUKU AKTIF',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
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
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Halaman $currentPage dari $pageCount',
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
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ],
    );
  }

  Widget _buildBookSectionFromApi({
    required String title,
    required String subtitle,
    required List<dynamic> rawBooks,
  }) {
    if (rawBooks.isEmpty) return const SizedBox.shrink();

    // Ambil max 2 buku untuk ditampilkan di section
    final displayBooks = rawBooks.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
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
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: displayBooks.map((bookData) {
            final bookTitle = bookData['title'] ?? 'Tanpa Judul';
            final authors = bookData['authors'] as List?;
            final authorName = authors?.isNotEmpty == true
                ? authors![0]['author_name']
                : 'Penulis';
            final pages =
                '${bookData['pageCount'] ?? bookData['page_count'] ?? 150} Hal';

            final bookRate = (bookData['book_rate'] as num?)?.toDouble();

            return Expanded(
              child: Container(
                margin: EdgeInsets.only(
                  right:
                      displayBooks.indexOf(bookData) == displayBooks.length - 1
                      ? 0
                      : 12,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: bookData is Map
                      ? () => _openBookDetailFromMap(
                            Map<String, dynamic>.from(bookData),
                          )
                      : null,
                  child: _buildBookCardItem(
                    title: bookTitle,
                    author: authorName,
                    pages: pages,
                    ratingText: bookRate != null
                        ? bookRate.toStringAsFixed(1)
                        : '-',
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBookCardItem({
    required String title,
    required String author,
    required String pages,
    String ratingText = '4.8',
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
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: const Color(0xFFE8E3DD),
              borderRadius: BorderRadius.circular(10),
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
              const Icon(Icons.star, color: Colors.amber, size: 14),
              const SizedBox(width: 4),
              Text(
                ratingText,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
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

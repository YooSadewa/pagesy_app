import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../reading_session/data/reading_session_manager.dart';

import 'account_settings_screen.dart';


int _asInt(dynamic v, [int fallback = 0]) =>
    v is num ? v.toInt() : (int.tryParse('$v') ?? fallback);

double _asDouble(dynamic v, [double fallback = 0]) =>
    v is num ? v.toDouble() : (double.tryParse('$v') ?? fallback);

class ProfilePinnedBook {
  final String title;
  final String author;
  final String? coverUrl;
  const ProfilePinnedBook(this.title, this.author, this.coverUrl);

  factory ProfilePinnedBook.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>? ?? {};
    final authors = book['authors'] as List? ?? [];
    return ProfilePinnedBook(
      book['title'] ?? 'Tanpa Judul',
      authors.isNotEmpty ? '${authors[0]['author_name']}' : 'Penulis',
      book['coverUrl'] as String?,
    );
  }
}

class ProfileDayActivity {
  final String day;
  final int minutes;
  const ProfileDayActivity(this.day, this.minutes);

  factory ProfileDayActivity.fromJson(Map<String, dynamic> json) =>
      ProfileDayActivity('${json['day']}', _asInt(json['minutes']));
}

class ProfileMonthTrend {
  final String month;

  final double? hours;

  final int? pages;
  const ProfileMonthTrend(this.month, this.hours, this.pages);

  factory ProfileMonthTrend.fromJson(Map<String, dynamic> json) =>
      ProfileMonthTrend(
        '${json['month']}',
        json['hours'] == null ? null : _asDouble(json['hours']),
        json['pages'] == null ? null : _asInt(json['pages']),
      );
}

class ProfileData {
  final String name;
  final String joinedAt;
  final int currentStreak;
  final int longestStreak;
  final int revivalQuotaRemaining;
  final List<ProfilePinnedBook> pinnedBooks;
  final int dailyTargetMinutes;
  final List<ProfileDayActivity> weeklyActivity;
  final int year;
  final int totalMinutes;
  final int totalPages;
  final double growthPercent;
  final List<ProfileMonthTrend> monthlyTrend;
  final int favoriteCount;
  final String? lastFavoriteTitle;
  final int targetBooks;
  final int finishedBooks;
  final int booksThisMonth;
  final bool onTrack;
  final String estimatedCompletion;

  const ProfileData({
    required this.name,
    required this.joinedAt,
    required this.currentStreak,
    required this.longestStreak,
    required this.revivalQuotaRemaining,
    required this.pinnedBooks,
    required this.dailyTargetMinutes,
    required this.weeklyActivity,
    required this.year,
    required this.totalMinutes,
    required this.totalPages,
    required this.growthPercent,
    required this.monthlyTrend,
    required this.favoriteCount,
    required this.lastFavoriteTitle,
    required this.targetBooks,
    required this.finishedBooks,
    required this.booksThisMonth,
    required this.onTrack,
    required this.estimatedCompletion,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    final streak = json['streak'] as Map<String, dynamic>? ?? {};
    final summary = json['yearSummary'] as Map<String, dynamic>? ?? {};
    final goal = json['yearlyGoal'] as Map<String, dynamic>? ?? {};
    final fav = json['favoriteSummary'] as Map<String, dynamic>? ?? {};

    return ProfileData(
      name: user['name'] ?? 'Pengguna',
      joinedAt: '${user['joinedAt'] ?? ''}',
      currentStreak: _asInt(streak['currentStreak']),
      longestStreak: _asInt(streak['longestStreak']),
      revivalQuotaRemaining: _asInt(streak['revivalQuotaRemaining']),
      pinnedBooks: (json['pinnedBooks'] as List? ?? [])
          .map((e) => ProfilePinnedBook.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyTargetMinutes: _asInt(json['dailyTargetMinutes'], 25),
      weeklyActivity: (json['weeklyActivity'] as List? ?? [])
          .map((e) => ProfileDayActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
      year: _asInt(summary['year'], DateTime.now().year),
      totalMinutes: _asInt(summary['totalMinutes']),
      totalPages: _asInt(summary['totalPages']),
      growthPercent: _asDouble(summary['growthPercent']),
      monthlyTrend: (summary['monthlyTrend'] as List? ?? [])
          .map((e) => ProfileMonthTrend.fromJson(e as Map<String, dynamic>))
          .toList(),
      favoriteCount: _asInt(fav['totalCount']),
      lastFavoriteTitle: fav['lastFavoriteTitle'] as String?,
      targetBooks: _asInt(goal['targetBooks'], 1),
      finishedBooks: _asInt(goal['finishedBooks']),
      booksThisMonth: _asInt(goal['booksThisMonth']),
      onTrack: goal['onTrack'] == true,
      estimatedCompletion: '${goal['estimatedCompletion'] ?? '-'}',
    );
  }

  /// Data contoh sementara (sesuai wireframe), sampai query backend tersedia.
  factory ProfileData.mock() => ProfileData(
        name: 'Bima Sakti',
        joinedAt: '2023-11-05',
        currentStreak: ReadingSessionManager.instance.currentStreak,
        longestStreak: ReadingSessionManager.instance.longestStreak,
        revivalQuotaRemaining: ReadingSessionManager.instance.revivalQuotaRemaining,
        pinnedBooks: const [
          ProfilePinnedBook('Bumi Manusia', 'P. A. Toer', null),
          ProfilePinnedBook('Filosofi Teras', 'H. Manampiring', null),
          ProfilePinnedBook('Laut Bercerita', 'Leila S. Chudori', null),
        ],
        dailyTargetMinutes: ReadingSessionManager.instance.dailyTargetMinutes,
        weeklyActivity: const [
          ProfileDayActivity('Sen', 35),
          ProfileDayActivity('Sel', 50),
          ProfileDayActivity('Rab', 20),
          ProfileDayActivity('Kam', 45),
          ProfileDayActivity('Jum', 60),
          ProfileDayActivity('Sab', 70),
          ProfileDayActivity('Min', 30),
        ],
        year: 2026,
        totalMinutes: 8535 + ReadingSessionManager.instance.todayMinutesRead,
        totalPages: 3420,
        growthPercent: 18,
        monthlyTrend: const [
          ProfileMonthTrend('Jan', 0, 0),
          ProfileMonthTrend('Feb', 14, 340),
          ProfileMonthTrend('Mar', 38, 900),
          ProfileMonthTrend('Apr', 66, 1600),
          ProfileMonthTrend('Mei', 100, 2400),
          ProfileMonthTrend('Jun', 142, 3420),
          ProfileMonthTrend('Jul', null, null),
        ],
        favoriteCount: 24,
        lastFavoriteTitle: 'Bumi Manusia',
        targetBooks: 20,
        finishedBooks: 12,
        booksThisMonth: 2,
        onTrack: true,
        estimatedCompletion: 'Desember 2026',
      );
}

class ProfileScreen extends StatefulWidget {
  /// Dipanggil setelah pengguna mengonfirmasi "Keluar dari Akun".
  /// Isi dengan logout sebenarnya (hapus token Sanctum, reset state, lalu
  /// arahkan ke halaman login) dari luar, supaya halaman ini tetap murni UI.
  final VoidCallback? onLogout;

  /// Dipanggil saat kartu "Semua Favorit" ditekan.
  final VoidCallback? onSeeAllFavorites;

  const ProfileScreen({super.key, this.onLogout, this.onSeeAllFavorites});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _peach = Color(0xFFEED5C7);
  static const Color _peachSoft = Color(0xFFF8E6DC);
  static const Color _track = Color(0xFFE8E2DC);
  static const Color _placeholder = Color(0xFFE8E3DD);

  bool _showDuration = true;
  final ScrollController _booksController = ScrollController();

  @override
  void initState() {
    super.initState();
    ReadingSessionManager.instance.addListener(_onSessionStateChanged);
  }

  void _onSessionStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ReadingSessionManager.instance.removeListener(_onSessionStateChanged);
    _booksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildScaffold(ProfileData.mock());
  }

  Widget _buildScaffold(ProfileData d) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header
              _buildHeader(d.name, d.currentStreak),
              const SizedBox(height: 16),

              // 2. Kartu profil
              _buildProfileCard(d),
              const SizedBox(height: 16),

              // 3. Streak, rekor, revival
              _buildStatsRow(d),
              const SizedBox(height: 16),

              // 4. Buku favorit tersemat
              _buildPinnedBooks(d.pinnedBooks),
              const SizedBox(height: 16),

              // 4b. Semua favorit
              _buildAllFavoritesCard(d),
              const SizedBox(height: 20),

              // 5. Statistik 7 hari
              _buildWeeklyStats(d),
              const SizedBox(height: 20),

              // 6. Tren waktu & halaman
              _buildTrendSection(d),
              const SizedBox(height: 20),

              // 7. Target baca tahunan
              _buildTargetSection(d),
              const SizedBox(height: 20),

              // 8. Keluar dari akun
              _buildLogoutButton(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.profile),
    );
  }

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _formatJoined(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return '${_monthNames[dt.month - 1]} ${dt.year}';
  }

  String _fmtInt(int n) => n.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => '.',
      );

  String _fmtDecimal(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  BoxDecoration _cardDecoration({double radius = 16}) => BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      );

  Widget _buildPill(
    String text, {
    IconData? icon,
    Color? bg,
    Color? fg,
    bool outlined = false,
    double fontSize = 12,
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  }) {
    final color = fg ?? AppColors.textSecondary;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg ?? Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: outlined ? Border.all(color: AppColors.border) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title, {Widget? trailing}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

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
              'Halo, ${userName.split(' ').first}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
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

  Widget _buildProfileCard(ProfileData d) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    d.name.isNotEmpty ? d.name[0].toUpperCase() : 'B',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _peach,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.background, width: 2),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontFamily: 'Serif',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Edit Profil',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AccountSettingScreen(initialName: d.name),
                            ),
                          );
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: _track,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Bergabung sejak ${_formatJoined(d.joinedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(ProfileData d) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildStatCard(
              icon: Icons.local_fire_department,
              iconBg: _peach,
              iconColor: AppColors.primary,
              value: '${d.currentStreak} Hari',
              label: 'Streak Aktif',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              icon: Icons.military_tech_rounded,
              iconBg: AppColors.tagOrangeBg,
              iconColor: AppColors.primary,
              value: '${d.longestStreak} Hari',
              label: 'Rekor Terbaik',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              icon: Icons.healing_rounded,
              iconBg: AppColors.streakGreenBg,
              iconColor: AppColors.streakGreen,
              value: '${d.revivalQuotaRemaining}/3 Kuota',
              label: 'Revival Bulan Ini',
              valueColor: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
    Color valueColor = AppColors.primary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: valueColor,
              fontFamily: 'Serif',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinnedBooks(List<ProfilePinnedBook> books) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.push_pin,
            'Buku Favorit Tersemat (${books.length}/3)',
            trailing: GestureDetector(
              onTap: () {
              },
              child: const Text(
                'Kelola',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (books.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada buku yang disematkan.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 214,
              child: Scrollbar(
                controller: _booksController,
                thumbVisibility: true,
                child: ListView.separated(
                  controller: _booksController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: books.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _buildPinnedBookItem(books[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPinnedBookItem(ProfilePinnedBook book) {
    return SizedBox(
      width: 104,
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 104,
                  height: 140,
                  color: _placeholder,
                  child: book.coverUrl == null
                      ? null
                      : Image.network(
                          book.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                ),
              ),
              const Positioned(
                top: 6,
                right: 6,
                child: Icon(Icons.push_pin, size: 18, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyStats(ProfileData d) {
    final data = d.weeklyActivity;
    final total = data.fold<int>(0, (s, e) => s + e.minutes);
    final avg = data.isEmpty ? 0 : (total / data.length).round();
    final consistent = data.isNotEmpty && data.every((e) => e.minutes > 0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.bar_chart_rounded,
            'Statistik Membaca',
            trailing: _buildPill(
              '7 Hari Terakhir',
              icon: Icons.calendar_today_outlined,
              outlined: true,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.bar_chart_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Aktivitas 7 Hari\nTerakhir',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _buildPill(
                      'Rata-rata $avg mnt/hari',
                      bg: AppColors.streakGreenBg,
                      fg: AppColors.streakGreen,
                      fontSize: 11,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildBarChart(data, d.dailyTargetMinutes),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.schedule,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total minggu ini:',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '${total ~/ 60} Jam ${total % 60} Menit',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (consistent) ...[
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: AppColors.streakGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const SizedBox(
                        width: 70,
                        child: Text(
                          'Konsisten setiap hari',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<ProfileDayActivity> data, int target) {
    if (data.isEmpty) return const SizedBox(height: 60);

    const double maxBar = 110;
    const double labelH = 34;
    final maxVal =
        data.map((e) => e.minutes).fold<int>(1, (a, b) => a > b ? a : b);
    double h(int v) => v / maxVal * maxBar;

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 1,
                child: CustomPaint(painter: _DashedLinePainter()),
              ),
              const SizedBox(width: 6),
              Text(
                'Target $target mnt',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: maxBar + labelH,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: h(target),
                child: CustomPaint(
                  size: const Size(double.infinity, 1),
                  painter: _DashedLinePainter(),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final e in data)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            color: AppColors.surface,
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              '${e.minutes}m',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: e.minutes == maxVal
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: e.minutes == maxVal
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 24,
                            height: h(e.minutes),
                            decoration: BoxDecoration(
                              color: e.minutes < target
                                  ? _peachSoft
                                  : AppColors.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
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
        Container(height: 1, color: AppColors.border),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final e in data)
              Expanded(
                child: Text(
                  e.day,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: e.minutes == maxVal
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: e.minutes == maxVal
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // --- Tren waktu & halaman 

  Widget _buildTrendSection(ProfileData d) {
    final trend = d.monthlyTrend;
    final headline = _showDuration
        ? '${d.totalMinutes ~/ 60} Jam'
        : '${_fmtInt(d.totalPages)} Hal';

    // Nilai grafik 
    final List<double?> values = trend
        .map<double?>((m) => _showDuration ? m.hours : m.pages?.toDouble())
        .toList();

    final monthsCount = trend.isEmpty ? 1 : trend.length;
    final avgHours = d.totalMinutes / 60 / monthsCount;
    final growth = d.growthPercent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.auto_graph_rounded,
            'Tren Waktu & Halaman',
            trailing: _buildPill(
              'Tahun ${d.year}',
              icon: Icons.calendar_month_outlined,
              outlined: true,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AKUMULASI MEMBACA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: 'Serif',
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.streakGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 14,
                            color: AppColors.streakGreen,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${growth >= 0 ? '+' : ''}${growth.round()}% bulan ini',
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.streakGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Toggle selebar kartu, label satu baris
                _buildToggle(),
                const SizedBox(height: 14),
                SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _TrendPainter(
                      values: values,
                      tooltip: headline,
                      lineColor: AppColors.primary,
                      gridColor: AppColors.border,
                      pointFill: AppColors.surface,
                      tooltipBg: _peach,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (var i = 0; i < trend.length; i++)
                      Expanded(
                        child: Text(
                          trend[i].month,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == trend.length - 1
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: i == trend.length - 1
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: _cardDecoration(radius: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Konsistensi luar biasa! Anda telah mendedikasikan '
                          '${d.totalMinutes ~/ 60} jam membaca tahun ini, '
                          'bertumbuh rata-rata ${avgHours.round()} jam tiap '
                          'bulannya.',
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildMiniStat(
                          Icons.schedule,
                          'Total\nWaktu',
                          '${d.totalMinutes ~/ 60}j ${d.totalMinutes % 60}m',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMiniStat(
                          Icons.menu_book_rounded,
                          'Total\nHalaman',
                          '${_fmtInt(d.totalPages)} Hal',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMiniStat(
                          Icons.trending_up_rounded,
                          'Rata-rata\nBulanan',
                          '${_fmtDecimal(avgHours)} Jam/bln',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggle() {
    Widget seg(String text, bool selected, bool value) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showDuration = value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                text,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _track,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          seg('Durasi (Jam)', _showDuration, true),
          seg('Halaman', !_showDuration, false),
        ],
      ),
    );
  }

  /// Kartu mini: ikon di atas, label dua baris yang disengaja (rata tengah),
  /// nilai satu baris (mengecil otomatis bila tidak muat).
  Widget _buildMiniStat(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: _cardDecoration(radius: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 11,
              height: 1.25,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Semua Favorit ---------------------------------------------------------

  Widget _buildAllFavoritesCard(ProfileData d) {
    final subtitle = d.lastFavoriteTitle == null || d.lastFavoriteTitle!.isEmpty
        ? '${d.favoriteCount} buku'
        : '${d.favoriteCount} buku · terakhir: ${d.lastFavoriteTitle}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onSeeAllFavorites,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _buildStackedCovers(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Semua Favorit',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontFamily: 'Serif',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tiga sampul bertumpuk sebagai ikon kartu "Semua Favorit".
  Widget _buildStackedCovers() {
    Widget cover(Color color, double angle, double left, {bool front = false}) {
      return Positioned(
        left: left,
        top: 4,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 34,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.only(bottom: 8),
            child: front
                ? Container(
                    width: 22,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(170),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                : null,
          ),
        ),
      );
    }

    return SizedBox(
      width: 62,
      height: 54,
      child: Stack(
        children: [
          cover(const Color(0xFFE6D8CC), -0.22, 0),
          cover(const Color(0xFFD9DDD2), -0.06, 11),
          cover(const Color(0xFFDCE6EA), 0.10, 22, front: true),
        ],
      ),
    );
  }

  // --- Target baca -------------------------------------------------------------

  Widget _buildTargetSection(ProfileData d) {
    final target = d.targetBooks <= 0 ? 1 : d.targetBooks;
    final progress = (d.finishedBooks / target).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    final remaining = (d.targetBooks - d.finishedBooks).clamp(0, 9999);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.flag_rounded,
            'Target Baca ${d.year}',
            trailing: _buildPill(
              '$percent%',
              bg: AppColors.tagOrangeBg,
              fg: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${d.finishedBooks} dari ${d.targetBooks} Buku Selesai',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: _track,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  d.onTrack
                      ? 'Tepat waktu untuk mencapai target'
                      : 'Perlu mengejar target',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '+${d.booksThisMonth} buku bulan ini',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTargetInfo('Sisa Target', '$remaining Buku Lagi'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTargetInfo(
                  'Prakiraan Capaian',
                  d.estimatedCompletion,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetInfo(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // --- Keluar dari akun ----------------------------------------------------------

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text(
          'Keluar dari Akun',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar dari akun?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Kamu perlu masuk lagi untuk melanjutkan membaca di Pagesy.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Keluar',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // TODO: hubungkan ke logout sebenarnya (hapus token Sanctum, reset state)
      widget.onLogout?.call();
    }
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD8CCC2)
      ..strokeWidth = 1;
    const dash = 4.0, gap = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TrendPainter extends CustomPainter {
  final List<double?> values;
  final String tooltip;
  final Color lineColor;
  final Color gridColor;
  final Color pointFill;
  final Color tooltipBg;

  _TrendPainter({
    required this.values,
    required this.tooltip,
    required this.lineColor,
    required this.gridColor,
    required this.pointFill,
    required this.tooltipBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final slots = values.length;
    final dx = size.width / slots;
    const topPad = 40.0; // ruang untuk tooltip
    const bottomPad = 10.0;
    final usableH = size.height - topPad - bottomPad;

    final nonNull = values.whereType<double>().toList();
    if (nonNull.isEmpty) return;
    final maxV = nonNull.reduce((a, b) => a > b ? a : b);
    final safeMax = maxV <= 0 ? 1.0 : maxV;

    // Garis bantu putus-putus
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final f in [0.3, 0.6]) {
      final y = size.height * f;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), grid);
      }
    }

    // Titik
    final pts = <Offset>[];
    for (var i = 0; i < slots; i++) {
      final v = values[i];
      if (v == null) continue;
      pts.add(Offset(
        dx * (i + 0.5),
        size.height - bottomPad - (v / safeMax) * usableH,
      ));
    }
    if (pts.isEmpty) return;

    // Garis halus
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }

    // Area gradasi sampai tepi kanan
    final fill = Path.from(line)
      ..lineTo(size.width, pts.last.dy)
      ..lineTo(size.width, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withAlpha(90),
            lineColor.withAlpha(0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    for (final p in pts) {
      canvas.drawCircle(p, 5.5, Paint()..color = pointFill);
      canvas.drawCircle(
        p,
        5.5,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // Tooltip di titik terakhir
    final tp = TextPainter(
      text: TextSpan(
        text: tooltip,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: lineColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const padH = 10.0, padV = 5.0, dot = 8.0, gap = 5.0;
    final w = tp.width + padH * 2 + dot + gap;
    final h = tp.height + padV * 2;
    final last = pts.last;
    final left = (last.dx - w / 2).clamp(0.0, size.width - w);
    final top = (last.dy - h - 14).clamp(0.0, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, w, h),
        const Radius.circular(12),
      ),
      Paint()..color = tooltipBg,
    );
    canvas.drawCircle(
      Offset(left + padH + dot / 2, top + h / 2),
      dot / 2,
      Paint()..color = lineColor,
    );
    tp.paint(canvas, Offset(left + padH + dot + gap, top + padV));
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.values != values || old.tooltip != tooltip;
}
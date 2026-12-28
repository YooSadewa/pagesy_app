import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/navigation/main_shell_screen.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_update_dialog.dart';
import '../../../core/widgets/book_status_badge.dart';
import '../../books/data/book_model.dart';
import '../../books/presentation/pages/book_detail_screen.dart';
import '../../books/presentation/pages/favorite_books_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../home/data/home_service.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../profile/data/profile_repository.dart';
import '../../reading_session/presentation/reading_history_screen.dart';
import '../data/account_repository.dart';
import '../data/account_model.dart';
import 'account_settings_screen.dart';
import 'reading_goals_screen.dart';
import '../data/reading_goal_repository.dart';

int _asInt(dynamic v, [int fallback = 0]) =>
    v is num ? v.toInt() : (int.tryParse('$v') ?? fallback);

double _asDouble(dynamic v, [double fallback = 0]) =>
    v is num ? v.toDouble() : (double.tryParse('$v') ?? fallback);

class ProfilePinnedBook {
  final int? id;
  final String title;
  final String author;
  final String? coverUrl;
  final String status;
  const ProfilePinnedBook(
    this.title,
    this.author,
    this.coverUrl, {
    this.id,
    this.status = 'NEW',
  });

  static String? _resolveCoverUrl(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    if (value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (RegExp(r'^\d+$').hasMatch(value)) {
      return 'https://covers.openlibrary.org/b/id/$value-M.jpg';
    }
    return null;
  }

  factory ProfilePinnedBook.fromJson(Map<String, dynamic> json) {
    final nestedBook = json['book'] as Map<String, dynamic>?;
    final source = nestedBook ?? json;
    final authors = source['authors'] as List?;

    String? authorName = source['author'] as String?;
    if ((authorName == null || authorName.isEmpty) &&
        authors != null &&
        authors.isNotEmpty) {
      final firstAuthor = authors.first;
      authorName = firstAuthor is Map
          ? '${firstAuthor['author_name'] ?? firstAuthor['name'] ?? ''}'
          : '$firstAuthor';
    }

    final rawId = source['id'] ?? json['id'];
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString() ?? '');

    return ProfilePinnedBook(
      '${source['title'] ?? 'Tanpa Judul'}',
      (authorName == null || authorName.isEmpty) ? 'Penulis' : authorName,
      _resolveCoverUrl(
        source['coverUrl'] ?? source['cover_url'] ?? source['cover_id'],
      ),
      id: (parsedId != null && parsedId > 0) ? parsedId : null,
      status: (json['status'] ?? source['status'] ?? 'NEW').toString(),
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
  final String? username;
  final String? bio;
  final String? avatarPath;
  final String joinedAt;
  final int currentStreak;
  final int longestStreak;
  final int previousStreak;
  final int revivalQuotaRemaining;
  final bool isAtRisk;
  final bool canRevive;
  final String? revivalDeadline;
  final int unreadNotificationsCount;
  final List<ProfilePinnedBook> pinnedBooks;
  final int dailyTargetMinutes;
  final double averagePagesPerDay;
  final double averagePagesPerSession;
  final double weeklyConsistencyPercent;
  final int completedBooksThisYear;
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
  final String? goalId;
  final String goalTitle;
  final String goalMetricType;
  final String goalPeriodType;
  final int goalCurrentValue;
  final int goalTargetValue;
  final int goalThisMonthValue;

  const ProfileData({
    required this.name,
    this.username,
    this.bio,
    this.avatarPath,
    required this.joinedAt,
    required this.currentStreak,
    required this.longestStreak,
    this.previousStreak = 0,
    required this.revivalQuotaRemaining,
    this.isAtRisk = false,
    this.canRevive = false,
    this.revivalDeadline,
    this.unreadNotificationsCount = 0,
    required this.pinnedBooks,
    required this.dailyTargetMinutes,
    this.averagePagesPerDay = 0.0,
    this.averagePagesPerSession = 0.0,
    this.weeklyConsistencyPercent = 0.0,
    this.completedBooksThisYear = 0,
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
    required this.goalId,
    required this.goalTitle,
    required this.goalMetricType,
    required this.goalPeriodType,
    required this.goalCurrentValue,
    required this.goalTargetValue,
    required this.goalThisMonthValue,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    final user =
        (json['myAccount'] as Map<String, dynamic>?) ??
        (json['user'] as Map<String, dynamic>?) ??
        const {};
    final streak = json['streak'] as Map<String, dynamic>? ?? {};
    final summary = json['yearSummary'] as Map<String, dynamic>? ?? {};
    final goal = json['yearlyGoal'] as Map<String, dynamic>? ?? {};
    final fav = json['favoriteSummary'] as Map<String, dynamic>? ?? {};

    final rawAvatar =
        (user['avatarPath'] ?? user['avatar_path'] ?? json['avatarPath'])
            ?.toString();

    final rawUsername = (user['username'] ?? json['username'])?.toString().trim();
    final rawBio = (user['bio'] ?? json['bio'])?.toString().trim();

    return ProfileData(
      name: '${user['name'] ?? json['name'] ?? 'Pengguna'}',
      username: (rawUsername == null || rawUsername.isEmpty) ? null : rawUsername,
      bio: (rawBio == null || rawBio.isEmpty) ? null : rawBio,
      avatarPath: (rawAvatar == null || rawAvatar.trim().isEmpty)
          ? null
          : rawAvatar.trim(),
      joinedAt: '${user['joinedAt'] ?? streak['lastReadDate'] ?? ''}',
      currentStreak: _asInt(streak['currentStreak']),
      longestStreak: _asInt(streak['longestStreak']),
      previousStreak: _asInt(streak['previousStreak']),
      revivalQuotaRemaining: _asInt(streak['revivalQuotaRemaining']),
      isAtRisk: streak['isAtRisk'] == true,
      canRevive: streak['canRevive'] == true,
      revivalDeadline: streak['revivalDeadline']?.toString(),
      unreadNotificationsCount: _asInt(json['unreadNotificationsCount']),
      pinnedBooks: (json['pinnedBooks'] as List? ?? [])
          .map((e) => ProfilePinnedBook.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyTargetMinutes: _asInt(json['dailyTargetMinutes'], 0),
      averagePagesPerDay: _asDouble(json['averagePagesPerDay']),
      averagePagesPerSession: _asDouble(json['averagePagesPerSession']),
      weeklyConsistencyPercent: _asDouble(json['weeklyConsistencyPercent']),
      completedBooksThisYear: _asInt(json['completedBooksThisYear']),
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
      goalId: goal['goalId']?.toString(),
      goalTitle:
          '${goal['title'] ?? 'Target Baca ${summary['year'] ?? DateTime.now().year}'}',
      goalMetricType: '${goal['metricType'] ?? 'BOOKS'}',
      goalPeriodType: '${goal['periodType'] ?? 'YEARLY'}',
      goalCurrentValue: _asInt(
        goal['currentValue'],
        _asInt(goal['finishedBooks']),
      ),
      goalTargetValue: _asInt(
        goal['targetValue'],
        _asInt(goal['targetBooks'], 1),
      ),
      goalThisMonthValue: _asInt(
        goal['thisMonthValue'],
        _asInt(goal['booksThisMonth']),
      ),
    );
  }
}

class ProfileScreen extends ConsumerStatefulWidget {
  final VoidCallback? onLogout;

  /// Dipanggil saat kartu "Semua Favorit" ditekan.
  final VoidCallback? onSeeAllFavorites;

  const ProfileScreen({super.key, this.onLogout, this.onSeeAllFavorites});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const Color _peach = Color(0xFFEED5C7);
  static const Color _peachSoft = Color(0xFFF8E6DC);
  static const Color _track = Color(0xFFE8E2DC);
  static const Color _placeholder = Color(0xFFE8E3DD);

  // Target baca tahunan di-hold sementara sesuai tahap pengembangan
  static const bool _showYearlyGoalSection = true;

  bool _showDuration = true;
  bool _isRevivingStreak = false;
  bool _isCheckingUpdate = false;
  String _installedVersion = AppConstants.appVersion;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final version = await ref
          .read(appUpdateServiceProvider)
          .getInstalledVersion();
      if (mounted) {
        setState(() => _installedVersion = version);
      }
    });
  }

  Future<void> _handleCheckAppUpdate() async {
    if (_isCheckingUpdate) return;
    setState(() => _isCheckingUpdate = true);
    try {
      final service = ref.read(appUpdateServiceProvider);
      final info = await service.checkForUpdate(respectDismissed: false);
      if (!mounted) return;
      if (info == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Gagal memeriksa pembaruan. Coba lagi nanti.'),
            ),
          );
        return;
      }
      if (!info.updateAvailable) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Aplikasi sudah versi terbaru (v${info.currentVersion}).',
              ),
            ),
          );
        return;
      }
      await AppUpdateDialog.show(context, info: info, service: service);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal memeriksa pembaruan. Coba lagi nanti.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _isCheckingUpdate = false);
    }
  }

  Future<void> _handleReviveStreak() async {
    if (_isRevivingStreak) return;
    setState(() => _isRevivingStreak = true);
    try {
      final res = await ref
          .read(notificationRepositoryProvider)
          .reviveStreak();
      ref.invalidate(profileOverviewProvider(null));
      ref.invalidate(homeDataProvider);
      ref.invalidate(notificationsListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(res.message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal menghidupkan kembali streak.')),
        );
    } finally {
      if (mounted) setState(() => _isRevivingStreak = false);
    }
  }

  Future<void> _openFavorites() async {
    if (widget.onSeeAllFavorites != null) {
      widget.onSeeAllFavorites!();
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const FavoriteBooksScreen()));
    if (mounted) {
      ref.invalidate(profileOverviewProvider(null));
    }
  }

  Future<void> _openAccountSettings(String currentName) async {
    final updated = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => AccountSettingScreen(initialName: currentName),
      ),
    );

    if (!mounted || updated == null) return;

    ref.invalidate(profileOverviewProvider(null));
    ref.invalidate(myAccountProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileOverviewProvider(null));
    final account = ref.watch(myAccountProvider).maybeWhen(
      data: (a) => a,
      orElse: () => null,
    );

    return profileAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: ProfilePageSkeleton()),
        bottomNavigationBar: AppBottomNavBar(currentTab: MainTab.profile),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(profileOverviewProvider(null));
              ref.invalidate(myAccountProvider);
              await ref.read(profileOverviewProvider(null).future);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.72,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat profil: $err',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            ref.invalidate(profileOverviewProvider(null));
                            ref.invalidate(myAccountProvider);
                          },
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.profile),
      ),
      data: (data) => _buildScaffold(data, account),
    );
  }

  Widget _buildScaffold(ProfileData d, AccountModel? account) {
    final displayName =
        (account?.name.trim().isNotEmpty ?? false) ? account!.name : d.name;
    final displayUsername =
        (account?.username.trim().isNotEmpty ?? false)
            ? account!.username
            : ((d.username ?? '').trim().isNotEmpty ? d.username! : displayName);
    final displayAvatar = account?.avatarPath ?? d.avatarPath;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileOverviewProvider(null));
            ref.invalidate(myAccountProvider);
            await ref.read(profileOverviewProvider(null).future);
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
                // 1. Header
                AppHeader(
                  username: displayUsername,
                  streakCount: d.currentStreak,
                  avatarPath: displayAvatar,
                  unreadNotificationCount: d.unreadNotificationsCount,
                  onNotificationTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                    if (mounted && changed == true) {
                      ref.invalidate(profileOverviewProvider(null));
                    }
                  },
                ),
                const SizedBox(height: 16),

                // 2. Kartu profil
                _buildProfileCard(d, account),
                const SizedBox(height: 16),

                // 3. Streak, rekor, revival
                _buildStatsRow(d),
                if (d.isAtRisk) ...[
                  const SizedBox(height: 12),
                  _buildAtRiskRevivalCard(d),
                ],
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

                // 7. Target baca tahunan (di-hold sementara)
                if (_showYearlyGoalSection) ...[
                  _buildTargetSection(d),
                  const SizedBox(height: 20),
                ],

                // 8. Pembaruan Aplikasi
                _buildAppUpdateCard(),
                const SizedBox(height: 16),

                // 9. Keluar dari akun
                _buildLogoutButton(),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.profile),
    );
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
    EdgeInsets padding = const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 6,
    ),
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
        ?trailing,
      ],
    );
  }

  String _initialFor(String name) =>
      name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

  Widget _buildProfileCard(ProfileData d, AccountModel? account) {
    final displayName =
        (account?.name.trim().isNotEmpty ?? false) ? account!.name : d.name;
    final avatarUrl =
        AppHeader.resolveAvatarUrl(account?.avatarPath ?? d.avatarPath);
    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;
    final cleanUsername = (account?.username ?? d.username ?? '')
        .trim()
        .replaceFirst(RegExp(r'^@+'), '');
    final bioText = (account?.bio ?? d.bio ?? '').trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEAD8CD),
              border: Border.all(color: AppColors.border, width: 3),
            ),
            child: ClipOval(
              child: hasAvatar
                  ? Image.network(
                      avatarUrl,
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          _initialFor(displayName),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        _initialFor(displayName),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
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
                        displayName,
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
                        onTap: () => _openAccountSettings(displayName),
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
                if (cleanUsername.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '@$cleanUsername',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  bioText.isNotEmpty ? bioText : 'Belum ada bio.',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontStyle:
                        bioText.isEmpty ? FontStyle.italic : FontStyle.normal,
                    color: AppColors.textSecondary,
                  ),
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

  Widget _buildAtRiskRevivalCard(ProfileData d) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Streak ${d.previousStreak} Hari Terancam Hangus!',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Kamu masih dalam masa tenggang hingga pukul 23:59 hari ini untuk memulihkan streak.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          if (d.canRevive)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isRevivingStreak ? null : _handleReviveStreak,
                icon: _isRevivingStreak
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.healing_rounded, size: 17),
                label: Text(
                  _isRevivingStreak
                      ? 'Menghidupkan Streak...'
                      : 'Hidupkan Kembali Streak',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          else
            const Text(
              'Jatah revival bulan ini sudah habis (0/3).',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9E3B2B),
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
    final displayBooks = books.take(3).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.push_pin,
            'Buku Favorit Tersemat (${displayBooks.length}/3)',
            trailing: GestureDetector(
              onTap: _openFavorites,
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
          if (displayBooks.isEmpty)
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: i < displayBooks.length
                        ? _buildPinnedBookItem(displayBooks[i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _openPinnedBookDetail(ProfilePinnedBook book) async {
    final bookId = book.id;
    if (bookId == null || bookId <= 0) return;

    await Navigator.of(context).push<BookModel>(
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(
          bookId: bookId,
          title: book.title,
          author: book.author,
          coverUrl: book.coverUrl,
        ),
      ),
    );

    if (mounted) {
      ref.invalidate(profileOverviewProvider(null));
    }
  }

  Widget _buildPinnedBookItem(ProfilePinnedBook book) {
    final coverUrl = book.coverUrl;
    final hasCover = coverUrl != null && coverUrl.isNotEmpty;
    final canOpen = book.id != null && book.id! > 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: canOpen ? () => _openPinnedBookDetail(book) : null,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 104 / 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: _placeholder,
                      child: hasCover
                          ? Image.network(
                              coverUrl,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  _buildPinnedBookFallback(book.title),
                            )
                          : _buildPinnedBookFallback(book.title),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: BookStatusBadge(
                      status: book.status,
                      compact: true,
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground.withAlpha(230),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.push_pin,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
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
      ),
    );
  }

  Widget _buildPinnedBookFallback(String title) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 32, 10, 10),
      decoration: const BoxDecoration(
        color: _placeholder,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.menu_book_rounded,
            size: 26,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.2,
              fontWeight: FontWeight.w600,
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
    final consistencyPrefix = d.weeklyConsistencyPercent >= 0 ? '+' : '';
    final consistencyPositive = d.weeklyConsistencyPercent >= 0;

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
            trailing: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ReadingHistoryScreen(),
                  ),
                );
              },
              child: _buildPill(
                'Riwayat Sesi',
                icon: Icons.history_rounded,
                bg: AppColors.tagOrangeBg,
                fg: AppColors.primary,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rata-rata Halaman/Hari',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_fmtDecimal(d.averagePagesPerDay)} hal',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: 'Serif',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Konsistensi vs Minggu Lalu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$consistencyPrefix${_fmtDecimal(d.weeklyConsistencyPercent)}%',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: consistencyPositive
                              ? AppColors.streakGreen
                              : AppColors.primary,
                          fontFamily: 'Serif',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
    final hasTarget = target > 0;
    final maxMinutes = data
        .map((e) => e.minutes)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final scaleMax = [
      1,
      maxMinutes,
      if (hasTarget) target,
    ].reduce((a, b) => a > b ? a : b);
    double h(int v) => v / scaleMax * maxBar;

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: hasTarget
              ? Row(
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
                )
              : GestureDetector(
                  onTap: _openReadingGoals,
                  child: const Text(
                    'Atur target menit',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: maxBar + labelH,
          child: Stack(
            children: [
              if (hasTarget)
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
                                fontWeight: (maxMinutes > 0 && e.minutes == maxMinutes)
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: (maxMinutes > 0 && e.minutes == maxMinutes)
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
                              color: hasTarget
                                  ? (e.minutes < target
                                      ? _peachSoft
                                      : AppColors.primary)
                                  : (e.minutes == 0
                                      ? _peachSoft
                                      : AppColors.primary),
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
                    fontWeight: (maxMinutes > 0 && e.minutes == maxMinutes)
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: (maxMinutes > 0 && e.minutes == maxMinutes)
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

  Widget _buildTrendSection(ProfileData d) {
    final trend = d.monthlyTrend;
    final headline = _showDuration
        ? '${d.totalMinutes ~/ 60} Jam'
        : '${_fmtInt(d.totalPages)} Hal';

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
          onTap: _openFavorites,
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

  Future<void> _openReadingGoals() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ReadingGoalsScreen()));
    if (!mounted) return;
    ref.invalidate(readingGoalsProvider);
    ref.invalidate(profileOverviewProvider(null));
  }

  Widget _buildTargetSection(ProfileData d) {
    final hasGoal = d.goalId != null && d.goalId!.isNotEmpty;
    final metric = d.goalMetricType.toUpperCase();
    final unitLabel = switch (metric) {
      'PAGES' => 'Halaman',
      'MINUTES' => 'Menit',
      _ => 'Buku',
    };
    final unitLower = unitLabel.toLowerCase();

    final target = d.goalTargetValue <= 0 ? 1 : d.goalTargetValue;
    final current = d.goalCurrentValue;
    final progress = (current / target).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    final remaining = (target - current).clamp(0, 9999999);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            Icons.flag_rounded,
            hasGoal ? d.goalTitle : 'Target Baca ${d.year}',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasGoal) ...[
                  _buildPill(
                    '$percent%',
                    bg: AppColors.tagOrangeBg,
                    fg: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                ],
                GestureDetector(
                  onTap: _openReadingGoals,
                  child: Text(
                    hasGoal ? 'Kelola' : 'Atur Target',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (!hasGoal)
            const Text(
              'Belum ada target baca aktif. Ketuk "Atur Target" untuk menetapkan target buku, halaman, atau menit membaca.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            )
          else ...[
            Text(
              '${_fmtInt(current)} dari ${_fmtInt(target)} $unitLabel Tercapai',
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
                  '+${_fmtInt(d.goalThisMonthValue)} $unitLower bulan ini',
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
                  child: _buildTargetInfo(
                    'Sisa Target',
                    '${_fmtInt(remaining)} $unitLabel Lagi',
                  ),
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

  Widget _buildAppUpdateCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.tagOrangeBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.system_update_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembaruan Aplikasi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Versi terpasang: v$_installedVersion',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _isCheckingUpdate ? null : _handleCheckAppUpdate,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _isCheckingUpdate
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Text(
                    'Cek Update',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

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
      if (widget.onLogout != null) {
        widget.onLogout!();
        return;
      }

      await ref.read(authServiceProvider).logout();
      if (!mounted) return;
      MainShellScreen.invalidateAllUserData(ref);
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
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
    const topPad = 40.0;
    const bottomPad = 10.0;
    final usableH = size.height - topPad - bottomPad;

    final nonNull = values.whereType<double>().toList();
    if (nonNull.isEmpty) return;
    final maxV = nonNull.reduce((a, b) => a > b ? a : b);
    final safeMax = maxV <= 0 ? 1.0 : maxV;

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final f in [0.3, 0.6]) {
      final y = size.height * f;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), grid);
      }
    }

    final pts = <Offset>[];
    for (var i = 0; i < slots; i++) {
      final v = values[i];
      if (v == null) continue;
      pts.add(
        Offset(
          dx * (i + 0.5),
          size.height - bottomPad - (v / safeMax) * usableH,
        ),
      );
    }
    if (pts.isEmpty) return;

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }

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
          colors: [lineColor.withAlpha(90), lineColor.withAlpha(0)],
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

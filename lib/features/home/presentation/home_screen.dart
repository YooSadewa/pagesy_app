import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pagesy_frontend/core/constants/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/navigation/app_navigation.dart';
import '../../../core/network/graphql_client.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/book_status_badge.dart';
import '../../auth/data/auth_service.dart' show ApiException;
import '../../books/data/book_model.dart';
import '../../books/data/book_repository.dart';
import '../../books/presentation/pages/book_detail_screen.dart';
import '../../books/presentation/pages/recommendation_books_screen.dart';
import '../../friends/presentation/friends_providers.dart';
import '../../notifications/data/fcm_service.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../profile/data/profile_repository.dart';
import '../../reading_session/data/offline_reading_queue_service.dart';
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
  final Set<String> _dismissedResetModalKeys = <String>{};
  bool _isRevivingStreak = false;
  bool _isStreakModalOpen = false;
  bool _didSyncFcm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didSyncFcm) return;
      _didSyncFcm = true;
      ref.read(offlineReadingQueueServiceProvider).syncPendingActions();
      if (FcmService.instance.isInitialized) {
        try {
          FcmService.instance.syncTokenWithServer(
            ref.read(graphQLClientProvider).value,
          );
        } catch (_) {}
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeDataProvider);

    return homeAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: HomePageSkeleton()),
        bottomNavigationBar: AppBottomNavBar(currentTab: MainTab.home),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(homeDataProvider.future),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.75,
                child: Center(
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
            ),
          ),
        ),
        bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.home),
      ),
      data: (data) => _buildHomeFromData(context, data),
    );
  }

  Widget _buildHomeFromData(BuildContext context, Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>;
    final streak = data['streak'] as Map<String, dynamic>?;
    final streakProgress = data['streakProgress'] as Map<String, dynamic>?;
    final readingBooks = data['readingBooks'] as List? ?? [];
    final genreBooks = data['genreRecommendations'] as List? ?? [];
    final trendBooks = data['trendRecommendations'] as List? ?? [];

    final String username = user['username'] ?? '';
    final String? avatarPath = user['avatarPath'] as String?;
    final int currentStreak = (streak?['currentStreak'] as num?)?.toInt() ?? 0;
    final int previousStreak = (streak?['previousStreak'] as num?)?.toInt() ?? 0;
    final int revivalQuota =
        (streak?['revivalQuotaRemaining'] as num?)?.toInt() ?? 3;
    final bool isAtRisk = streak?['isAtRisk'] == true;
    final bool canRevive = streak?['canRevive'] == true;
    final String? revivalDeadline = streak?['revivalDeadline']?.toString();
    final bool isStreakSafeToday = streakProgress == null
        ? currentStreak > 0
        : streakProgress['is_streak_safe'] == true;
    final int unreadNotificationsCount =
        (data['unreadNotificationsCount'] as num?)?.toInt() ?? 0;

    final activeReadingBook = readingBooks.isNotEmpty ? readingBooks[0] : null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _maybeShowStreakModal(data);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.refresh(homeDataProvider.future),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header
                AppHeader(
                  username: username,
                  streakCount: currentStreak,
                  avatarPath: avatarPath,
                  unreadNotificationCount: unreadNotificationsCount,
                  isStreakActive: isStreakSafeToday && currentStreak > 0 && !isAtRisk,
                  onNotificationTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                    if (mounted && changed == true) {
                      ref.invalidate(homeDataProvider);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // 2. Reading Streak Card
                _buildStreakCard(
                  currentStreak: currentStreak,
                  previousStreak: previousStreak,
                  revivalQuota: revivalQuota,
                  isAtRisk: isAtRisk,
                  canRevive: canRevive,
                  isStreakSafeToday: isStreakSafeToday,
                  revivalDeadline: revivalDeadline,
                ),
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
      ref.invalidate(profileOverviewProvider(null));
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
          duration: Duration(seconds: 2),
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

  Future<void> _maybeShowStreakModal(Map<String, dynamic> data) async {
    if (!mounted || _isStreakModalOpen) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;

    final user = data['user'] as Map<String, dynamic>?;
    final userId = user?['id']?.toString() ?? '0';
    final streak = data['streak'] as Map<String, dynamic>?;
    final expiredNotice = data['expiredStreakNotice'] as Map<String, dynamic>?;

    final bool isAtRisk = streak?['isAtRisk'] == true;
    final bool canRevive = streak?['canRevive'] == true;
    final int previousStreak = (streak?['previousStreak'] as num?)?.toInt() ?? 0;
    final int revivalQuota =
        (streak?['revivalQuotaRemaining'] as num?)?.toInt() ?? 0;
    final String? revivalDeadline = streak?['revivalDeadline']?.toString();
    final String? atRiskSince = streak?['atRiskSince']?.toString();

    _StreakModalConfig? config;

    if (isAtRisk && canRevive && previousStreak > 0) {
      config = _StreakModalConfig(
        kind: _StreakModalKind.canRevive,
        key: 'revive_${userId}_${atRiskSince ?? ''}_$previousStreak',
        previousStreak: previousStreak,
        revivalQuota: revivalQuota,
        revivalDeadlineText: _formatRevivalDeadlineText(revivalDeadline),
      );
    } else if (isAtRisk && !canRevive && previousStreak > 0) {
      final modalKey = 'exhausted_${userId}_${atRiskSince ?? ''}_$previousStreak';
      if (await _isResetModalDismissed(userId, modalKey)) return;
      config = _StreakModalConfig(
        kind: _StreakModalKind.quotaExhausted,
        key: modalKey,
        previousStreak: previousStreak,
        revivalQuota: revivalQuota,
      );
    } else if (!isAtRisk && expiredNotice != null) {
      final noticeId = expiredNotice['id']?.toString() ?? '';
      final noticeData = expiredNotice['data'] as Map<String, dynamic>?;
      final lostStreak =
          (noticeData?['previousStreak'] as num?)?.toInt() ?? 0;
      final noticeQuota =
          (noticeData?['revivalQuotaRemaining'] as num?)?.toInt() ??
          revivalQuota;
      final modalKey = 'expired_${userId}_${noticeId}_$lostStreak';
      if (await _isResetModalDismissed(userId, modalKey)) return;
      config = _StreakModalConfig(
        kind: _StreakModalKind.expiredNotice,
        key: modalKey,
        previousStreak: lostStreak,
        revivalQuota: noticeQuota,
        noticeId: noticeId,
        customMessage: expiredNotice['message']?.toString(),
      );
    }

    if (config == null || !mounted || _isStreakModalOpen) return;
    final activeRoute = ModalRoute.of(context);
    if (activeRoute != null && !activeRoute.isCurrent) return;

    final modalConfig = config;
    _isStreakModalOpen = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _StreakStatusModalDialog(
          config: modalConfig,
          onRevive: () async {
            final res = await ref
                .read(notificationRepositoryProvider)
                .reviveStreak();
            _invalidateStreakProviders();
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
            if (mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(res.message)));
            }
          },
          onAcknowledgeReset: () async {
            await _markResetModalDismissed(userId, modalConfig.key);
            try {
              if (modalConfig.kind == _StreakModalKind.quotaExhausted) {
                await ref
                    .read(notificationRepositoryProvider)
                    .acknowledgeStreakReset();
              } else if (modalConfig.noticeId != null &&
                  modalConfig.noticeId!.isNotEmpty) {
                await ref
                    .read(notificationRepositoryProvider)
                    .markAsRead(modalConfig.noticeId!);
              }
            } catch (_) {
              // Tetap tutup modal jika offline; status lokal sudah dicatat.
            }
            _invalidateStreakProviders();
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      );
    } finally {
      _isStreakModalOpen = false;
    }
  }

  Future<bool> _isResetModalDismissed(String userId, String modalKey) async {
    if (_dismissedResetModalKeys.contains(modalKey)) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('acknowledged_streak_reset_$userId') == modalKey;
    } catch (_) {
      return false;
    }
  }

  Future<void> _markResetModalDismissed(String userId, String modalKey) async {
    _dismissedResetModalKeys.add(modalKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('acknowledged_streak_reset_$userId', modalKey);
    } catch (_) {}
  }

  void _invalidateStreakProviders() {
    ref.invalidate(homeDataProvider);
    ref.invalidate(profileOverviewProvider(null));
    ref.invalidate(notificationsListProvider);
    ref.invalidate(headerInfoProvider);
  }

  Future<void> _handleReviveStreak() async {
    if (_isRevivingStreak) return;
    setState(() => _isRevivingStreak = true);
    try {
      final res = await ref
          .read(notificationRepositoryProvider)
          .reviveStreak();
      _invalidateStreakProviders();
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

  String _formatRevivalDeadlineText(String? iso) {
    if (iso == null || iso.isEmpty) return 'pukul 23:59 hari ini';
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return 'pukul 23:59 hari ini';
    final hh = parsed.hour.toString().padLeft(2, '0');
    final mm = parsed.minute.toString().padLeft(2, '0');
    return 'pukul $hh:$mm hari ini';
  }

  Widget _buildStreakCard({
    required int currentStreak,
    required int previousStreak,
    required int revivalQuota,
    required bool isAtRisk,
    required bool canRevive,
    required bool isStreakSafeToday,
    String? revivalDeadline,
  }) {
    final bool isPadamToday =
        !isAtRisk && currentStreak > 0 && !isStreakSafeToday;
    final bool isLitToday =
        !isAtRisk && currentStreak > 0 && isStreakSafeToday;

    final headline = isAtRisk
        ? 'Streak $previousStreak Hari Terancam!'
        : '$currentStreak Hari Beruntun';
    final subtitle = isAtRisk
        ? 'Masa tenggang hingga ${_formatRevivalDeadlineText(revivalDeadline)}'
        : (isLitToday
              ? 'Target membaca 10 menit hari ini sudah tercapai'
              : (isPadamToday
                    ? 'Streak padam pukul 00:00 — baca 10 menit hari ini untuk menyalakannya kembali'
                    : 'Baca minimal 10 menit hari ini untuk memulai streak barumu'));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isAtRisk
              ? const [Color(0xFFFFEDE2), Color(0xFFFFF8F2)]
              : (isLitToday
                    ? const [Color(0xFFFFF3EC), Color(0xFFFFF9F5)]
                    : const [Color(0xFFF7F2EC), Color(0xFFFCF9F5)]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAtRisk
              ? AppColors.primary.withValues(alpha: 0.45)
              : const Color(0xFFF3E3D8),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isAtRisk
                      ? const Color(0xFFFAD3BE)
                      : (isLitToday
                            ? const Color(0xFFEED5C7)
                            : const Color(0xFFE8E1D9)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isAtRisk
                      ? Icons.warning_amber_rounded
                      : (isLitToday
                            ? Icons.local_fire_department
                            : Icons.local_fire_department_outlined),
                  color: (isAtRisk || isLitToday)
                      ? AppColors.primary
                      : AppColors.textMuted,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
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
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStreakBadge(
                currentStreak,
                isAtRisk: isAtRisk,
                isStreakSafeToday: isStreakSafeToday,
              ),
            ],
          ),
          if (isAtRisk) ...[
            const SizedBox(height: 12),
            if (canRevive)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isRevivingStreak ? null : _handleReviveStreak,
                  icon: _isRevivingStreak
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.healing_rounded, size: 18),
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
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBE9E7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Jatah revival bulan ini sudah habis (0/3). Kuota akan di-reset awal bulan depan.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF9E3B2B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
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

  Widget _buildStreakBadge(
    int currentStreak, {
    bool isAtRisk = false,
    bool isStreakSafeToday = false,
  }) {
    if (isAtRisk) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFDE2D8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 12,
              color: Color(0xFFB33E1B),
            ),
            SizedBox(width: 4),
            Text(
              'At Risk',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB33E1B),
              ),
            ),
          ],
        ),
      );
    }

    final bool isAlive = currentStreak > 0;
    final bool safeToday = isAlive && isStreakSafeToday;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: safeToday
            ? AppColors.streakGreenBg
            : (isAlive ? const Color(0xFFEDE8E2) : AppColors.tagOrangeBg),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            safeToday
                ? Icons.check_circle
                : (isAlive
                      ? Icons.local_fire_department_outlined
                      : Icons.play_circle_outline),
            size: 12,
            color: safeToday
                ? AppColors.streakGreen
                : (isAlive ? AppColors.textSecondary : AppColors.primary),
          ),
          const SizedBox(width: 4),
          Text(
            safeToday
                ? 'Streak Hidup'
                : (isAlive ? 'Streak Padam' : 'Mulai Streak'),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: safeToday
                  ? AppColors.streakGreen
                  : (isAlive ? AppColors.textSecondary : AppColors.primary),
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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionScreen(
          bookId: book.id > 0 ? book.id.toString() : null,
        ),
      ),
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
            BookStatusBadge(
              status: activeBook['status']?.toString() ?? 'READING',
              showPrefix: true,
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
        readingStatus: userBook?['status']?.toString() ?? 'NEW',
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
    String readingStatus = 'NEW',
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
                    left: 8,
                    child: BookStatusBadge(
                      status: readingStatus,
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
                        onTap: isTogglingBookmark ? null : onToggleBookmark,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: isTogglingBookmark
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

enum _StreakModalKind { canRevive, quotaExhausted, expiredNotice }

class _StreakModalConfig {
  final _StreakModalKind kind;
  final String key;
  final int previousStreak;
  final int revivalQuota;
  final String? revivalDeadlineText;
  final String? noticeId;
  final String? customMessage;

  const _StreakModalConfig({
    required this.kind,
    required this.key,
    required this.previousStreak,
    required this.revivalQuota,
    this.revivalDeadlineText,
    this.noticeId,
    this.customMessage,
  });
}

class _StreakStatusModalDialog extends StatefulWidget {
  final _StreakModalConfig config;
  final Future<void> Function() onRevive;
  final Future<void> Function() onAcknowledgeReset;

  const _StreakStatusModalDialog({
    required this.config,
    required this.onRevive,
    required this.onAcknowledgeReset,
  });

  @override
  State<_StreakStatusModalDialog> createState() =>
      _StreakStatusModalDialogState();
}

class _StreakStatusModalDialogState extends State<_StreakStatusModalDialog> {
  bool _submitting = false;
  String? _errorMessage;

  Future<void> _handlePressed() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      if (widget.config.kind == _StreakModalKind.canRevive) {
        await widget.onRevive();
      } else {
        await widget.onAcknowledgeReset();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final isRevivable = cfg.kind == _StreakModalKind.canRevive;

    final String title;
    final String body;
    if (isRevivable) {
      title = 'Streak Kamu Padam!';
      body =
          'Kamu tidak membaca minimal 10 menit kemarin sehingga streak ${cfg.previousStreak} harimu padam.\n\n'
          'Gunakan 1 kuota revival untuk menyalakan kembali streak sebelum ${cfg.revivalDeadlineText ?? 'pukul 23:59 hari ini'}.';
    } else if (cfg.kind == _StreakModalKind.quotaExhausted) {
      title = 'Streak Direset ke 0';
      body =
          'Streak ${cfg.previousStreak} harimu telah mati dan direset ke 0 karena kamu melewatkan hari baca kemarin, sedangkan kuota revival bulan ini sudah habis (0/3).\n\n'
          'Yuk mulai bangun streak baru hari ini dengan membaca minimal 10 menit!';
    } else {
      title = 'Streak Hangus & Direset ke 0';
      body = (cfg.customMessage != null && cfg.customMessage!.trim().isNotEmpty)
          ? '${cfg.customMessage!}\n\nYuk mulai bangun streak baru hari ini dengan membaca minimal 10 menit!'
          : 'Streak ${cfg.previousStreak} harimu telah hangus dan direset ke 0 karena tidak dinyalakan kembali sebelum batas waktu berakhir.\n\n'
                'Yuk mulai bangun streak baru hari ini dengan membaca minimal 10 menit!';
    }

    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isRevivable
                    ? const Color(0xFFFDECE3)
                    : const Color(0xFFEDE8E2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isRevivable
                    ? Icons.warning_amber_rounded
                    : Icons.local_fire_department_outlined,
                size: 36,
                color: isRevivable ? AppColors.primary : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Serif',
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isRevivable
                    ? AppColors.tagOrangeBg
                    : const Color(0xFFFBE9E7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isRevivable
                    ? 'Sisa Kuota Revival: ${cfg.revivalQuota}/3'
                    : (cfg.revivalQuota <= 0
                          ? 'Kuota Revival Habis (0/3)'
                          : 'Streak Kembali ke 0'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isRevivable
                      ? AppColors.primary
                      : const Color(0xFF9E3B2B),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFB3261E),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _handlePressed,
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        isRevivable
                            ? Icons.healing_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 18,
                      ),
                label: Text(
                  _submitting
                      ? (isRevivable ? 'Menyalakan Streak...' : 'Memproses...')
                      : (isRevivable ? 'Gunakan Kuota Revival' : 'Mengerti'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../auth/data/auth_service.dart' show ApiException;
import '../../friends/presentation/friend_requests_screen.dart';
import '../../home/data/home_service.dart';
import '../../profile/data/profile_repository.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _isReviving = false;
  bool _isMarkingAll = false;
  bool _hasChanges = false;

  Future<void> _reviveFromNotification(UserNotificationItem item) async {
    if (_isReviving) return;

    setState(() => _isReviving = true);
    try {
      final res = await ref
          .read(notificationRepositoryProvider)
          .reviveStreak();
      if (!item.isRead && item.id.isNotEmpty) {
        await ref.read(notificationRepositoryProvider).markAsRead(item.id);
      }
      _hasChanges = true;
      ref.invalidate(notificationsListProvider);
      ref.invalidate(homeDataProvider);
      ref.invalidate(profileOverviewProvider(null));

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
      if (mounted) setState(() => _isReviving = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_isMarkingAll) return;
    setState(() => _isMarkingAll = true);
    try {
      await ref.read(notificationRepositoryProvider).markAllAsRead();
      _hasChanges = true;
      ref.invalidate(notificationsListProvider);
      ref.invalidate(homeDataProvider);
      ref.invalidate(profileOverviewProvider(null));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menandai notifikasi.')),
      );
    } finally {
      if (mounted) setState(() => _isMarkingAll = false);
    }
  }

  Future<void> _markSingleRead(UserNotificationItem item) async {
    if (item.isRead || item.id.isEmpty) return;
    try {
      await ref.read(notificationRepositoryProvider).markAsRead(item.id);
      _hasChanges = true;
      ref.invalidate(notificationsListProvider);
      ref.invalidate(homeDataProvider);
      ref.invalidate(profileOverviewProvider(null));
    } catch (_) {}
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final asyncList = ref.watch(notificationsListProvider);
    final homeStreak = ref.watch(homeDataProvider).maybeWhen(
          data: (d) => d['streak'] as Map<String, dynamic>?,
          orElse: () => null,
        );
    final bool liveCanRevive = homeStreak?['canRevive'] == true;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(
          bottom: BorderSide(color: AppColors.border, width: 0.8),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context, _hasChanges),
        ),
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isMarkingAll ? null : _markAllRead,
            child: _isMarkingAll
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Menandai...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  )
                : const Text(
                    'Tandai Dibaca',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
          ),
        ],
      ),
      body: asyncList.when(
        loading: () => const ListCardSkeletonList(
          itemCount: 6,
          withAvatar: false,
        ),
        error: (err, _) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.refresh(notificationsListProvider.future),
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
                        err is ApiException
                            ? err.message
                            : 'Gagal memuat notifikasi.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(notificationsListProvider),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => ref.refresh(notificationsListProvider.future),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.72,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: const BoxDecoration(
                              color: AppColors.tagOrangeBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              size: 36,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Belum ada notifikasi',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Pengingat saat streak at risk akan muncul di sini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(notificationsListProvider);
              await ref.read(notificationsListProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final showReviveBtn =
                    item.supportsReviveAction &&
                    (liveCanRevive || (homeStreak == null && item.canRevive));
                final isWarmHighlighted =
                    item.isStreakAtRisk ||
                    item.isStreakReminder ||
                    item.isStreakRevivalLastChance ||
                    item.isSessionAutoClosed ||
                    item.isFriendRequestReceived ||
                    item.isFriendRequestAccepted;

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    await _markSingleRead(item);
                    if (!context.mounted) return;
                    if (item.isFriendRequestReceived) {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FriendRequestsScreen(),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.isRead
                          ? AppColors.cardBackground
                          : const Color(0xFFFFF5EE),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: item.isRead
                            ? AppColors.border
                            : AppColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: isWarmHighlighted
                                    ? const Color(0xFFFDECE3)
                                    : (item.isStreakExpired
                                          ? const Color(0xFFEDE8E2)
                                          : const Color(0xFFEFEBE4)),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                (item.isStreakAtRisk ||
                                        item.isStreakRevivalLastChance)
                                    ? Icons.local_fire_department
                                    : (item.isStreakReminder
                                          ? Icons.timer_outlined
                                          : (item.isSessionAutoClosed
                                                ? Icons.pause_circle_outline_rounded
                                                : (item.isFriendRequestReceived
                                                      ? Icons.person_add_alt_1_rounded
                                                      : (item.isFriendRequestAccepted
                                                            ? Icons.people_alt_rounded
                                                            : (item.isStreakExpired
                                                                  ? Icons.local_fire_department_outlined
                                                                  : Icons.notifications_active_outlined))))),
                                size: 20,
                                color: item.isStreakExpired
                                    ? AppColors.textMuted
                                    : AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (!item.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.message,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _formatTimeAgo(item.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (showReviveBtn) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isReviving
                                  ? null
                                  : () => _reviveFromNotification(item),
                              icon: _isReviving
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
                                _isReviving
                                    ? 'Memulihkan...'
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
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

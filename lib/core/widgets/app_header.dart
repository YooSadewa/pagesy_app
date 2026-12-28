import 'package:flutter/material.dart';
import 'package:pagesy_frontend/core/constants/app_colors.dart';

import '../../features/notifications/presentation/notifications_screen.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.username,
    required this.streakCount,
    this.avatarPath,
    this.unreadNotificationCount = 0,
    this.onNotificationTap,
    this.isStreakActive = true,
  });

  final String username;
  final int streakCount;
  final String? avatarPath;
  final int unreadNotificationCount;
  final VoidCallback? onNotificationTap;
  final bool isStreakActive;

  static String? resolveAvatarUrl(String? avatarPath) {
    if (avatarPath == null || avatarPath.trim().isEmpty) return null;
    final trimmed = avatarPath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final fileName = trimmed.split('/').last.trim();
    if (fileName.isEmpty) return null;

    return 'http://127.0.0.1:8000/media/avatars/$fileName';
  }

  Widget _buildInitial() {
    return Center(
      child: Text(
        username.trim().isNotEmpty ? username.trim()[0].toUpperCase() : '?',
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = resolveAvatarUrl(avatarPath);
    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;

    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFEAD8CD),
          child: hasAvatar
              ? ClipOval(
                  child: Image.network(
                    avatarUrl,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _buildInitial(),
                  ),
                )
              : _buildInitial(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Halo, $username',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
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
              Icon(
                isStreakActive && streakCount > 0
                    ? Icons.local_fire_department
                    : Icons.local_fire_department_outlined,
                color: isStreakActive && streakCount > 0
                    ? AppColors.primary
                    : AppColors.textMuted,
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
        Material(
          color: AppColors.cardBackground,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap:
                onNotificationTap ??
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                    size: 20,
                  ),
                ),
                if (unreadNotificationCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(minWidth: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD93829),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        unreadNotificationCount > 9
                            ? '9+'
                            : '$unreadNotificationCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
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
}
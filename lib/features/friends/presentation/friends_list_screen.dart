import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'friend_profile_screen.dart';
import 'add_friend_screen.dart';
import 'friend_requests_screen.dart';
import 'friends_providers.dart';
import '../data/friend_models.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../notifications/presentation/notifications_screen.dart';

class SocialScreen extends ConsumerStatefulWidget {
  const SocialScreen({super.key});

  @override
  ConsumerState<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends ConsumerState<SocialScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Badge angka kecil (dipakai di chip tombol Permintaan Baru)
  Widget _countBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xFFF3DDD3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFC05621),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  // Bentuk map sama seperti data dummy sebelumnya, supaya FriendProfileScreen
  // tidak perlu diubah. API belum punya streak/status/online, jadi diberi default.
  Map<String, dynamic> _toMap(FriendUser f) => {
        'id': f.id,
        'name': f.name,
        'username': '@${f.username}',
        'avatar': _initials(f.name),
        'avatarPath': f.avatarPath,
        'streak': f.currentStreak,
        'status': '@${f.username}',
        'isOnline': false,
      };

  void _reload() {
    ref.invalidate(myFriendsProvider);
    ref.invalidate(incomingRequestsProvider);
    ref.invalidate(headerInfoProvider);
  }

  Future<void> _onRefresh() async {
    _reload();
    try {
      await Future.wait([
        ref.read(myFriendsProvider.future),
        ref.read(incomingRequestsProvider.future),
      ]);
    } catch (_) {
      // Error state is handled by AsyncValue providers.
    }
  }

  Widget _friendsCard(List<Map<String, dynamic>> friends) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: friends.length,
        separatorBuilder: (context, index) =>
            Divider(height: 1, color: Colors.grey.shade100),
        itemBuilder: (context, index) {
          final friend = friends[index];
          return ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Stack(
              children: [
                Builder(
                  builder: (_) {
                    final avatarUrl = AppHeader.resolveAvatarUrl(
                      friend['avatarPath'] as String?,
                    );
                    if (avatarUrl != null && avatarUrl.isNotEmpty) {
                      return CircleAvatar(
                        backgroundColor: const Color(0xFFF3D5C5),
                        child: ClipOval(
                          child: Image.network(
                            avatarUrl,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Text(
                              friend['avatar'],
                              style: const TextStyle(
                                color: Color(0xFF8B4513),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    return CircleAvatar(
                      backgroundColor: const Color(0xFFF3D5C5),
                      child: Text(
                        friend['avatar'],
                        style: const TextStyle(
                          color: Color(0xFF8B4513),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),
                if (friend['isOnline'])
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    friend['name'],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (friend['streak'] != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBE9E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🔥 ${friend['streak']}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFFC05621),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                friend['status'],
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ),
            trailing: OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FriendProfileScreen(friend: friend),
                  ),
                ).then((_) => _reload());
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(60, 32),
                side: const BorderSide(color: Color(0xFFE2B8A3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Profil',
                style: TextStyle(color: Color(0xFFC05621), fontSize: 12),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _messageCard(String text, {VoidCallback? onRetry}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(myFriendsProvider);
    final pendingCount = ref
        .watch(incomingRequestsProvider)
        .maybeWhen(data: (l) => l.length, orElse: () => 0);

    final total = friendsAsync.maybeWhen(data: (l) => l.length, orElse: () => 0);

    final headerAsync = ref.watch(headerInfoProvider);
    final header = headerAsync.maybeWhen(
          data: (h) => h,
          orElse: () => const HeaderInfo(username: '', streak: 0),
        );
    final showHeaderSkeleton = headerAsync.isLoading && !headerAsync.hasValue;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F2),
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: showHeaderSkeleton
            ? const AppSkeletonScope(child: AppHeaderSkeleton())
            : AppHeader(
                username: header.username,
                streakCount: header.streak,
                avatarPath: header.avatarPath,
                unreadNotificationCount: header.unreadNotificationCount,
                onNotificationTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  );
                  if (mounted) {
                    ref.invalidate(headerInfoProvider);
                  }
                },
              ),
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Cari username...',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFC05621)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddFriendScreen(),
                          ),
                        ).then((_) => _reload());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC05621),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Teman'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FriendRequestsScreen(),
                          ),
                        ).then((_) => _reload());
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(
                        Icons.mail_outline,
                        color: Color(0xFFC05621),
                      ),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Permintaan Baru'),
                            if (pendingCount > 0) ...[
                              const SizedBox(width: 6),
                              _countBadge('$pendingCount'),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Daftar Teman ($total)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Serif',
                ),
              ),
              const SizedBox(height: 12),
              friendsAsync.when(
                loading: () => const ListCardSkeletonList(
                  itemCount: 5,
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                ),
                error: (e, _) => _messageCard(
                  e.toString(),
                  onRetry: () => ref.invalidate(myFriendsProvider),
                ),
                data: (list) {
                  final filtered = list
                      .where(
                        (f) =>
                            _query.isEmpty ||
                            f.name.toLowerCase().contains(_query) ||
                            f.username.toLowerCase().contains(_query),
                      )
                      .map(_toMap)
                      .toList();
                  if (filtered.isEmpty) {
                    return _messageCard(
                      list.isEmpty
                          ? 'Belum ada teman. Tekan Tambah Teman untuk mulai.'
                          : 'Tidak ada teman yang cocok.',
                    );
                  }
                  return _friendsCard(filtered);
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.social),
    );
  }
}

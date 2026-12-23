import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../books/presentation/widgets/book_cover_image.dart';
import '../data/friend_models.dart';
import '../data/friends_service.dart';
import 'friends_providers.dart';

class FriendProfileScreen extends ConsumerStatefulWidget {
  // Data teman yang dikirim dari halaman Daftar Teman
  final Map<String, dynamic> friend;

  const FriendProfileScreen({super.key, required this.friend});

  @override
  ConsumerState<FriendProfileScreen> createState() =>
      _FriendProfileScreenState();
}

class _FriendProfileScreenState extends ConsumerState<FriendProfileScreen> {
  bool _isRemoving = false;

  // Konfirmasi lalu hapus teman lewat API
  Future<void> _confirmRemove(BuildContext context) async {
    if (_isRemoving) return;
    final name = widget.friend['name'] as String;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus teman?'),
        content: Text('$name akan dihapus dari daftar temanmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFC05621)),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isRemoving = true);

    String message;
    var success = false;
    try {
      await ref
          .read(friendsServiceProvider)
          .removeFriend(widget.friend['id'] as String);
      ref.invalidate(myFriendsProvider);
      ref.invalidate(headerInfoProvider);
      ref.invalidate(suggestedUsersProvider);
      message = '$name dihapus dari daftar teman';
      success = true;
    } on FriendsException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      if (mounted) setState(() => _isRemoving = false);
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(this.context);
    final navigator = Navigator.of(this.context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF2B2B2B),
          content: Text(message),
        ),
      );
    if (success) navigator.pop();
  }

  String _compareText(FriendProfile p) {
    final diff = p.totalBooks - p.myBooks;
    if (diff > 0) {
      return 'Kamu terpaut $diff buku di belakang ${p.name}. Waktunya melaju!';
    }
    if (diff < 0) {
      return 'Kamu unggul ${-diff} buku dari ${p.name}. Pertahankan!';
    }
    return 'Jumlah bukumu sama dengan ${p.name}.';
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.friend['id'] as String;
    final profileAsync = ref.watch(friendProfileProvider(id));
    final bool isOnline = widget.friend['isOnline'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F2),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.friend['username'],
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isOnline ? Colors.green : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  isOnline ? 'Aktif membaca' : 'Offline',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.share_outlined, color: Colors.black87), onPressed: () {}),
          IconButton(icon: const Icon(Icons.more_vert, color: Colors.black87), onPressed: () {}),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFFC05621),
        onRefresh: () => ref.refresh(friendProfileProvider(id).future),
        child: profileAsync.when(
          loading: () => const FriendProfileSkeleton(),
          error: (e, _) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.72,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        e.toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => ref.invalidate(friendProfileProvider(id)),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          data: (p) => _buildBody(context, p),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.social),
    );
  }

  Widget _buildBody(BuildContext context, FriendProfile p) {
    final hasStreak = p.currentStreak > 0;
    final total = p.totalBooks + p.myBooks;
    final ratio = total == 0 ? 0.5 : p.totalBooks / total;
    final reading = p.reading.isNotEmpty ? p.reading.first : null;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFC05621), width: 2),
                      ),
                      child: Builder(
                        builder: (_) {
                          final avatarUrl =
                              AppHeader.resolveAvatarUrl(p.avatarPath);
                          final initials = Text(
                            widget.friend['avatar'] ?? '?',
                            style: const TextStyle(
                              fontSize: 32,
                              color: Color(0xFF8B4513),
                              fontWeight: FontWeight.bold,
                            ),
                          );
                          return CircleAvatar(
                            radius: 47,
                            backgroundColor: const Color(0xFFF3D5C5),
                            child: (avatarUrl != null && avatarUrl.isNotEmpty)
                                ? ClipOval(
                                    child: Image.network(
                                      avatarUrl,
                                      width: 94,
                                      height: 94,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => initials,
                                    ),
                                  )
                                : initials,
                          );
                        },
                      ),
                    ),
                    if (hasStreak)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Color(0xFFC05621), shape: BoxShape.circle),
                          child: const Icon(Icons.local_fire_department, color: Colors.white, size: 14),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(p.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(
                  '@${p.username}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFFC05621), fontWeight: FontWeight.w500),
                ),
                if (p.bio != null && p.bio!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    p.bio!.trim(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isRemoving ? null : () => _confirmRemove(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC05621),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: _isRemoving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: Text(
                      _isRemoving ? 'Menghapus...' : 'Teman Membaca',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Streak Membaca', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      hasStreak ? '${p.currentStreak} Hari' : '-',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFC05621)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasStreak
                          ? 'Terpanjang ${p.longestStreak} hari'
                          : 'Belum memiliki streak',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF3EE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.local_fire_department, color: Color(0xFFC05621), size: 28),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.balance, size: 18, color: Colors.black87),
                        SizedBox(width: 8),
                        Text('Komparasi Membaca', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF7F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Text('${p.mutualBooks} Buku Bersama',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        Text('${p.totalBooks} Buku',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFC05621))),
                      ],
                    ),
                    const Text('Total buku', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Kamu', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        Text('${p.myBooks} Buku',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2F4F4F))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: const Color(0xFF2F4F4F),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC05621)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _compareText(p),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.menu_book, size: 18, color: Colors.black87),
                  SizedBox(width: 8),
                  Text('Sedang Dibaca', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
              if (reading != null && reading.pageCount != null)
                Text('Halaman ${reading.currentPage} / ${reading.pageCount}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFC05621), fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          if (reading == null)
            _emptyCard('Belum ada buku yang sedang dibaca.')
          else
            _readingCard(reading),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.star, size: 18, color: Color(0xFFC05621)),
                  SizedBox(width: 8),
                  Text('Rak Buku Favorit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
              Text('${p.favorites.length} buku',
                  style: const TextStyle(fontSize: 12, color: Color(0xFFC05621), fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          if (p.favorites.isEmpty)
            _emptyCard('Belum ada buku favorit.')
          else
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: p.favorites.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _buildBookCard(p.favorites[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
    );
  }

  Widget _readingCard(FriendBook b) {
    final pct = (b.pageCount != null && b.pageCount! > 0)
        ? (b.currentPage / b.pageCount!).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          BookCoverImage(
            imageUrl: b.resolvedCoverUrl,
            width: 60,
            height: 80,
            borderRadius: BorderRadius.circular(8),
            fallbackTitle: b.title,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progres Membaca', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text('${(pct * 100).round()}%',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC05621)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCard(FriendBook b) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: BookCoverImage(
              imageUrl: b.resolvedCoverUrl,
              width: double.infinity,
              borderRadius: BorderRadius.circular(8),
              fallbackTitle: b.title,
            ),
          ),
          const SizedBox(height: 8),
          Text(b.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }
}
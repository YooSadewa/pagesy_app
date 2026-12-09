import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../data/friend_models.dart';
import '../data/friend_repository.dart';

class SocialScreen extends ConsumerStatefulWidget {
  const SocialScreen({super.key});

  @override
  ConsumerState<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends ConsumerState<SocialScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<FriendUser> _friends = [];
  List<FriendRequest> _requests = [];
  List<FriendUser> _suggestions = [];
  List<FriendUser>? _searchResults;

  bool _loading = true;
  bool _searching = false;
  String? _error;

  /// ID user/permintaan yang sedang diproses, untuk menonaktifkan tombolnya.
  final Set<String> _busyIds = {};

  FriendRepository get _repo => ref.read(friendRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.fetchFriends(),
        _repo.fetchIncomingRequests(),
        _repo.fetchSuggestions(),
      ]);
      if (!mounted) return;
      setState(() {
        _friends = results[0] as List<FriendUser>;
        _requests = results[1] as List<FriendRequest>;
        _suggestions = results[2] as List<FriendUser>;
        _loading = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final keyword = value.trim();
    if (keyword.length < 2) {
      setState(() {
        _searchResults = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(keyword));
  }

  Future<void> _search(String keyword) async {
    setState(() => _searching = true);
    try {
      final results = await _repo.searchUsers(keyword);
      if (!mounted || _searchController.text.trim() != keyword) return;
      setState(() => _searchResults = results);
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _guard(String id, Future<void> Function() action) async {
    if (_busyIds.contains(id)) return;
    setState(() => _busyIds.add(id));
    try {
      await action();
    } on AppException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busyIds.remove(id));
    }
  }

  void _sendRequest(FriendUser user) => _guard(user.id, () async {
    await _repo.sendRequest(user.id);
    if (!mounted) return;
    setState(() {
      _suggestions = _suggestions.where((u) => u.id != user.id).toList();
      _searchResults = _searchResults
          ?.map(
            (u) => u.id == user.id
                ? u.copyWith(status: FriendshipStatus.pending)
                : u,
          )
          .toList();
    });
    _showMessage('Permintaan pertemanan dikirim ke ${user.name}');
  });

  void _respond(FriendRequest request, {required bool accept}) =>
      _guard(request.id, () async {
        await _repo.respondRequest(request.id, accept: accept);
        if (!mounted) return;
        setState(() {
          _requests = _requests.where((r) => r.id != request.id).toList();
          if (accept) {
            _friends = [
              ..._friends,
              request.sender.copyWith(status: FriendshipStatus.friends),
            ];
          }
        });
      });

  Future<void> _removeFriend(FriendUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus teman?'),
        content: Text('${user.name} akan dihapus dari daftar temanmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _guard(user.id, () async {
      await _repo.removeFriend(user.id);
      if (!mounted) return;
      setState(() => _friends = _friends.where((u) => u.id != user.id).toList());
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Teman & Komunitas'),
          backgroundColor: AppColors.background,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              const Tab(text: 'Teman'),
              Tab(
                text: _requests.isEmpty
                    ? 'Permintaan'
                    : 'Permintaan (${_requests.length})',
              ),
              const Tab(text: 'Cari'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _MessageView(
                message: _error!,
                actionLabel: 'Coba Lagi',
                onAction: _loadAll,
              )
            : TabBarView(
                children: [
                  _buildFriendsTab(),
                  _buildRequestsTab(),
                  _buildSearchTab(),
                ],
              ),
        bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.social),
      ),
    );
  }

  Widget _buildFriendsTab() {
    if (_friends.isEmpty) {
      return const _MessageView(
        message: 'Belum ada teman.\nCari pengguna di tab "Cari".',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final user in _friends)
            _UserTile(
              user: user,
              trailing: IconButton(
                tooltip: 'Hapus teman',
                icon: const Icon(
                  Icons.person_remove_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: _busyIds.contains(user.id)
                    ? null
                    : () => _removeFriend(user),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRequestsTab() {
    if (_requests.isEmpty) {
      return const _MessageView(message: 'Tidak ada permintaan pertemanan.');
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final request in _requests)
            _UserTile(
              user: request.sender,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: _busyIds.contains(request.id)
                        ? null
                        : () => _respond(request, accept: false),
                    child: const Text(
                      'Tolak',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  _PrimaryChipButton(
                    label: 'Terima',
                    onPressed: _busyIds.contains(request.id)
                        ? null
                        : () => _respond(request, accept: true),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    final results = _searchResults;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari username, nama, atau email',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
        Expanded(
          child: results != null
              ? _buildSearchResults(results)
              : _buildSuggestions(),
        ),
      ],
    );
  }

  Widget _buildSearchResults(List<FriendUser> results) {
    if (results.isEmpty) {
      return const _MessageView(message: 'Pengguna tidak ditemukan.');
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (final user in results)
          _UserTile(user: user, trailing: _statusAction(user)),
      ],
    );
  }

  Widget _buildSuggestions() {
    if (_suggestions.isEmpty) {
      return const _MessageView(
        message: 'Ketik minimal 2 huruf untuk mencari pengguna.',
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'SARAN TEMAN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        for (final user in _suggestions)
          _UserTile(
            user: user,
            subtitle: user.mutualCount > 0
                ? '${user.mutualCount} teman yang sama'
                : null,
            trailing: _statusAction(user),
          ),
      ],
    );
  }

  Widget _statusAction(FriendUser user) => switch (user.status) {
    FriendshipStatus.none => _PrimaryChipButton(
      label: 'Tambah',
      onPressed: _busyIds.contains(user.id) ? null : () => _sendRequest(user),
    ),
    FriendshipStatus.pending => const _StatusLabel('Menunggu'),
    FriendshipStatus.incoming => const _StatusLabel('Cek Permintaan'),
    FriendshipStatus.friends => const _StatusLabel('Berteman'),
  };
}

class _UserTile extends StatelessWidget {
  final FriendUser user;
  final String? subtitle;
  final Widget trailing;

  const _UserTile({required this.user, required this.trailing, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final initial = user.name.isEmpty ? '?' : user.name[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.tagOrangeBg,
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle ?? '@${user.username}',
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
          trailing,
        ],
      ),
    );
  }
}

class _PrimaryChipButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _PrimaryChipButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final String text;

  const _StatusLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageView({required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

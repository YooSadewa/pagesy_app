import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';
import '../data/friend_models.dart';
import '../data/friends_service.dart';
import 'friends_providers.dart';

enum _RowStatus { none, pending, friends }

class AddFriendScreen extends ConsumerStatefulWidget {
  final String inviteLink;
  final VoidCallback? onShare;

  const AddFriendScreen({
    super.key,
    this.inviteLink = 'https://pagesy.app/invite/bima_sakti',
    this.onShare,
  });

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  static const Color _avatarBg = Color(0xFFF0E8DC);
  static const Color _peach = Color(0xFFEED5C7);

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  // kata kunci yang sudah "mengendap" (dikirim ke API)
  String _query = '';

  // id pengguna yang barusan dikirimi permintaan dari layar ini
  final Set<String> _sent = {};
  // id pengguna yang permintaannya sedang dikirim
  final Set<String> _busy = {};

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {}); // untuk tombol hapus di kolom pencarian
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  String _initials(String name) {
    final list =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (list.isEmpty) return '?';
    if (list.length == 1) return list.first[0].toUpperCase();
    return (list.first[0] + list[1][0]).toUpperCase();
  }

  _RowStatus _statusOf(FriendCandidate c) {
    if (c.friendshipStatus == 'friends') return _RowStatus.friends;
    if (_sent.contains(c.id) ||
        c.friendshipStatus == 'pending' ||
        c.friendshipStatus == 'incoming') {
      return _RowStatus.pending;
    }
    return _RowStatus.none;
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          content: Text(message),
        ),
      );
  }

  Future<void> _add(FriendCandidate c) async {
    if (_busy.contains(c.id)) return;
    setState(() => _busy.add(c.id));

    String message;
    try {
      await ref.read(friendsServiceProvider).sendRequest(c.id);
      _sent.add(c.id);
      message = 'Permintaan dikirim ke ${c.name}';
    } on FriendsException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Terjadi kesalahan. Coba lagi.';
    }

    if (!mounted) return;
    setState(() => _busy.remove(c.id));
    _snack(message);
  }

  Future<void> _share() async {
    if (widget.onShare != null) {
      widget.onShare!();
      return;
    }
    await Clipboard.setData(ClipboardData(text: widget.inviteLink));
    if (!mounted) return;
    _snack('Tautan undangan disalin');
  }

  @override
  Widget build(BuildContext context) {
    final searching = _query.length >= 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: _buildHeader(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchField(),
                    const SizedBox(height: 16),
                    _buildInviteCard(),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 10),
                      child: Text(
                          searching ? 'Hasil Pencarian' : 'Mungkin kamu kenal',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontFamily: 'Serif',
                        ),
                      ),
                    ),
                    if (!searching)
                      ref.watch(suggestedUsersProvider).when(
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            error: (e, _) => _buildHint(),
                            data: (items) => items.isEmpty
                                ? _buildHint()
                                : _buildSuggestionList(items),
                          )
                    else
                      ref.watch(searchUsersProvider(_query)).when(
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            error: (e, _) => _buildError(e.toString()),
                            data: (items) => items.isEmpty
                                ? _buildEmptyState()
                                : _buildList(items),
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentTab: MainTab.social),
    );
  }

  // Header polos
  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Tambah Teman',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: _searchController,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Cari username...',
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                onPressed: _clearSearch,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textMuted,
                tooltip: 'Hapus',
              ),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary, 1.5),
      ),
    );
  }

  Widget _buildInviteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.tagOrangeBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _peach),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.link_rounded, size: 20, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Undang lewat tautan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Bagikan tautan untuk langsung berteman di Pagesy.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _share,
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text(
                'Bagikan',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<FriendCandidate> items) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            _buildRow(items[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(FriendCandidate item) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _avatarBg,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(item.name),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontFamily: 'Serif',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '@${item.username}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _buildStatus(item),
        ],
      ),
    );
  }

  Widget _buildStatus(FriendCandidate item) {
    switch (_statusOf(item)) {
      case _RowStatus.none:
        final busy = _busy.contains(item.id);
        return ElevatedButton(
          onPressed: busy ? null : () => _add(item),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: busy
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Tambah',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
        );
      case _RowStatus.pending:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.schedule_rounded,
                  size: 14, color: AppColors.textSecondary),
              SizedBox(width: 5),
              Text(
                'Menunggu',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      case _RowStatus.friends:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
            SizedBox(width: 4),
            Text(
              'Berteman',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        );
    }
  }

    Widget _buildSuggestionList(List<FriendSuggestion> items) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            _buildSuggestionRow(items[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildSuggestionRow(FriendSuggestion s) {
    final candidate = FriendCandidate(
      id: s.id,
      name: s.name,
      username: s.username,
      friendshipStatus: 'none',
    );
    final subtitle = s.mutualCount > 0
        ? '@${s.username} · ${s.mutualCount} teman sama'
        : '@${s.username}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _avatarBg,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(s.name),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontFamily: 'Serif',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _buildStatus(candidate),
        ],
      ),
    );
  }
  
  Widget _buildHint() {
    return _messageCard(
      icon: Icons.person_search_outlined,
      title: 'Cari pengguna Pagesy',
      subtitle:
          'Ketik minimal 2 huruf username atau nama.',
    );
  }

  Widget _buildEmptyState() {
    return _messageCard(
      icon: Icons.search_off_rounded,
      title: 'Pengguna tidak ditemukan',
      subtitle: 'Coba username atau email lain, atau undang lewat tautan.',
    );
  }

  Widget _buildError(String message) {
    return _messageCard(
      icon: Icons.error_outline_rounded,
      title: 'Gagal mencari',
      subtitle: message,
      onRetry: () => ref.invalidate(searchUsersProvider(_query)),
    );
  }

  Widget _messageCard({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    );
  }
}
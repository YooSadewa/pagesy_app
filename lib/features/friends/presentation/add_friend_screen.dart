import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/app_bottom_nav_bar.dart';

enum SuggestionStatus { none, pending, friends }

class FriendSuggestion {
  final String id;
  final String name;
  final String subtitle;
  final SuggestionStatus status;

  const FriendSuggestion({
    required this.id,
    required this.name,
    required this.subtitle,
    this.status = SuggestionStatus.none,
  });

  FriendSuggestion copyWith({SuggestionStatus? status}) => FriendSuggestion(
        id: id,
        name: name,
        subtitle: subtitle,
        status: status ?? this.status,
      );
}

class AddFriendScreen extends StatefulWidget {
  final List<FriendSuggestion>? suggestions;
  final String inviteLink;

  final VoidCallback? onShare;
  final ValueChanged<FriendSuggestion>? onAdd;

  const AddFriendScreen({
    super.key,
    this.suggestions,
    this.inviteLink = 'https://pagesy.app/invite/bima_sakti',
    this.onShare,
    this.onAdd,
  });

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  static const Color _avatarBg = Color(0xFFF0E8DC);
  static const Color _peach = Color(0xFFEED5C7);

  static const List<FriendSuggestion> _sampleSuggestions = [
    FriendSuggestion(
      id: '1',
      name: 'Dian Sastro',
      subtitle: 'Sedang baca Laut Bercerita',
    ),
    FriendSuggestion(
      id: '2',
      name: 'Farhan Kusuma',
      subtitle: '4 teman sama',
      status: SuggestionStatus.pending,
    ),
    FriendSuggestion(
      id: '3',
      name: 'Nadia Utami',
      subtitle: 'Sedang baca Gadis Kretek',
      status: SuggestionStatus.friends,
    ),
    FriendSuggestion(
      id: '4',
      name: 'Ahmad Luqman',
      subtitle: '2 teman sama',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  late List<FriendSuggestion> _items;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.suggestions ?? _sampleSuggestions);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FriendSuggestion> get _visible {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _items;
    return _items.where((s) => s.name.toLowerCase().contains(query)).toList();
  }

  String _initials(String name) {
    final list =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (list.isEmpty) return '?';
    if (list.length == 1) return list.first[0].toUpperCase();
    return (list.first[0] + list[1][0]).toUpperCase();
  }

  void _add(FriendSuggestion suggestion) {
    widget.onAdd?.call(suggestion);
    setState(() {
      final index = _items.indexWhere((s) => s.id == suggestion.id);
      if (index != -1) {
        _items[index] = suggestion.copyWith(status: SuggestionStatus.pending);
      }
    });
  }

  Future<void> _share() async {
    if (widget.onShare != null) {
      widget.onShare!();
      return;
    }
    await Clipboard.setData(ClipboardData(text: widget.inviteLink));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          content: Text('Tautan undangan disalin'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final results = _visible;
    final searching = _searchController.text.trim().isNotEmpty;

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
                  if (results.isEmpty)
                    _buildEmptyState()
                  else
                    _buildList(results),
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
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Cari username atau email...',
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
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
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

  Widget _buildList(List<FriendSuggestion> items) {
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

  Widget _buildRow(FriendSuggestion item) {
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
                  item.subtitle,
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

  Widget _buildStatus(FriendSuggestion item) {
    switch (item.status) {
      case SuggestionStatus.none:
        return ElevatedButton(
          onPressed: () => _add(item),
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
          child: const Text(
            'Tambah',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        );
      case SuggestionStatus.pending:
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
      case SuggestionStatus.friends:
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

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 44, color: AppColors.textMuted),
          SizedBox(height: 12),
          Text(
            'Pengguna tidak ditemukan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Coba username atau email lain, atau undang lewat tautan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
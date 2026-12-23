import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../data/reading_session_models.dart';
import '../data/reading_session_repository.dart';

class ReadingHistoryScreen extends ConsumerStatefulWidget {
  final String? bookId;
  final String? bookTitle;

  const ReadingHistoryScreen({super.key, this.bookId, this.bookTitle});

  @override
  ConsumerState<ReadingHistoryScreen> createState() =>
      _ReadingHistoryScreenState();
}

class _ReadingHistoryScreenState extends ConsumerState<ReadingHistoryScreen> {
  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final List<ReadingSession> _sessions = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _includeAnomalies = true;
  String? _error;
  int _page = 1;
  bool _hasMore = false;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _load(refresh: true);
  }

  Future<void> _load({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    try {
      final nextPage = refresh ? 1 : _page + 1;
      final res = await ref
          .read(readingSessionRepositoryProvider)
          .fetchHistory(
            bookId: widget.bookId,
            includeAnomalies: _includeAnomalies,
            page: nextPage,
          );

      if (!mounted) return;
      setState(() {
        if (refresh) {
          _sessions
            ..clear()
            ..addAll(res.items);
        } else {
          _sessions.addAll(res.items);
        }
        _page = res.paginatorInfo.currentPage;
        _hasMore = res.paginatorInfo.hasMorePages;
        _total = res.paginatorInfo.total;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Gagal memuat riwayat sesi membaca.';
      });
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final month = _monthNames[(local.month - 1).clamp(0, 11)];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} $month ${local.year} • $hh:$mm';
  }

  String _formatDuration(int seconds) {
    if (seconds < 60) return '$seconds dtk';
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes mnt';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    return rem == 0 ? '$hours jam' : '$hours jam $rem mnt';
  }

  String _anomalyDescription(String? reason) {
    return switch (reason) {
      'DURATION_TOO_SHORT' =>
        'Durasi terlalu singkat untuk dihitung ke statistik.',
      'DURATION_EXCEEDED_LIMIT' =>
        'Durasi melebihi batas wajar dalam satu sesi.',
      'UNREALISTIC_READING_SPEED' =>
        'Kecepatan baca terdeteksi terlalu tinggi dibanding kewajaran.',
      _ => 'Sesi ini ditandai sebagai anomali dan dikecualikan dari statistik.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          widget.bookTitle != null
              ? 'Riwayat: ${widget.bookTitle}'
              : 'Riwayat Sesi Membaca',
          style: const TextStyle(
            fontFamily: 'Serif',
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        children: [
          _buildFilterChip(
            label: 'Semua Sesi',
            selected: _includeAnomalies,
            onTap: () {
              if (_includeAnomalies) return;
              setState(() => _includeAnomalies = true);
              _load(refresh: true);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Sesi Valid Saja',
            selected: !_includeAnomalies,
            onTap: () {
              if (!_includeAnomalies) return;
              setState(() => _includeAnomalies = false);
              _load(refresh: true);
            },
          ),
          const Spacer(),
          if (!_loading)
            Text(
              '$_total sesi',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const ListCardSkeletonList(
        itemCount: 5,
        withAvatar: false,
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
      );
    }

    if (_error != null && _sessions.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _load(refresh: true),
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
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _load(refresh: true),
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
      );
    }

    if (_sessions.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _load(refresh: true),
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
                    const Icon(
                      Icons.history_toggle_off_rounded,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _includeAnomalies
                          ? 'Belum ada riwayat sesi membaca yang selesai.'
                          : 'Belum ada sesi membaca yang valid.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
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
      onRefresh: () => _load(refresh: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _sessions.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= _sessions.length) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _loadingMore
                    ? const ListCardSkeletonList(
                        itemCount: 1,
                        withAvatar: false,
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                      )
                    : OutlinedButton(
                        onPressed: () => _load(),
                        child: const Text('Muat Lebih Banyak'),
                      ),
              ),
            );
          }

          return _buildSessionCard(_sessions[index]);
        },
      ),
    );
  }

  Widget _buildSessionCard(ReadingSession s) {
    final endPage = s.endPage ?? s.startPage;
    final hasCover = s.coverUrl != null && s.coverUrl!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: s.isExcludedStats
              ? const Color(0xFFE5B5A4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 44,
                  height: 62,
                  color: const Color(0xFFE8E3DD),
                  child: hasCover
                      ? Image.network(
                          s.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.textSecondary,
                            size: 22,
                          ),
                        )
                      : const Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.textSecondary,
                          size: 22,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.bookTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (s.bookAuthor.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        s.bookAuthor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(s.startTime),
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildMetricPill(
                Icons.timer_outlined,
                _formatDuration(s.elapsedSeconds),
              ),
              _buildMetricPill(
                Icons.menu_book_outlined,
                'Hal ${s.startPage} → $endPage (+${s.pagesRead} hal)',
              ),
              if (s.pagesRead > 0)
                _buildMetricPill(
                  Icons.speed_rounded,
                  '${s.minutesPerPage.toStringAsFixed(1)} mnt/hal',
                ),
            ],
          ),
          if (s.isExcludedStats) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Anomali • ${_anomalyDescription(s.anomalyReason)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

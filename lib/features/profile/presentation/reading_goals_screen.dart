import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../data/reading_goal_model.dart';
import '../data/reading_goal_repository.dart';

class ReadingGoalsScreen extends ConsumerStatefulWidget {
  const ReadingGoalsScreen({super.key});

  @override
  ConsumerState<ReadingGoalsScreen> createState() => _ReadingGoalsScreenState();
}

class _ReadingGoalsScreenState extends ConsumerState<ReadingGoalsScreen> {
  ReadingGoalPeriod? _selectedPeriod; // null = Semua
  final Set<String> _busyGoalIds = {};

  String _fmtDate(DateTime dt) {
    const months = [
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
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  ({String label, Color bg, Color fg}) _statusBadge(ReadingGoalModel g) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(g.endDate.year, g.endDate.month, g.endDate.day);

    if (g.isActive) {
      return (
        label: 'Aktif di Profil',
        bg: AppColors.tagOrangeBg,
        fg: AppColors.primary,
      );
    }
    if (g.currentValue >= g.targetValue) {
      return (
        label: 'Tercapai',
        bg: AppColors.streakGreenBg,
        fg: AppColors.streakGreen,
      );
    }
    if (end.isBefore(today)) {
      return (
        label: 'Riwayat · Selesai',
        bg: const Color(0xFFE8E2DC),
        fg: AppColors.textSecondary,
      );
    }
    return (
      label: 'Nonaktif',
      bg: const Color(0xFFE8E2DC),
      fg: AppColors.textSecondary,
    );
  }

  Future<void> _openFormSheet({ReadingGoalModel? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReadingGoalFormSheet(existing: existing),
    );
  }

  Future<void> _confirmDelete(ReadingGoalModel goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus target baca?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Target "${goal.title}" akan dihapus permanen. Riwayat sesi membaca dan buku selesai tidak ikut terhapus.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
              'Hapus',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (_busyGoalIds.contains(goal.id)) return;
    setState(() => _busyGoalIds.add(goal.id));

    try {
      await ref.read(readingGoalControllerProvider).deleteGoal(goal.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Target baca berhasil dihapus.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus target: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyGoalIds.remove(goal.id));
    }
  }

  Future<void> _toggleActive(ReadingGoalModel goal, bool value) async {
    if (_busyGoalIds.contains(goal.id)) return;
    setState(() => _busyGoalIds.add(goal.id));
    try {
      await ref
          .read(readingGoalControllerProvider)
          .updateGoal(id: goal.id, isActive: value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memperbarui status: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyGoalIds.remove(goal.id));
    }
  }

  Widget _buildPeriodChip(String label, ReadingGoalPeriod? period) {
    final selected = _selectedPeriod == period;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedPeriod = period),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
    );
  }

  Widget _buildGoalCard(ReadingGoalModel g) {
    final progress = (g.progressPercent / 100.0).clamp(0.0, 1.0);
    final status = _statusBadge(g);
    final isBusy = _busyGoalIds.contains(g.id);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: g.isActive ? AppColors.primary : AppColors.border,
          width: g.isActive ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${g.periodType.label} · ${g.metricType.label}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: status.bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: status.fg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: g.isActive,
                activeTrackColor: AppColors.primary,
                onChanged: isBusy ? null : (v) => _toggleActive(g, v),
              ),
              IconButton(
                tooltip: 'Edit Target',
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                onPressed: isBusy ? null : () => _openFormSheet(existing: g),
              ),
              IconButton(
                tooltip: 'Hapus Target',
                icon: isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.redAccent,
                        ),
                      )
                    : const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                onPressed: isBusy ? null : () => _confirmDelete(g),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            g.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              fontFamily: 'Serif',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_fmtDate(g.startDate)} – ${_fmtDate(g.endDate)}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${g.currentValue} / ${g.targetValue} ${g.metricType.label}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${g.progressPercent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE8E2DC),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(readingGoalsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text(
          'Target Baca',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontFamily: 'Serif',
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _openFormSheet(),
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              label: const Text(
                'Tambah',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: goalsAsync.when(
        loading: () => const FormSectionSkeleton(),
        error: (err, _) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.refresh(readingGoalsProvider.future),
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
                        'Gagal memuat target baca: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(readingGoalsProvider),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        data: (goals) {
          if (goals.isEmpty) {
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => ref.refresh(readingGoalsProvider.future),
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
                            Icons.flag_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada target baca',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Buat target jumlah buku, halaman, atau menit membaca untuk memantau progresmu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _openFormSheet(),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Buat Target Pertama'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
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

          final activeGoals = goals.where((g) => g.isActive).toList();
          final filteredHistory = goals.where((g) {
            if (_selectedPeriod != null && g.periodType != _selectedPeriod) {
              return false;
            }
            return true;
          }).toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(readingGoalsProvider);
              await ref.read(readingGoalsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (activeGoals.isNotEmpty) ...[
                  const Text(
                    'TARGET UTAMA AKTIF',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...activeGoals.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildGoalCard(g),
                    ),
                  ),
                ],
                const Text(
                  'SEMUA & RIWAYAT PERIODE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPeriodChip('Semua (${goals.length})', null),
                      const SizedBox(width: 8),
                      _buildPeriodChip(
                        'Tahunan (${goals.where((g) => g.periodType == ReadingGoalPeriod.yearly).length})',
                        ReadingGoalPeriod.yearly,
                      ),
                      const SizedBox(width: 8),
                      _buildPeriodChip(
                        'Bulanan (${goals.where((g) => g.periodType == ReadingGoalPeriod.monthly).length})',
                        ReadingGoalPeriod.monthly,
                      ),
                      const SizedBox(width: 8),
                      _buildPeriodChip(
                        'Kustom (${goals.where((g) => g.periodType == ReadingGoalPeriod.custom).length})',
                        ReadingGoalPeriod.custom,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredHistory.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Tidak ada target pada periode ini.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...filteredHistory.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildGoalCard(g),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ReadingGoalFormSheet extends ConsumerStatefulWidget {
  const _ReadingGoalFormSheet({this.existing});
  final ReadingGoalModel? existing;

  @override
  ConsumerState<_ReadingGoalFormSheet> createState() =>
      _ReadingGoalFormSheetState();
}

class _ReadingGoalFormSheetState extends ConsumerState<_ReadingGoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _targetCtrl;
  late ReadingGoalMetric _metric;
  late ReadingGoalPeriod _period;
  late DateTime _startDate;
  late DateTime _endDate;
  late bool _isActive;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _titleCtrl = TextEditingController(
      text: e?.title ?? 'Target Baca ${now.year}',
    );
    _targetCtrl = TextEditingController(text: '${e?.targetValue ?? 12}');
    _metric = e?.metricType ?? ReadingGoalMetric.books;
    _period = e?.periodType ?? ReadingGoalPeriod.yearly;
    _startDate = e?.startDate ?? DateTime(now.year, 1, 1);
    _endDate = e?.endDate ?? DateTime(now.year, 12, 31);
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  void _applyPeriodPreset(ReadingGoalPeriod period) {
    final now = DateTime.now();
    setState(() {
      _period = period;
      if (period == ReadingGoalPeriod.yearly) {
        _startDate = DateTime(now.year, 1, 1);
        _endDate = DateTime(now.year, 12, 31);
      } else if (period == ReadingGoalPeriod.monthly) {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
      }
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  String _fmtInputDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal selesai tidak boleh sebelum tanggal mulai.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final controller = ref.read(readingGoalControllerProvider);
    final targetVal = int.parse(_targetCtrl.text.trim());

    try {
      if (widget.existing == null) {
        await controller.createGoal(
          title: _titleCtrl.text.trim(),
          metricType: _metric,
          periodType: _period,
          targetValue: targetVal,
          startDate: _startDate,
          endDate: _endDate,
          isActive: _isActive,
        );
      } else {
        await controller.updateGoal(
          id: widget.existing!.id,
          title: _titleCtrl.text.trim(),
          metricType: _metric,
          periodType: _period,
          targetValue: targetVal,
          startDate: _startDate,
          endDate: _endDate,
          isActive: _isActive,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existing == null
                ? 'Target baca berhasil ditambahkan.'
                : 'Target baca berhasil diperbarui.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan target: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _dailyMinutesHelperText() {
    if (_metric != ReadingGoalMetric.minutes) return null;
    final parsed = int.tryParse(_targetCtrl.text.trim());
    if (parsed == null || parsed < 1) return null;
    final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final end = DateTime(_endDate.year, _endDate.month, _endDate.day);
    final days = (end.difference(start).inDays + 1).clamp(1, 36600);
    final daily = (parsed / days).round().clamp(1, 999999);
    return 'Setara target harian ±$daily menit/hari di grafik profil';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null
                    ? 'Tambah Target Baca'
                    : 'Edit Target Baca',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFamily: 'Serif',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                enabled: !_submitting,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Nama Target',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama target wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ReadingGoalMetric>(
                      initialValue: _metric,
                      decoration: const InputDecoration(
                        labelText: 'Metrik',
                        border: OutlineInputBorder(),
                      ),
                      items: ReadingGoalMetric.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) {
                              if (v != null) setState(() => _metric = v);
                            },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<ReadingGoalPeriod>(
                      initialValue: _period,
                      decoration: const InputDecoration(
                        labelText: 'Periode',
                        border: OutlineInputBorder(),
                      ),
                      items: ReadingGoalPeriod.values
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.label),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) {
                              if (v != null) _applyPeriodPreset(v);
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetCtrl,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Nilai Target (${_metric.label})',
                  helperText: _dailyMinutesHelperText(),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v ?? '');
                  if (parsed == null || parsed < 1) {
                    return 'Masukkan angka minimal 1';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => _pickDate(isStart: true),
                      icon: const Icon(Icons.date_range, size: 16),
                      label: Text('Mulai: ${_fmtInputDate(_startDate)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => _pickDate(isStart: false),
                      icon: const Icon(Icons.event_available, size: 16),
                      label: Text('Selesai: ${_fmtInputDate(_endDate)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan target ini di Profil'),
                value: _isActive,
                activeTrackColor: AppColors.primary,
                onChanged: _submitting
                    ? null
                    : (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Simpan Target',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

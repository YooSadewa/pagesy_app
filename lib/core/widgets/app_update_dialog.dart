import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../services/app_update_service.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;
  final AppUpdateService service;

  const AppUpdateDialog({
    super.key,
    required this.info,
    required this.service,
  });

  static Future<void> show(
    BuildContext context, {
    required AppUpdateInfo info,
    required AppUpdateService service,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !info.forceUpdate,
      builder: (_) => AppUpdateDialog(info: info, service: service),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  CancelToken? _cancelToken;
  bool _downloading = false;
  bool _permissionRequired = false;
  double _progress = 0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedFilePath;
  String? _errorMessage;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _startUpdate() async {
    final apkUrl = widget.info.apkUrl;
    if (apkUrl == null || apkUrl.isEmpty || _downloading) return;

    if (_permissionRequired && _downloadedFilePath != null) {
      setState(() {
        _errorMessage = null;
      });
      try {
        final outcome = await widget.service.installLocalApk(
          _downloadedFilePath!,
          fallbackUrl: apkUrl,
        );
        if (!mounted) return;
        if (outcome == ApkInstallOutcome.permissionRequired) {
          setState(() {
            _permissionRequired = true;
          });
          return;
        }
        if (!widget.info.forceUpdate && mounted) {
          Navigator.of(context).pop();
        }
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Gagal membuka installer APK. Coba unduh lewat browser.';
        });
      }
      return;
    }

    final token = CancelToken();
    setState(() {
      _cancelToken = token;
      _downloading = true;
      _permissionRequired = false;
      _progress = 0;
      _receivedBytes = 0;
      _totalBytes = 0;
      _errorMessage = null;
    });

    try {
      final res = await widget.service.downloadAndInstallApk(
        apkUrl,
        cancelToken: token,
        onProgress: (progress, received, total) {
          if (!mounted) return;
          setState(() {
            _progress = progress;
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );

      if (!mounted) return;

      if (res.outcome == ApkInstallOutcome.permissionRequired) {
        setState(() {
          _downloading = false;
          _permissionRequired = true;
          _downloadedFilePath = res.localFilePath;
        });
        return;
      }

      setState(() => _downloading = false);
      if (!widget.info.forceUpdate) {
        Navigator.of(context).pop();
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (CancelToken.isCancel(e)) {
        setState(() {
          _downloading = false;
          _errorMessage = null;
        });
        return;
      }
      setState(() {
        _downloading = false;
        _errorMessage =
            'Gagal mengunduh APK. Periksa koneksi atau buka lewat browser.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _errorMessage = 'Terjadi kesalahan saat mengunduh pembaruan.';
      });
    }
  }

  Future<void> _dismiss() async {
    if (widget.info.forceUpdate) return;
    _cancelToken?.cancel();
    if (widget.info.latestVersion != null) {
      await widget.service.dismissVersion(widget.info.latestVersion!);
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openBrowserFallback() async {
    final apkUrl = widget.info.apkUrl;
    if (apkUrl == null) return;
    await widget.service.openInBrowser(apkUrl);
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final targetVersion = info.latestVersion ?? info.minVersion;

    return PopScope(
      canPop: !info.forceUpdate && !_downloading,
      child: AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: AppColors.tagOrangeBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  size: 32,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                info.forceUpdate
                    ? 'Pembaruan Wajib Tersedia'
                    : 'Pembaruan Aplikasi Tersedia',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Serif',
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'v${info.currentVersion} → v$targetVersion',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (info.releaseNotes != null && info.releaseNotes!.isNotEmpty)
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 140),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      info.releaseNotes!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  info.forceUpdate
                      ? 'Versi aplikasi kamu sudah tidak didukung. Perbarui ke v$targetVersion untuk melanjutkan.'
                      : 'Versi terbaru Pagesy v$targetVersion siap diunduh dan dipasang.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              if (_downloading) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _totalBytes > 0 ? _progress : null,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE8E2DC),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _totalBytes > 0
                      ? 'Mengunduh ${_formatBytes(_receivedBytes)} / ${_formatBytes(_totalBytes)} (${(_progress * 100).round()}%)'
                      : 'Menyiapkan unduhan APK...',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (_permissionRequired) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Text(
                    'Aktifkan izin "Izinkan dari sumber ini" pada pengaturan Android yang terbuka, lalu tekan "Pasang Sekarang".',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFB3261E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: _openBrowserFallback,
                  child: const Text(
                    'Unduh lewat Browser',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _downloading ? null : _startUpdate,
                  icon: Icon(
                    _permissionRequired
                        ? Icons.install_mobile_rounded
                        : Icons.download_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _downloading
                        ? 'Mengunduh...'
                        : (_permissionRequired
                              ? 'Pasang Sekarang'
                              : 'Update Sekarang'),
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
              if (!info.forceUpdate) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _dismiss,
                    child: Text(
                      _downloading ? 'Batalkan Unduhan' : 'Nanti',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

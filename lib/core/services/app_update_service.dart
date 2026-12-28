import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../network/graphql_client.dart';

enum ApkInstallOutcome {
  started,
  permissionRequired,
  openedInBrowser,
}

class AppUpdateInfo {
  final String currentVersion;
  final String? latestVersion;
  final String minVersion;
  final String? apkUrl;
  final String? releaseNotes;
  final String? publishedAt;
  final bool updateAvailable;
  final bool forceUpdate;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.minVersion,
    required this.apkUrl,
    this.releaseNotes,
    this.publishedAt,
    required this.updateAvailable,
    required this.forceUpdate,
  });

  bool get hasDownloadUrl => apkUrl != null && apkUrl!.trim().isNotEmpty;
}

class AppUpdateDownloadResult {
  final ApkInstallOutcome outcome;
  final String? localFilePath;

  const AppUpdateDownloadResult({
    required this.outcome,
    this.localFilePath,
  });
}

class AppUpdateService {
  AppUpdateService(this._client, {Dio? downloadDio})
      : _downloadDio = downloadDio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 5),
                followRedirects: true,
                maxRedirects: 5,
              ),
            );

  static const MethodChannel _channel = MethodChannel(
    'com.pbltrpl314.pagesy/app_update',
  );
  static const String _dismissedVersionKey = 'dismissed_app_update_version';

  static const String _appVersionInfoQuery = r'''
    query AppVersionInfo($currentVersion: String) {
      appVersionInfo(currentVersion: $currentVersion) {
        latestVersion
        minVersion
        apkUrl
        releaseNotes
        publishedAt
        updateAvailable
        forceUpdate
      }
    }
  ''';

  final GraphQLClient _client;
  final Dio _downloadDio;

  Future<String> getInstalledVersion() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'getAppVersion',
        );
        final name = raw?['versionName']?.toString().trim();
        if (name != null && name.isNotEmpty) {
          return normalizeVersion(name);
        }
      } catch (_) {}
    }
    return normalizeVersion(AppConstants.appVersion);
  }

  static String normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.isEmpty) return '1.0.0';
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    v = v.split('+').first.split('-').first.trim();
    final parts = v.split('.');
    if (parts.isEmpty) return '1.0.0';
    final normalized = <int>[];
    for (var i = 0; i < 3; i++) {
      final segment = i < parts.length ? int.tryParse(parts[i]) ?? 0 : 0;
      normalized.add(segment);
    }
    return normalized.join('.');
  }

  /// Mengembalikan < 0 jika [a] < [b], 0 jika sama, > 0 jika [a] > [b].
  static int compareVersions(String a, String b) {
    final pa = normalizeVersion(a).split('.').map(int.parse).toList();
    final pb = normalizeVersion(b).split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }

  Future<AppUpdateInfo?> checkForUpdate({bool respectDismissed = true}) async {
    final currentVersion = await getInstalledVersion();

    final result = await _client.query(
      QueryOptions(
        document: gql(_appVersionInfoQuery),
        variables: {'currentVersion': currentVersion},
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    if (result.hasException || result.data == null) {
      return null;
    }

    final raw = result.data?['appVersionInfo'];
    if (raw is! Map) return null;
    final data = Map<String, dynamic>.from(raw);

    final latestRaw = data['latestVersion']?.toString().trim();
    final latestVersion = (latestRaw != null && latestRaw.isNotEmpty)
        ? normalizeVersion(latestRaw)
        : null;
    final minVersion = normalizeVersion(
      data['minVersion']?.toString() ?? '1.0.0',
    );
    final apkUrl = data['apkUrl']?.toString().trim();
    final releaseNotes = data['releaseNotes']?.toString().trim();
    final publishedAt = data['publishedAt']?.toString().trim();

    final hasApk = apkUrl != null && apkUrl.isNotEmpty;
    final belowMin = compareVersions(currentVersion, minVersion) < 0;
    final newerAvailable = latestVersion != null &&
        hasApk &&
        compareVersions(currentVersion, latestVersion) < 0;

    final forceUpdate = (data['forceUpdate'] == true) || belowMin;
    final updateAvailable =
        (data['updateAvailable'] == true) || newerAvailable || (forceUpdate && hasApk);

    final info = AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      minVersion: minVersion,
      apkUrl: hasApk ? apkUrl : null,
      releaseNotes: (releaseNotes != null && releaseNotes.isNotEmpty)
          ? releaseNotes
          : null,
      publishedAt: publishedAt,
      updateAvailable: updateAvailable && hasApk,
      forceUpdate: forceUpdate && hasApk,
    );

    if (!info.updateAvailable) return info;

    if (respectDismissed && !info.forceUpdate && info.latestVersion != null) {
      final dismissed = await isVersionDismissed(info.latestVersion!);
      if (dismissed) return null;
    }

    return info;
  }

  Future<bool> isVersionDismissed(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_dismissedVersionKey) == normalizeVersion(version);
    } catch (_) {
      return false;
    }
  }

  Future<void> dismissVersion(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dismissedVersionKey, normalizeVersion(version));
    } catch (_) {}
  }

  Future<AppUpdateDownloadResult> downloadAndInstallApk(
    String apkUrl, {
    required void Function(double progress, int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      await openInBrowser(apkUrl);
      return const AppUpdateDownloadResult(
        outcome: ApkInstallOutcome.openedInBrowser,
      );
    }

    String dirPath;
    try {
      final nativeDir = await _channel.invokeMethod<String>(
        'getApkDownloadDir',
      );
      dirPath = (nativeDir != null && nativeDir.isNotEmpty)
          ? nativeDir
          : '${Directory.systemTemp.path}/updates';
    } catch (_) {
      dirPath = '${Directory.systemTemp.path}/updates';
    }

    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Bersihkan file APK update sebelumnya agar cache tidak menumpuk.
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    final filePath = '${dir.path}/pagesy-update.apk';
    await _downloadDio.download(
      apkUrl,
      filePath,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        onProgress(progress, received, total);
      },
    );

    final outcome = await installLocalApk(filePath, fallbackUrl: apkUrl);
    return AppUpdateDownloadResult(
      outcome: outcome,
      localFilePath: filePath,
    );
  }

  Future<ApkInstallOutcome> installLocalApk(
    String filePath, {
    String? fallbackUrl,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      if (fallbackUrl != null) {
        await openInBrowser(fallbackUrl);
      }
      return ApkInstallOutcome.openedInBrowser;
    }

    try {
      final status = await _channel.invokeMethod<String>('installApk', {
        'path': filePath,
      });
      if (status == 'permission_required') {
        return ApkInstallOutcome.permissionRequired;
      }
      return ApkInstallOutcome.started;
    } catch (_) {
      if (fallbackUrl != null) {
        await openInBrowser(fallbackUrl);
        return ApkInstallOutcome.openedInBrowser;
      }
      rethrow;
    }
  }

  Future<bool> openInBrowser(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService(ref.read(graphQLClientProvider).value);
});

final appStartupUpdateCheckEnabledProvider = Provider<bool>((ref) {
  if (kIsWeb) return true;
  return !Platform.environment.containsKey('FLUTTER_TEST');
});

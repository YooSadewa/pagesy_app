import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/services/app_update_service.dart';
import 'package:pagesy_frontend/core/widgets/app_update_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppUpdateService extends AppUpdateService {
  _FakeAppUpdateService({
    this.outcome = ApkInstallOutcome.started,
  }) : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  ApkInstallOutcome outcome;
  String? dismissedVersion;
  bool downloadCalled = false;
  bool installLocalCalled = false;
  final Completer<void> _downloadGate = Completer<void>();

  void completeDownload() {
    if (!_downloadGate.isCompleted) {
      _downloadGate.complete();
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    dismissedVersion = version;
  }

  @override
  Future<AppUpdateDownloadResult> downloadAndInstallApk(
    String apkUrl, {
    required void Function(double progress, int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    downloadCalled = true;
    onProgress(0.5, 5 * 1024 * 1024, 10 * 1024 * 1024);
    await _downloadGate.future;
    onProgress(1.0, 10 * 1024 * 1024, 10 * 1024 * 1024);
    return AppUpdateDownloadResult(
      outcome: outcome,
      localFilePath: '/tmp/pagesy-update.apk',
    );
  }

  @override
  Future<ApkInstallOutcome> installLocalApk(
    String filePath, {
    String? fallbackUrl,
  }) async {
    installLocalCalled = true;
    return outcome;
  }
}

void main() {
  test('AppUpdateService membandingkan versi semver dengan benar', () {
    expect(AppUpdateService.normalizeVersion('v1.2.3+15'), '1.2.3');
    expect(AppUpdateService.normalizeVersion('1.2'), '1.2.0');
    expect(AppUpdateService.compareVersions('1.0.0', '1.0.2'), lessThan(0));
    expect(AppUpdateService.compareVersions('v1.2.0', '1.1.9'), greaterThan(0));
    expect(AppUpdateService.compareVersions('1.0.5', '1.0.5'), 0);
  });

  testWidgets('AppUpdateDialog opsional bisa ditunda dengan tombol Nanti', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = _FakeAppUpdateService();
    const info = AppUpdateInfo(
      currentVersion: '1.0.0',
      latestVersion: '1.0.2',
      minVersion: '1.0.0',
      apkUrl: 'https://example.com/app-release.apk',
      releaseNotes: '- Perbaikan streak modal',
      updateAvailable: true,
      forceUpdate: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () =>
                  AppUpdateDialog.show(context, info: info, service: service),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Pembaruan Aplikasi Tersedia'), findsOneWidget);
    expect(find.text('v1.0.0 → v1.0.2'), findsOneWidget);
    expect(find.text('- Perbaikan streak modal'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);

    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();

    expect(service.dismissedVersion, '1.0.2');
    expect(find.text('Pembaruan Aplikasi Tersedia'), findsNothing);
  });

  testWidgets(
    'AppUpdateDialog wajib tidak bisa ditutup dan menampilkan progress lalu izin install',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final service = _FakeAppUpdateService(
        outcome: ApkInstallOutcome.permissionRequired,
      );
      const info = AppUpdateInfo(
        currentVersion: '1.0.0',
        latestVersion: '1.1.0',
        minVersion: '1.1.0',
        apkUrl: 'https://example.com/app-release.apk',
        updateAvailable: true,
        forceUpdate: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () =>
                    AppUpdateDialog.show(context, info: info, service: service),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('Pembaruan Wajib Tersedia'), findsOneWidget);
      expect(find.text('Nanti'), findsNothing);

      // Tap di luar dialog tidak menutup force update dialog
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan Wajib Tersedia'), findsOneWidget);

      await tester.tap(find.text('Update Sekarang'));
      await tester.pump();

      expect(service.downloadCalled, isTrue);
      expect(find.textContaining('50%'), findsOneWidget);

      service.completeDownload();
      await tester.pumpAndSettle();

      expect(find.text('Pasang Sekarang'), findsOneWidget);

      service.outcome = ApkInstallOutcome.started;
      await tester.tap(find.text('Pasang Sekarang'));
      await tester.pumpAndSettle();

      expect(service.installLocalCalled, isTrue);
    },
  );
}

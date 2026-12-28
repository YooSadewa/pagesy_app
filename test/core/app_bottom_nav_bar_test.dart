import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagesy_frontend/core/navigation/app_navigation.dart';
import 'package:pagesy_frontend/core/widgets/app_bottom_nav_bar.dart';

void main() {
  testWidgets('AppBottomNavBar menampilkan label berbahasa Indonesia', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AppBottomNavBar(currentTab: MainTab.session),
        ),
      ),
    );

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Sesi'), findsOneWidget);
    expect(find.text('Sosial'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    expect(find.text('Home'), findsNothing);
    expect(find.text('Search'), findsNothing);
    expect(find.text('Session'), findsNothing);
    expect(find.text('Social'), findsNothing);
    expect(find.text('Profile'), findsNothing);
  });
}

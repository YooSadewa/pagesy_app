import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagesy_frontend/app/app.dart';
import 'package:pagesy_frontend/features/splash/presentation/splash_screen.dart';

void main() {
  testWidgets('App memulai dari SplashScreen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: App()));
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
  });
}

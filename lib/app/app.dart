import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../core/constants/app_colors.dart';
import '../core/navigation/app_navigation.dart';
import '../core/network/graphql_client.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/reading_session/data/offline_reading_queue_service.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(offlineReadingQueueServiceProvider);
    final clientNotifier = ref.watch(graphQLClientProvider);

    return GraphQLProvider(
      client: clientNotifier,
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        title: 'Pagesy',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          scaffoldBackgroundColor: AppColors.background,
          primaryColor: AppColors.primary,
          useMaterial3: true,
        ),
        home: const SplashScreen(), // Memulai dari SplashScreen lalu animasi menuju LoginScreen
        routes: {
          '/home': (context) => const HomeScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
        },
     onGenerateRoute: (settings) {
          final uri = Uri.parse(settings.name ?? '');

          if (uri.path == '/login') {
            return MaterialPageRoute(
              settings: settings,
              builder: (context) => LoginScreen(
                verifiedSuccess: uri.queryParameters['verified'] == '1',
              ),
            );
          }

          if (uri.path == '/reset-password') {
            return MaterialPageRoute(
              settings: settings,
              builder: (context) => ResetPasswordScreen(
                token: uri.queryParameters['token'] ?? '',
                email: uri.queryParameters['email'] ?? '',
              ),
            );
          }
          return null;
        },
      ),
    );
  }
}
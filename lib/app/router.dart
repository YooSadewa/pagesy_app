import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/presentation/home_screen.dart';
import '../features/book/presentation/book_search_screen.dart';
import '../features/reading_session/presentation/reading_session_screen.dart';
import '../features/reading_session/presentation/reading_summary_screen.dart';

final routerProvider = Provider<GoRouter>((routerRef) {
  return GoRouter(
    initialLocation: '/home', // Pastikan ini sesuai
    routes: [
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/search',
        builder: (context, state) => const BookSearchScreen(),
      ),
      GoRoute(
        path: '/session',
        builder: (context, state) => const ReadingSessionScreen(),
      ),
      GoRoute(
        path: '/summary',
        builder: (context, state) => const ReadingSummaryScreen(),
      ),
    ],
  );
});

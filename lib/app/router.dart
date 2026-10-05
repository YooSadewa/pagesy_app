import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// import '../features/auth/presentation/pages/login_page.dart';
// import '../features/books/presentation/pages/book_list_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      // GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      // GoRoute(path: '/books', builder: (_, __) => const BookListPage()),
    ],
    // TODO: tambahkan redirect (auth guard) berdasarkan token.
  );
});

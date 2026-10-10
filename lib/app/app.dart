import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../core/constants/app_colors.dart';
import '../core/network/graphql_client.dart';
import 'router.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final clientNotifier = ref.watch(graphQLClientProvider);

    // Dibungkus di sini agar semua halaman bisa mengakses koneksi GraphQL
    return GraphQLProvider(
      client: clientNotifier,
      child: MaterialApp.router(
        title: 'Pagesy',
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        theme: ThemeData(
          scaffoldBackgroundColor: AppColors.background,
          primaryColor: AppColors.primary,
          useMaterial3: true,
        ),
      ),
    );
  }
}

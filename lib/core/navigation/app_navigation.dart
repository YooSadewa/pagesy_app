import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/books/presentation/pages/book_search_screen.dart';
import '../../features/friends/presentation/friends_list_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/user_profile_screen.dart';
import '../../features/reading_session/presentation/reading_session_screen.dart';
import 'main_shell_screen.dart';

enum MainTab { home, search, session, social, profile }

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class MainTabNotifier extends Notifier<MainTab> {
  @override
  MainTab build() => MainTab.home;

  void setTab(MainTab tab) => state = tab;
}

final mainTabProvider = NotifierProvider<MainTabNotifier, MainTab>(
  MainTabNotifier.new,
);

class ReadingDataVersionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Counter yang dinaikkan setiap ada perubahan data baca/sesi/buku di database,
/// agar tab yang di-keep-alive hanya me-refresh ketika memang ada perubahan data.
final readingDataVersionProvider =
    NotifierProvider<ReadingDataVersionNotifier, int>(
      ReadingDataVersionNotifier.new,
    );

void handleTabTransition(
  BuildContext context,
  MainTab currentTab,
  MainTab targetTab,
) {
  if (MainShellScreen.isMounted) {
    MainShellScreen.switchToTab(targetTab);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
    return;
  }

  if (currentTab == targetTab) return;

  Widget destinationScreen;

  switch (targetTab) {
    case MainTab.home:
      destinationScreen = const HomeScreen();
      break;
    case MainTab.search:
      destinationScreen = const SearchScreen();
      break;
    case MainTab.session:
      destinationScreen = const SessionScreen();
      break;
    case MainTab.social:
      destinationScreen = const SocialScreen();
      break;
    case MainTab.profile:
      destinationScreen = const ProfileScreen();
      break;
  }

  Navigator.pushReplacement(
    context,
    PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) =>
          destinationScreen,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
  );
}

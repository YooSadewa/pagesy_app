import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/books/presentation/pages/book_search_screen.dart';
import '../../features/friends/presentation/friends_list_screen.dart';
import '../../features/friends/presentation/friends_providers.dart';
import '../../features/home/data/home_service.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/data/fcm_service.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/profile/data/account_repository.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/profile/data/reading_goal_repository.dart';
import '../../features/profile/presentation/user_profile_screen.dart';
import '../../features/reading_session/presentation/reading_session_screen.dart';
import '../services/app_update_service.dart';
import '../widgets/app_update_dialog.dart';
import 'app_navigation.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  final MainTab initialTab;

  const MainShellScreen({super.key, this.initialTab = MainTab.home});

  static _MainShellScreenState? _activeState;

  static bool get isMounted => _activeState?.mounted == true;

  static bool switchToTab(MainTab tab) {
    final state = _activeState;
    if (state == null || !state.mounted) return false;
    state.selectTab(tab);
    return true;
  }

  static void invalidateAllUserData(WidgetRef ref) {
    ref.invalidate(homeDataProvider);
    ref.invalidate(profileOverviewProvider(null));
    ref.invalidate(myAccountProvider);
    ref.invalidate(myFriendsProvider);
    ref.invalidate(incomingRequestsProvider);
    ref.invalidate(suggestedUsersProvider);
    ref.invalidate(headerInfoProvider);
    ref.invalidate(readingGoalsProvider);
    ref.invalidate(notificationsListProvider);
    ref.read(mainTabProvider.notifier).setTab(MainTab.home);
    ref.read(readingDataVersionProvider.notifier).bump();
  }

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with WidgetsBindingObserver {
  late final Set<MainTab> _visitedTabs;
  Timer? _midnightTimer;
  late String _lastDateKey;
  bool _didCheckUpdate = false;
  bool _isCheckingUpdate = false;

  @override
  void initState() {
    super.initState();
    MainShellScreen._activeState = this;
    _visitedTabs = <MainTab>{widget.initialTab};
    _lastDateKey = _dateKey(DateTime.now());
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mainTabProvider.notifier).setTab(widget.initialTab);
        FcmService.instance.flushPendingNavigation();
        _maybeCheckAppUpdate();
      }
    });
    _scheduleMidnightCheck();
  }

  Future<void> _maybeCheckAppUpdate() async {
    if (_didCheckUpdate || _isCheckingUpdate || !mounted) return;
    if (!ref.read(appStartupUpdateCheckEnabledProvider)) return;

    _isCheckingUpdate = true;
    try {
      final service = ref.read(appUpdateServiceProvider);
      final info = await service.checkForUpdate(respectDismissed: true);
      if (!mounted || info == null || !info.updateAvailable) return;

      // Tunggu sebentar jika ada modal lain (mis. streak revival) yang lebih dulu tampil.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;

      _didCheckUpdate = true;
      await AppUpdateDialog.show(context, info: info, service: service);
    } catch (_) {
      // Abaikan error cek update otomatis agar tidak mengganggu pengguna.
    } finally {
      _isCheckingUpdate = false;
    }
  }

  @override
  void dispose() {
    if (identical(MainShellScreen._activeState, this)) {
      MainShellScreen._activeState = null;
    }
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      _checkDateRollover();
      _scheduleMidnightCheck();
    });
  }

  void _checkDateRollover() {
    final currentKey = _dateKey(DateTime.now());
    if (currentKey == _lastDateKey) return;
    _lastDateKey = currentKey;
    ref.invalidate(homeDataProvider);
    ref.invalidate(profileOverviewProvider(null));
    ref.invalidate(headerInfoProvider);
    ref.invalidate(myFriendsProvider);
    ref.invalidate(notificationsListProvider);
    ref.read(readingDataVersionProvider.notifier).bump();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDateRollover();
      _scheduleMidnightCheck();
    }
  }

  void selectTab(MainTab tab) {
    if (!mounted) return;
    setState(() {
      _visitedTabs.add(tab);
    });
    ref.read(mainTabProvider.notifier).setTab(tab);
  }

  Widget _buildTab(MainTab tab) {
    if (!_visitedTabs.contains(tab)) {
      return const SizedBox.shrink();
    }
    return switch (tab) {
      MainTab.home => const HomeScreen(),
      MainTab.search => const SearchScreen(),
      MainTab.session => const SessionScreen(),
      MainTab.social => const SocialScreen(),
      MainTab.profile => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(mainTabProvider);
    _visitedTabs.add(currentTab);

    return PopScope(
      canPop: currentTab == MainTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && currentTab != MainTab.home) {
          selectTab(MainTab.home);
        }
      },
      child: IndexedStack(
        index: currentTab.index,
        children: [
          for (final tab in MainTab.values) _buildTab(tab),
        ],
      ),
    );
  }
}

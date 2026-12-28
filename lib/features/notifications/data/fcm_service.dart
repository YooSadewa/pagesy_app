import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import '../../../core/navigation/app_navigation.dart';
import '../../../core/navigation/main_shell_screen.dart';
import '../../friends/presentation/friend_requests_screen.dart';
import '../presentation/notifications_screen.dart';
import 'notification_repository.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  static const String streakChannelId = 'streak_alerts';
  static const String streakChannelName = 'Pengingat Streak Membaca';
  static const String streakChannelDescription =
      'Notifikasi saat streak membaca sedang at risk dan perlu revival.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _pendingNotificationNavigation = false;
  String? _pendingNotificationAction;
  GraphQLClient? _activeClient;
  VoidCallback? _onForegroundNotificationCallback;

  bool get isInitialized => _initialized;

  bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize({VoidCallback? onForegroundNotification}) async {
    _onForegroundNotificationCallback = onForegroundNotification;
    if (_initialized || !_isSupportedMobilePlatform) return;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await _initLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((newToken) {
        final client = _activeClient;
        if (client != null && newToken.isNotEmpty) {
          unawaited(_sendTokenToServer(client, newToken));
        }
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _pendingNotificationNavigation = true;
        _pendingNotificationAction =
            initialMessage.data['action']?.toString();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          flushPendingNavigation();
        });
      }

      _initialized = true;
    } catch (_) {
      // Abaikan jika Firebase belum terkonfigurasi di lingkungan test/desktop.
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      ),
      onDidReceiveNotificationResponse: (_) => _openNotificationsScreen(),
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        streakChannelId,
        streakChannelName,
        description: streakChannelDescription,
        importance: Importance.high,
      ),
    );
  }

  Future<void> syncTokenWithServer(GraphQLClient client) async {
    _activeClient = client;
    if (!_isSupportedMobilePlatform) return;

    try {
      if (Firebase.apps.isEmpty) return;
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.trim().isEmpty) return;
      await _sendTokenToServer(client, token);
    } catch (_) {}
  }

  Future<void> unregisterFromServer(GraphQLClient client) async {
    _activeClient = null;
    if (!_isSupportedMobilePlatform) return;

    try {
      if (Firebase.apps.isEmpty) return;
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.trim().isEmpty) return;
      await NotificationRepository(client).unregisterDeviceToken(token: token);
    } catch (_) {}
  }

  Future<void> _sendTokenToServer(GraphQLClient client, String token) async {
    try {
      final platform =
          defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await NotificationRepository(
        client,
      ).registerDeviceToken(token: token, platform: platform);
    } catch (_) {}
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    _onForegroundNotificationCallback?.call();

    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Streak Membacamu Terancam!';
    final body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        'Ketuk untuk membuka opsi Hidupkan Kembali Streak.';

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          streakChannelId,
          streakChannelName,
          channelDescription: streakChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['type']?.toString() ?? 'STREAK_AT_RISK',
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    final action = message.data['action']?.toString();
    _navigateForAction(action);
  }

  void flushPendingNavigation() {
    if (!_pendingNotificationNavigation) return;
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;

    final action = _pendingNotificationAction;
    _pendingNotificationNavigation = false;
    _pendingNotificationAction = null;
    _navigateForAction(action);
  }

  void _navigateForAction(String? action) {
    if (action == 'OPEN_SESSION' && MainShellScreen.isMounted) {
      MainShellScreen.switchToTab(MainTab.session);
      final nav = appNavigatorKey.currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      }
      return;
    }
    if (action == 'OPEN_SOCIAL' && MainShellScreen.isMounted) {
      MainShellScreen.switchToTab(MainTab.social);
      final nav = appNavigatorKey.currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      }
      return;
    }
    if (action == 'OPEN_FRIEND_REQUESTS') {
      final nav = appNavigatorKey.currentState;
      if (nav != null) {
        nav.push(
          MaterialPageRoute(builder: (_) => const FriendRequestsScreen()),
        );
        return;
      }
    }
    _openNotificationsScreen();
  }

  void _openNotificationsScreen() {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;

    nav.push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }
}

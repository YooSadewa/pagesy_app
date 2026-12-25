import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/main_shell_screen.dart';
import '../../../core/widgets/app_version_text.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/login_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalFrames = 27;
  static const Color _splashBgColor = Color(0xFFF8EEE3);
  static const Duration _animationDuration = Duration(milliseconds: 2500);
  static const Duration _pauseAfterComplete = Duration(milliseconds: 800);
  static const Duration _transitionDuration = Duration(milliseconds: 600);

  late final AnimationController _controller;
  Future<bool>? _sessionCheckFuture;
  int _currentFrame = 1;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );

    _controller.addListener(() {
      final newFrame = 1 + (_controller.value * (_totalFrames - 1)).floor();
      final clampedFrame = newFrame.clamp(1, _totalFrames);
      if (clampedFrame != _currentFrame) {
        setState(() {
          _currentFrame = clampedFrame;
        });
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onAnimationCompleted();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheAndStart();
    });
  }

  Future<void> _precacheAndStart() async {
    _sessionCheckFuture ??= ref
        .read(authServiceProvider)
        .hasValidSession()
        .catchError((_) => false);

    final futures = <Future<void>>[];
    for (int i = 1; i <= _totalFrames; i++) {
      final frameStr = i.toString().padLeft(2, '0');
      futures.add(
        precacheImage(
          AssetImage('assets/splash/splash_$frameStr.png'),
          context,
        ),
      );
    }

    try {
      await Future.wait(futures);
    } catch (_) {
      // Continue even if precaching has a transient error
    }

    if (!mounted) return;

    _controller.forward();
  }

  Future<void> _onAnimationCompleted() async {
    // Keep final state with logo visible for a pleasant moment
    await Future.delayed(_pauseAfterComplete);
    await _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    if (!mounted || _isNavigating) return;
    _isNavigating = true;

    final hasSession =
        await (_sessionCheckFuture ??
            ref
                .read(authServiceProvider)
                .hasValidSession()
                .catchError((_) => false));

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        settings: RouteSettings(name: hasSession ? '/home' : '/login'),
        pageBuilder: (context, animation, secondaryAnimation) =>
            hasSession ? const MainShellScreen() : const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: _transitionDuration,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frameStr = _currentFrame.toString().padLeft(2, '0');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: _splashBgColor,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _splashBgColor,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_controller.isCompleted) {
              _navigateToNext();
            }
          },
          child: Stack(
            children: [
              Center(
                child: Image.asset(
                  'assets/splash/splash_$frameStr.png',
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  alignment: Alignment.center,
                  gaplessPlayback: true,
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 20),
                    child: Center(
                      child: AppVersionText(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io' show Platform;

import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/auth_service.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_widgets.dart';

enum CheckEmailMode { resetPassword, emailVerification }

class CheckEmailScreen extends ConsumerStatefulWidget {
  final String email;
  final CheckEmailMode mode;

  const CheckEmailScreen({
    super.key,
    this.email = 'nama@email.com',
    this.mode = CheckEmailMode.resetPassword,
  });

  @override
  ConsumerState<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends ConsumerState<CheckEmailScreen> {
  bool _resending = false;
  String? _error;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openMailApp() async {
    try {
      // Android: buka aplikasi email di inbox (bukan layar compose)
      if (!kIsWeb && Platform.isAndroid) {
        const intent = AndroidIntent(
          action: 'android.intent.action.MAIN',
          category: 'android.intent.category.APP_EMAIL',
          flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
        );
        await intent.launch();
        return;
      }

      // Fallback selain Android
      final uri = Uri(scheme: 'mailto');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _toast('Tidak ada aplikasi email terpasang di perangkat ini');
      }
    } catch (_) {
      _toast('Gagal membuka aplikasi email');
    }
  }

  Future<void> _resend() async {
    if (_resending) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      if (widget.mode == CheckEmailMode.emailVerification) {
        await ref
            .read(authServiceProvider)
            .resendVerificationEmail(widget.email);
      } else {
        await ref.read(authServiceProvider).forgotPassword(widget.email);
      }
      _toast('Tautan baru telah dikirim ke email!');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fields['email'] ?? e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFAF6F0);
    const primaryTerracotta = Color(0xFF983D1B);
    const buttonBrown = Color(0xFFB3674C);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: bgColor,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Top Pagesy Pill
                    const PagesyPillBadge(),
                    const SizedBox(height: 70),

                    // Circular Mail Icon
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAEDE6),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFF3D9CD),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x10983D1B),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.mail_outline_rounded,
                          size: 44,
                          color: Color(0xFF983D1B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Title
                    const Text(
                      'Cek Email Kamu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF221A15),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Subtitle
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF6E6057),
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(
                            text: widget.mode == CheckEmailMode.emailVerification
                                ? 'Tautan verifikasi email sudah dikirim ke\n'
                                : 'Tautan reset kata sandi sudah dikirim ke\n',
                          ),
                          TextSpan(
                            text: widget.email,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF332A24),
                            ),
                          ),
                          TextSpan(
                            text: widget.mode == CheckEmailMode.emailVerification
                                ? '.\nBuka tautan tersebut untuk mengaktifkan akun sebelum masuk.'
                                : '.',
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 36),

                    if (_error != null) ...[
                      AuthErrorBanner(message: _error!),
                      const SizedBox(height: 16),
                    ],

                    // Primary Button: Buka Aplikasi Email
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: buttonBrown,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          shadowColor: const Color(0x33B3674C),
                        ),
                        onPressed: _resending ? null : _openMailApp,
                        child: const Text(
                          'Buka Aplikasi Email',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Secondary Link: Kirim ulang tautan
                    GestureDetector(
                      onTap: _resending ? null : _resend,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_resending) ...[
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primaryTerracotta,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            _resending ? 'Mengirim...' : 'Kirim ulang tautan',
                            style: const TextStyle(
                              color: primaryTerracotta,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 90),

                    // Bottom Link: Kembali ke Masuk
                    GestureDetector(
                      onTap: () {
                        final nav = Navigator.of(context);
                        if (nav.canPop()) {
                          nav.popUntil(
                            (route) =>
                                route.isFirst || route.settings.name == '/login',
                          );
                        } else {
                          nav.pushReplacementNamed('/login');
                        }
                      },
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back,
                            size: 16,
                            color: Color(0xFF6E6057),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Kembali ke Masuk',
                            style: TextStyle(
                              color: Color(0xFF6E6057),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
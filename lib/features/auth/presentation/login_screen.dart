import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/main_shell_screen.dart';
import '../../../core/widgets/app_version_text.dart';
import '../data/auth_service.dart'; // sesuaikan path
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final bool verifiedSuccess;

  const LoginScreen({super.key, this.verifiedSuccess = false});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  bool _needsVerification = false;
  bool _resendingVerification = false;
  String? _formError; // pesan error yang tampil sebagai banner
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    if (widget.verifiedSuccess) {
      _infoMessage =
          'Email berhasil diverifikasi! Silakan masuk dengan akunmu.';
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearFormError() {
    if (_formError != null || _needsVerification) {
      setState(() {
        _formError = null;
        _needsVerification = false;
      });
    }
  }

  Future<void> _handleResendVerification() async {
    final identifier = _identifierController.text.trim();
    if (!identifier.contains('@')) {
      setState(() {
        _formError =
            'Masukkan alamat email pada kolom di atas untuk mengirim ulang tautan verifikasi.';
      });
      return;
    }

    setState(() => _resendingVerification = true);
    try {
      await ref.read(authServiceProvider).resendVerificationEmail(identifier);
      if (!mounted) return;
      setState(() {
        _formError = null;
        _needsVerification = false;
        _infoMessage = 'Tautan verifikasi baru telah dikirim ke $identifier.';
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } catch (_) {
      if (mounted) setState(() => _formError = 'Gagal mengirim ulang tautan.');
    } finally {
      if (mounted) setState(() => _resendingVerification = false);
    }
  }

  Future<void> _handleLogin() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      setState(
        () => _formError = 'Isi email atau nama pengguna dan kata sandi.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _formError = null;
      _infoMessage = null;
      _needsVerification = false;
    });
    try {
      await ref.read(authServiceProvider).login(identifier, password);
      if (!mounted) return;
      MainShellScreen.invalidateAllUserData(ref);
      Navigator.of(context).pushReplacementNamed('/home');
    } on ApiException catch (e) {
      final isUnverified =
          e.fields.containsKey('email') ||
          e.message.toLowerCase().contains('belum diverifikasi');
      if (mounted) {
        setState(() {
          _formError = e.message;
          _needsVerification = isUnverified;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _formError = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFAF6F0);
    const primaryTerracotta = Color(0xFF983D1B);
    final isBusy = _loading || _resendingVerification;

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
                    const SizedBox(height: 10),

                    // Top Logo
                    const PagesyLogoBox(showBrandText: true),
                    const SizedBox(height: 18),

                    // Headings
                    const Text(
                      'Nyalakan Kembali\nSemangat Membacamu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF221A15),
                        height: 1.25,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Masuk ke akunmu untuk melanjutkan streak\nmembaca buku favoritmu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF6E6057),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // White Card Container
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 26,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFFF1EAE2),
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0C000000),
                            blurRadius: 30,
                            spreadRadius: 2,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_infoMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF6EE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFB7DFC4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: Color(0xFF2E7D32),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _infoMessage!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF1B5E20),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Banner error umum
                          if (_formError != null) ...[
                            AuthErrorBanner(message: _formError!),
                            if (_needsVerification) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: isBusy
                                      ? null
                                      : _handleResendVerification,
                                  icon: _resendingVerification
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: primaryTerracotta,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.mark_email_read_outlined,
                                          size: 16,
                                          color: primaryTerracotta,
                                        ),
                                  label: Text(
                                    _resendingVerification
                                        ? 'Mengirim ulang...'
                                        : 'Kirim ulang tautan verifikasi',
                                    style: const TextStyle(
                                      color: primaryTerracotta,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                          ],

                          AuthTextField(
                            label: 'Email atau Nama Pengguna',
                            hintText: 'nama@email.com',
                            controller: _identifierController,
                            enabled: !isBusy,
                            keyboardType: TextInputType.text,
                            onChanged: (_) => _clearFormError(),
                            prefixIcon: const Icon(
                              Icons.mail_outline_rounded,
                              color: Color(0xFF8C7D73),
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 18),

                          AuthTextField(
                            label: 'Kata Sandi',
                            hintText: '••••••••',
                            controller: _passwordController,
                            enabled: !isBusy,
                            obscureText: _obscurePassword,
                            onChanged: (_) => _clearFormError(),
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              color: Color(0xFF8C7D73),
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: const Color(0xFF8C7D73),
                                size: 20,
                              ),
                              onPressed: isBusy
                                  ? null
                                  : () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Forgot Password
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: isBusy
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const ForgotPasswordScreen(),
                                        ),
                                      );
                                    },
                              child: const Text(
                                'Lupa Kata Sandi?',
                                style: TextStyle(
                                  color: primaryTerracotta,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Login Button
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryTerracotta,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                shadowColor: const Color(0x33983D1B),
                              ),
                              onPressed: isBusy ? null : _handleLogin,
                              child: _loading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: const [
                                        Text(
                                          'Masuk ke Pagesy',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            letterSpacing: 0.2,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward_rounded,
                                            size: 18),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Don't have an account
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Belum punya akun Pagesy? ',
                          style: TextStyle(
                            color: Color(0xFF70635A),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        GestureDetector(
                          onTap: isBusy
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  );
                                },
                          child: const Text(
                            'Daftar sekarang',
                            style: TextStyle(
                              color: primaryTerracotta,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Subtle Footer Watermark
                    Opacity(
                      opacity: 0.65,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/pagesy_icon.png',
                                height: 14,
                                color: const Color(0xFF9E8F84),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Pagesy • Ruang Tenang Para Pembaca',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF9E8F84),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const AppVersionText(),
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_service.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_widgets.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String token;
  final String email;

  const ResetPasswordScreen({
    super.key,
    required this.token,
    required this.email,
  });

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  Map<String, String> _errors = {};
  String? _formError;

  @override
  void initState() {
    super.initState();
    if (widget.token.isEmpty || widget.email.isEmpty) {
      _formError = 'Tautan tidak valid. Minta tautan reset yang baru.';
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  Future<void> _submit() async {
    if (widget.token.isEmpty || widget.email.isEmpty) return;

    final password = _passwordController.text;
    final errors = <String, String>{};
    if (password.length < 8) {
      errors['password'] = 'Kata sandi minimal 8 karakter';
    }
    if (password != _confirmController.text) {
      errors['confirm'] = 'Konfirmasi kata sandi tidak sama';
    }
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _formError = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _errors = {};
      _formError = null;
    });

    try {
      await ref.read(authServiceProvider).resetPassword(
            token: widget.token,
            email: widget.email,
            password: password,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diubah. Silakan masuk.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _goToLogin();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        final f = e.fields;
        if (f.containsKey('password')) _errors = {'password': f['password']!};
        _formError =
            f['token'] ?? f['email'] ?? (f.isEmpty ? e.message : null);
      });
    } catch (_) {
      if (mounted) setState(() => _formError = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFAF6F0);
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
                  children: [
                    const PagesyLogoBox(showBrandText: true),
                    const SizedBox(height: 18),
                    const Text(
                      'Buat Kata Sandi Baru',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF221A15),
                        height: 1.25,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF6E6057),
                          height: 1.45,
                        ),
                        children: [
                          const TextSpan(text: 'Atur kata sandi baru untuk\n'),
                          TextSpan(
                            text: widget.email,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF332A24),
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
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
                          if (_formError != null) ...[
                            AuthErrorBanner(message: _formError!),
                            const SizedBox(height: 16),
                          ],
                          AuthTextField(
                            label: 'Kata Sandi Baru',
                            hintText: 'Minimal 8 karakter',
                            controller: _passwordController,
                            enabled: !_loading,
                            obscureText: _obscurePassword,
                            errorText: _errors['password'],
                            onChanged: (_) =>
                                setState(() => _errors.remove('password')),
                            trailingLabel: const Text(
                              'Min. 8 karakter',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF8C7D73),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: const Color(0xFF8C7D73),
                                size: 20,
                              ),
                              onPressed: _loading
                                  ? null
                                  : () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PasswordStrengthBar(
                            password: _passwordController.text,
                          ),
                          const SizedBox(height: 16),
                          AuthTextField(
                            label: 'Konfirmasi Kata Sandi',
                            hintText: 'Ulangi kata sandi',
                            controller: _confirmController,
                            enabled: !_loading,
                            obscureText: _obscureConfirm,
                            errorText: _errors['confirm'],
                            onChanged: (_) =>
                                setState(() => _errors.remove('confirm')),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.lock_outline_rounded
                                    : Icons.lock_open_rounded,
                                color: const Color(0xFF8C7D73),
                                size: 20,
                              ),
                              onPressed: _loading
                                  ? null
                                  : () => setState(
                                      () => _obscureConfirm = !_obscureConfirm,
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: buttonBrown,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Simpan Kata Sandi',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    GestureDetector(
                      onTap: _loading ? null : _goToLogin,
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

class _PasswordStrengthBar extends StatelessWidget {
  final String password;

  const _PasswordStrengthBar({required this.password});

  int get _strength {
    if (password.isEmpty) return 0;
    if (password.length < 6) return 1;
    if (password.length < 10) return 2;
    return 3;
  }

  String get _label {
    switch (_strength) {
      case 1:
        return 'Lemah';
      case 2:
        return 'Sedang';
      case 3:
        return 'Sangat Kuat';
      default:
        return 'Belum terisi';
    }
  }

  Color _segmentColor(int index) {
    if (index >= _strength) return const Color(0xFFE5DACF);
    if (_strength == 1) return const Color(0xFFE57373);
    if (_strength == 2) return const Color(0xFFFFA726);
    return const Color(0xFF66BB6A);
  }

  Widget _segment(int index) => Expanded(
        child: Container(
          height: 5,
          decoration: BoxDecoration(
            color: _segmentColor(index),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _segment(0),
            const SizedBox(width: 6),
            _segment(1),
            const SizedBox(width: 6),
            _segment(2),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kekuatan Sandi',
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFF807369),
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              _label,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF4A3F36),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
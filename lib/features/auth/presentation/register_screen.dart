import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/main_shell_screen.dart';
import '../data/auth_service.dart';
import 'check_email_screen.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = true;
  bool _loading = false;

  Map<String, String> _errors = {}; // error per field
  String? _formError; // error umum (banner)

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearError(String key) {
    if (_errors.containsKey(key)) setState(() => _errors.remove(key));
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final errors = <String, String>{};
    if (name.isEmpty) errors['name'] = 'Nama wajib diisi';
    if (username.isEmpty) {
      errors['username'] = 'Nama pengguna wajib diisi';
    } else if (!RegExp(r'^[a-z0-9._]{3,30}$').hasMatch(username)) {
      errors['username'] =
          'Nama pengguna 3-30 karakter: huruf kecil, angka, titik (.), atau garis bawah (_), tanpa spasi';
    }
    if (!email.contains('@')) errors['email'] = 'Format email tidak valid';
    if (password.length < 8) {
      errors['password'] = 'Kata sandi minimal 8 karakter';
    }
    if (password != _confirmPasswordController.text) {
      errors['confirm'] = 'Konfirmasi kata sandi tidak sama';
    }

    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _formError = null;
      });
      return;
    }
    if (!_agreeTerms) {
      setState(() {
        _errors = {};
        _formError = 'Setujui Ketentuan Layanan dan Kebijakan Privasi dulu.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errors = {};
      _formError = null;
    });
    try {
      final result = await ref.read(authServiceProvider).register(
            name: name,
            username: username,
            email: email,
            password: password,
          );
      if (!mounted) return;
      if (result.requiresVerification) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => CheckEmailScreen(
              email: email,
              mode: CheckEmailMode.emailVerification,
            ),
          ),
        );
      } else {
        MainShellScreen.invalidateAllUserData(ref);
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.fields.isNotEmpty) {
          _errors = Map.of(e.fields);
        } else {
          _formError = e.message;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _formError = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _passwordStrength {
    final text = _passwordController.text;
    if (text.isEmpty) return 0;
    if (text.length < 6) return 1;
    if (text.length < 10) return 2;
    return 3;
  }

  String get _passwordStrengthText {
    switch (_passwordStrength) {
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

  Color _getStrengthColor(int segmentIndex) {
    if (segmentIndex >= _passwordStrength) {
      return const Color(0xFFE5DACF);
    }
    if (_passwordStrength == 1) return const Color(0xFFE57373);
    if (_passwordStrength == 2) return const Color(0xFFFFA726);
    return const Color(0xFF66BB6A);
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFAF6F0);
    const primaryTerracotta = Color(0xFF983D1B);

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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Row: Back button & Pagesy pill badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AuthBackButton(
                        onPressed: _loading
                            ? () {}
                            : () => Navigator.of(context).maybePop(),
                      ),
                      const PagesyPillBadge(),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Headings
                  const Text(
                    'Mulai Petualangan\nMembacamu',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A15),
                      height: 1.22,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Buat akun gratis dan bergabunglah dengan ribuan pembaca setia lainnya.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF6E6057),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 1. Nama
                  AuthTextField(
                    label: 'Nama',
                    hintText: 'contoh: Bima Sakti',
                    controller: _nameController,
                    enabled: !_loading,
                    errorText: _errors['name'],
                    onChanged: (_) => _clearError('name'),
                    suffixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF8C7D73),
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Nama Pengguna
                  AuthTextField(
                    label: 'Nama Pengguna',
                    hintText: 'contoh: bima_sakti',
                    controller: _usernameController,
                    enabled: !_loading,
                    errorText: _errors['username'],
                    onChanged: (_) => _clearError('username'),
                    suffixIcon: const Icon(
                      Icons.alternate_email_rounded,
                      color: Color(0xFF8C7D73),
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Alamat Email
                  AuthTextField(
                    label: 'Alamat Email',
                    hintText: 'nama@email.com',
                    controller: _emailController,
                    enabled: !_loading,
                    keyboardType: TextInputType.emailAddress,
                    errorText: _errors['email'],
                    onChanged: (_) => _clearError('email'),
                    suffixIcon: const Icon(
                      Icons.mail_outline_rounded,
                      color: Color(0xFF8C7D73),
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Kata Sandi
                  AuthTextField(
                    label: 'Kata Sandi',
                    hintText: 'Minimal 8 karakter',
                    controller: _passwordController,
                    enabled: !_loading,
                    obscureText: _obscurePassword,
                    errorText: _errors['password'],
                    onChanged: (_) => setState(() => _errors.remove('password')),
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
                          : () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Password Strength Bar
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: _getStrengthColor(0),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: _getStrengthColor(1),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: _getStrengthColor(2),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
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
                        _passwordStrengthText,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF4A3F36),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 5. Konfirmasi Kata Sandi
                  AuthTextField(
                    label: 'Konfirmasi Kata Sandi',
                    hintText: 'Ulangi kata sandi',
                    controller: _confirmPasswordController,
                    enabled: !_loading,
                    obscureText: _obscureConfirmPassword,
                    errorText: _errors['confirm'],
                    onChanged: (_) => _clearError('confirm'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.lock_outline_rounded
                            : Icons.lock_open_rounded,
                        color: const Color(0xFF8C7D73),
                        size: 20,
                      ),
                      onPressed: _loading
                          ? null
                          : () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Terms & Privacy Checkbox
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _agreeTerms,
                          activeColor: primaryTerracotta,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          side: const BorderSide(
                            color: Color(0xFFC7B8AA),
                            width: 1.5,
                          ),
                          onChanged: _loading
                              ? null
                              : (val) {
                                  setState(() {
                                    _agreeTerms = val ?? false;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF5A4E45),
                              height: 1.4,
                            ),
                            children: [
                              TextSpan(text: 'Saya menyetujui '),
                              TextSpan(
                                text: 'Ketentuan Layanan',
                                style: TextStyle(
                                  color: primaryTerracotta,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              TextSpan(text: ' dan '),
                              TextSpan(
                                text: 'Kebijakan Privasi',
                                style: TextStyle(
                                  color: primaryTerracotta,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              TextSpan(text: ' Pagesy.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Banner error umum
                  if (_formError != null) ...[
                    AuthErrorBanner(message: _formError!),
                    const SizedBox(height: 16),
                  ],

                  // Submit Button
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
                      ),
                      onPressed: _loading ? null : _handleRegister,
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
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 19,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Buat Akun Pagesy',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Already have account
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Sudah memiliki akun? ',
                        style: TextStyle(
                          color: Color(0xFF70635A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      GestureDetector(
                        onTap: _loading
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: const Text(
                          'Masuk di sini',
                          style: TextStyle(
                            color: primaryTerracotta,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
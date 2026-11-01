import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = true;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleStaticRegister() {
    // Static navigation directly to /home
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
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
                      const AuthBackButton(),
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
                    hintText: 'contoh: Bima Sakti',
                    controller: _usernameController,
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
                    keyboardType: TextInputType.emailAddress,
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
                    obscureText: _obscurePassword,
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
                      onPressed: () {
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
                    obscureText: _obscureConfirmPassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.lock_outline_rounded
                            : Icons.lock_open_rounded,
                        color: const Color(0xFF8C7D73),
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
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
                          onChanged: (val) {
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
                      onPressed: _handleStaticRegister,
                      child: Row(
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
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
                        onTap: () => Navigator.of(context).maybePop(),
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


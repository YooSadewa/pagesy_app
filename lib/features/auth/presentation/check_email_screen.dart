import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'widgets/auth_widgets.dart';

class CheckEmailScreen extends StatelessWidget {
  final String email;

  const CheckEmailScreen({
    super.key,
    this.email = 'nama@email.com',
  });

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
                          const TextSpan(
                            text: 'Tautan reset kata sandi sudah dikirim ke\n',
                          ),
                          TextSpan(
                            text: email,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF332A24),
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 36),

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
                        onPressed: () {
                          // Static response
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Membuka aplikasi email...'),
                              duration: Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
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
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tautan baru telah dikirim ke email!'),
                            duration: Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text(
                        'Kirim ulang tautan',
                        style: TextStyle(
                          color: primaryTerracotta,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 90),

                    // Bottom Link: Kembali ke Masuk
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).popUntil(
                          (route) => route.isFirst || route.settings.name == '/login',
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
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


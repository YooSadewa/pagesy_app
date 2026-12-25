import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

class AppVersionText extends StatelessWidget {
  const AppVersionText({
    super.key,
    this.color = const Color(0xFF9E8F84),
    this.fontSize = 11.5,
  });

  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Versi ${AppConstants.appVersion}',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: fontSize,
        color: color,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
      ),
    );
  }
}

import 'package:flutter/material.dart';

class AppTextStyle {
  const AppTextStyle._();

  static TextStyle headingH1(String level) => TextStyle(
        fontSize: level == 'H3' ? 18 : 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      );

  static TextStyle cardTitleStyle() => const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );

  static TextStyle fs12Black600() => const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  static TextStyle textFieldTextStyle() => const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      );
}

const SizedBox gapH24 = SizedBox(height: 24);
const SizedBox gapH48 = SizedBox(height: 48);
const SizedBox gapW12 = SizedBox(width: 12);
const SizedBox gapW16 = SizedBox(width: 16);

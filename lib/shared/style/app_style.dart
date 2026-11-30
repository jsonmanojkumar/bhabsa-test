import 'package:flutter/material.dart';

export 'app_colors.dart';
export 'app_text_style.dart';

class AppPadding {
  const AppPadding();

  EdgeInsets get pagePadding => const EdgeInsets.all(20);
  EdgeInsets get screenPadding => const EdgeInsets.symmetric(horizontal: 16);
}

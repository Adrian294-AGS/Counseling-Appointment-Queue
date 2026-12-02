import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppRadius {
  static const double small = 8;
  static const double medium = 14;
  static const double large = 20;
  static const double pill = 999;
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

extension AppThemeTokens on ThemeData {
  AppColors get appColors => extension<AppColors>() ?? AppColors.light;
}

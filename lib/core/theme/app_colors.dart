import 'package:flutter/material.dart';

@immutable
class AppSemanticColor {
  final Color foreground;
  final Color softBackground;

  const AppSemanticColor({
    required this.foreground,
    required this.softBackground,
  });
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final AppSemanticColor success;
  final AppSemanticColor warning;
  final AppSemanticColor info;
  final AppSemanticColor danger;
  final AppSemanticColor neutral;
  final Color textSecondary;
  final Color border;
  final Color surface;
  final Color canvas;

  const AppColors({
    required this.success,
    required this.warning,
    required this.info,
    required this.danger,
    required this.neutral,
    required this.textSecondary,
    required this.border,
    required this.surface,
    required this.canvas,
  });

  static const light = AppColors(
    success: AppSemanticColor(
      foreground: Color(0xFF076E50),
      softBackground: Color(0xFFE7F5EF),
    ),
    warning: AppSemanticColor(
      foreground: Color(0xFF8A4B08),
      softBackground: Color(0xFFFFF2D8),
    ),
    info: AppSemanticColor(
      foreground: Color(0xFF155B75),
      softBackground: Color(0xFFE7F3F7),
    ),
    danger: AppSemanticColor(
      foreground: Color(0xFFA32626),
      softBackground: Color(0xFFFBEAEA),
    ),
    neutral: AppSemanticColor(
      foreground: Color(0xFF475B59),
      softBackground: Color(0xFFEAF0EF),
    ),
    textSecondary: Color(0xFF607573),
    border: Color(0xFFE2ECE9),
    surface: Color(0xFFFFFFFF),
    canvas: Color(0xFFF4F8F7),
  );

  @override
  AppColors copyWith({
    AppSemanticColor? success,
    AppSemanticColor? warning,
    AppSemanticColor? info,
    AppSemanticColor? danger,
    AppSemanticColor? neutral,
    Color? textSecondary,
    Color? border,
    Color? surface,
    Color? canvas,
  }) {
    return AppColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      danger: danger ?? this.danger,
      neutral: neutral ?? this.neutral,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      surface: surface ?? this.surface,
      canvas: canvas ?? this.canvas,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    return other is AppColors ? other : this;
  }
}

import 'package:flutter/material.dart';

/// Theme-aware color palette matching the luxury dark/light aesthetic.
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceBorder;
  final Color gold;
  final Color goldDim;
  final Color cyan;
  final Color textPrimary;
  final Color textSecondary;
  final Color danger;
  final Color success;
  final Color navBarBg;

  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceBorder,
    required this.gold,
    required this.goldDim,
    required this.cyan,
    required this.textPrimary,
    required this.textSecondary,
    required this.danger,
    required this.success,
    required this.navBarBg,
  });

  static const dark = AppColors(
    bg: Color(0xFF0B0D10),
    surface: Color(0xFF14171D),
    surfaceElevated: Color(0xFF1A1E26),
    surfaceBorder: Color(0xFF242934),
    gold: Color(0xFFE6C896),
    goldDim: Color(0xFFB59663),
    cyan: Color(0xFF7CE8FF),
    textPrimary: Color(0xFFF3F5F8),
    textSecondary: Color(0xFF8C93A3),
    danger: Color(0xFFFF5C6C),
    success: Color(0xFF4ADE80),
    navBarBg: Color(0xFF101318),
  );

  static const light = AppColors(
    bg: Color(0xFFF5F6F9),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEEF1F6),
    surfaceBorder: Color(0xFFE1E5EE),
    gold: Color(0xFFB38439),
    goldDim: Color(0xFF8B6426),
    cyan: Color(0xFF0891B2),
    textPrimary: Color(0xFF12151C),
    textSecondary: Color(0xFF646D7E),
    danger: Color(0xFFDC2626),
    success: Color(0xFF16A34A),
    navBarBg: Color(0xFFFFFFFF),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ?? dark;
  }

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceBorder,
    Color? gold,
    Color? goldDim,
    Color? cyan,
    Color? textPrimary,
    Color? textSecondary,
    Color? danger,
    Color? success,
    Color? navBarBg,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      gold: gold ?? this.gold,
      goldDim: goldDim ?? this.goldDim,
      cyan: cyan ?? this.cyan,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      navBarBg: navBarBg ?? this.navBarBg,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldDim: Color.lerp(goldDim, other.goldDim, t)!,
      cyan: Color.lerp(cyan, other.cyan, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
    );
  }
}

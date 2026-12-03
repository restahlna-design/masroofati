import 'package:flutter/material.dart';

/// User preferences persisted locally and included in .mexp backups.
/// Currency is fixed to Iraqi Dinar (د.ع).
class AppSettings {
  static const String defaultCurrencyCode = 'IQD';
  static const String defaultCurrencySymbol = 'د.ع';

  final ThemeMode themeMode;
  final bool useArabicNumerals;

  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.useArabicNumerals = false,
  });

  String get currencyCode => defaultCurrencyCode;
  String get currencySymbol => defaultCurrencySymbol;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? useArabicNumerals,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      useArabicNumerals: useArabicNumerals ?? this.useArabicNumerals,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'useArabicNumerals': useArabicNumerals,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeStr = json['themeMode'] as String? ?? 'dark';
    final mode = ThemeMode.values.firstWhere(
      (e) => e.name == modeStr,
      orElse: () => ThemeMode.dark,
    );
    return AppSettings(
      themeMode: mode,
      useArabicNumerals: json['useArabicNumerals'] as bool? ?? false,
    );
  }
}

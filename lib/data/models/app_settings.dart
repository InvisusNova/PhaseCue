import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.localeCode = 'en',
    this.themePreference = 'dark',
    this.defaultCountdownFormat = 'daysHours',
    this.customCategories = const [],
  });

  /// Default strictly English ('en'). Supported: 'en', 'hi'.
  final String localeCode;
  /// Default strictly Dark ('dark'). Supported: 'dark', 'light', 'system'.
  final String themePreference;
  final String defaultCountdownFormat;
  final List<String> customCategories;

  Locale get locale => Locale(localeCode == 'hi' ? 'hi' : 'en');

  ThemeMode get themeMode {
    switch (themePreference) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  AppSettings copyWith({
    String? localeCode,
    String? themePreference,
    String? defaultCountdownFormat,
    List<String>? customCategories,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      themePreference: themePreference ?? this.themePreference,
      defaultCountdownFormat:
          defaultCountdownFormat ?? this.defaultCountdownFormat,
      customCategories: customCategories ?? this.customCategories,
    );
  }
}

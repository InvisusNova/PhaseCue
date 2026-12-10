import 'package:flutter/material.dart';

/// PhaseCue typography combining Plus Jakarta Sans (Latin) and
/// Noto Sans Devanagari (Hindi) bundled offline.
abstract final class AppTypography {
  static const String primaryFont = 'PlusJakartaSans';
  static const List<String> fontFallback = ['NotoSansDevanagari'];

  static TextTheme buildTextTheme({
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        letterSpacing: -0.3,
      ),
      headlineMedium: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      titleLarge: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
      titleMedium: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      titleSmall: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      bodyLarge: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: primaryColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      bodySmall: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      labelLarge: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      labelSmall: TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fontFallback,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: secondaryColor,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Complete Material 3 dark and light themes for PhaseCue.
abstract final class AppTheme {
  static ThemeData dark() {
    final textTheme = AppTypography.buildTextTheme(
      primaryColor: AppColors.white,
      secondaryColor: AppColors.mutedGrey,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTypography.primaryFont,
      scaffoldBackgroundColor: AppColors.midnightNavy,
      canvasColor: AppColors.deepNavy,
      textTheme: textTheme,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.electricViolet,
        onPrimary: AppColors.white,
        primaryContainer: AppColors.royalPurple,
        onPrimaryContainer: AppColors.white,
        secondary: AppColors.gold,
        onSecondary: AppColors.midnightNavy,
        tertiary: AppColors.lavender,
        surface: AppColors.deepNavy,
        onSurface: AppColors.white,
        surfaceContainerHighest: AppColors.elevatedNavy,
        onSurfaceVariant: AppColors.mutedGrey,
        outline: AppColors.borderNavy,
        error: AppColors.cancelled,
        onError: AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.white),
      ),
      cardTheme: CardThemeData(
        color: AppColors.deepNavy,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: AppColors.electricViolet.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardNavy,
        hintStyle: const TextStyle(color: AppColors.mutedGrey, fontSize: 13.5),
        labelStyle: const TextStyle(color: AppColors.lavender, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderNavy),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderNavy),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.electricViolet, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.cancelled),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.borderNavy.withValues(alpha: 0.7),
        thickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardNavy,
        selectedColor: AppColors.royalPurple,
        labelStyle: const TextStyle(color: AppColors.white, fontSize: 12.5),
        side: const BorderSide(color: AppColors.borderNavy),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.deepNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.electricViolet.withValues(alpha: 0.3)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.deepNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.elevatedNavy,
        contentTextStyle: const TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData light() {
    final textTheme = AppTypography.buildTextTheme(
      primaryColor: AppColors.lightTextPrimary,
      secondaryColor: AppColors.lightTextSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTypography.primaryFont,
      scaffoldBackgroundColor: AppColors.lightBackground,
      canvasColor: AppColors.lightSurface,
      textTheme: textTheme,
      colorScheme: const ColorScheme.light(
        primary: AppColors.royalPurple,
        onPrimary: AppColors.white,
        primaryContainer: Color(0xFFECE4FF),
        onPrimaryContainer: AppColors.royalPurple,
        secondary: AppColors.warmGoldDark,
        onSecondary: AppColors.white,
        tertiary: AppColors.electricViolet,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightTextPrimary,
        surfaceContainerHighest: AppColors.lightElevated,
        onSurfaceVariant: AppColors.lightTextSecondary,
        outline: AppColors.lightBorder,
        error: AppColors.cancelled,
        onError: AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.lightTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightElevated,
        hintStyle: const TextStyle(color: AppColors.lightTextSecondary, fontSize: 13.5),
        labelStyle: const TextStyle(color: AppColors.royalPurple, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.royalPurple, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightElevated,
        selectedColor: AppColors.royalPurple,
        labelStyle: const TextStyle(color: AppColors.lightTextPrimary, fontSize: 12.5),
        side: const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.deepNavy,
        contentTextStyle: const TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// Extension helpers for checking dark mode and reading semantic surfaces.
extension PhaseCueThemeExt on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get pcScaffold =>
      isDark ? AppColors.midnightNavy : AppColors.lightBackground;
  Color get pcSurface => isDark ? AppColors.deepNavy : AppColors.lightSurface;
  Color get pcCard => isDark ? AppColors.cardNavy : AppColors.lightSurface;
  Color get pcElevated =>
      isDark ? AppColors.elevatedNavy : AppColors.lightElevated;
  Color get pcBorder => isDark ? AppColors.borderNavy : AppColors.lightBorder;
  Color get pcTextPrimary =>
      isDark ? AppColors.white : AppColors.lightTextPrimary;
  Color get pcTextSecondary =>
      isDark ? AppColors.mutedGrey : AppColors.lightTextSecondary;
  Color get pcAccentText =>
      isDark ? AppColors.lavender : AppColors.royalPurple;
  Color get pcGoldText => isDark ? AppColors.gold : AppColors.warmGoldDark;
}

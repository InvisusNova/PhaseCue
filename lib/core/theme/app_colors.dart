import 'package:flutter/material.dart';

/// PhaseCue brand and semantic color system.
/// Supports both the default Midnight Navy dark theme and a high-contrast light theme.
abstract final class AppColors {
  // Brand Core Palette
  static const Color midnightNavy = Color(0xFF080D20);
  static const Color deepNavy = Color(0xFF101936);
  static const Color cardNavy = Color(0xFF141E40);
  static const Color elevatedNavy = Color(0xFF1A2752);
  static const Color borderNavy = Color(0xFF28376B);

  static const Color royalPurple = Color(0xFF6638E8);
  static const Color electricViolet = Color(0xFF965CFF);
  static const Color lavender = Color(0xFFC6A7FF);
  static const Color gold = Color(0xFFF4C45E);
  static const Color warmGoldDark = Color(0xFF8C5A00);
  static const Color white = Color(0xFFFFFFFF);
  static const Color mutedGrey = Color(0xFF9BA7C2);

  // Light Theme Surfaces & High-Contrast Semantic Foregrounds (>= 4.5:1 on light cards)
  static const Color lightBackground = Color(0xFFF4F6FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF7F9FE);
  static const Color lightElevated = Color(0xFFEEF1FA);
  static const Color lightBorder = Color(0xFFD7DFF0);
  static const Color lightTextPrimary = Color(0xFF101936);
  static const Color lightTextSecondary = Color(0xFF475573);
  static const Color lightConfirmedDark = Color(0xFF15803D);
  static const Color lightCompletedDark = Color(0xFF047857);
  static const Color lightOngoingDark = Color(0xFF0369A1);
  static const Color lightPostponedDark = Color(0xFFC2410C);
  static const Color lightCancelledDark = Color(0xFFB91C1C);

  // Semantic Status Colors
  static const Color confirmed = Color(0xFF22C55E);
  static const Color completed = Color(0xFF10B981);
  static const Color tentative = Color(0xFFF4C45E);
  static const Color ongoing = Color(0xFF38BDF8);
  static const Color upcoming = Color(0xFF965CFF);
  static const Color dateAwaited = Color(0xFF64748B);
  static const Color postponed = Color(0xFFF97316);
  static const Color cancelled = Color(0xFFEF4444);

  // Calendar Event Dot Colors
  static const Color eventExam = Color(0xFF22C55E);
  static const Color eventApplication = Color(0xFFF4C45E);
  static const Color eventAdmitCard = Color(0xFF965CFF);
  static const Color eventResult = Color(0xFFC6A7FF);
  static const Color eventStage = Color(0xFF38BDF8);
  static const Color eventCustom = Color(0xFFF472B6);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [royalPurple, electricViolet],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroAuroraGradient = LinearGradient(
    colors: [
      Color(0xFF1C1647),
      Color(0xFF101936),
      Color(0xFF080D20),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient goldAccentGradient = LinearGradient(
    colors: [Color(0xFFF4C45E), Color(0xFFD99B26)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Preset customizable accent colors for user widgets.
  static const List<Color> widgetAccentPresets = [
    electricViolet,
    royalPurple,
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    gold,
    Color(0xFFF97316),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
  ];

  static Color fromHex(String hex, {Color fallback = electricViolet}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

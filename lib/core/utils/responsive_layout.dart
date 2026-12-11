import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Material 3 canonical window width classes.
enum WindowSizeClass {
  compactPhone, // < 380 dp (small smartphones)
  compact,      // 380 .. 599 dp (standard/large smartphones)
  medium,       // 600 .. 839 dp (foldables, portrait tablets)
  expanded,     // 840 .. 1199 dp (landscape tablets, small laptops)
  large,        // 1200 .. 1599 dp (desktops, wide laptops)
  extraLarge,   // >= 1600 dp (large monitors)
}

abstract final class ResponsiveLayout {
  static const double compactPhoneMax = 380;
  static const double compactMax = 600;
  static const double mediumMax = 840;
  static const double expandedMax = 1200;
  static const double largeMax = 1600;

  static WindowSizeClass classify(double width) {
    if (width < compactPhoneMax) return WindowSizeClass.compactPhone;
    if (width < compactMax) return WindowSizeClass.compact;
    if (width < mediumMax) return WindowSizeClass.medium;
    if (width < expandedMax) return WindowSizeClass.expanded;
    if (width < largeMax) return WindowSizeClass.large;
    return WindowSizeClass.extraLarge;
  }

  static WindowSizeClass of(BuildContext context) {
    return classify(MediaQuery.sizeOf(context).width);
  }

  static bool isSmallPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactPhoneMax;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactMax;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= compactMax && w < 1024;
  }

  static bool isDesktopOrWideTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1024;

  static bool isWideEnoughForTwoCols(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 700;

  static bool isShortLandscape(BuildContext context) {
    final sz = MediaQuery.sizeOf(context);
    return sz.height < 520 && sz.width > sz.height;
  }

  /// Responsive horizontal page margin scaling across devices.
  static double horizontalPadding(BuildContext context) {
    switch (of(context)) {
      case WindowSizeClass.compactPhone:
        return 12;
      case WindowSizeClass.compact:
        return 16;
      case WindowSizeClass.medium:
        return 20;
      case WindowSizeClass.expanded:
        return 24;
      case WindowSizeClass.large:
      case WindowSizeClass.extraLarge:
        return 32;
    }
  }

  static EdgeInsets pagePadding(BuildContext context, {double bottom = 96}) {
    final h = horizontalPadding(context);
    return EdgeInsets.fromLTRB(h, 14, h, bottom);
  }

  /// Fluid text scale factor clamped for safety across tiny phones and huge monitors.
  static double fluidScale(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 340) return 0.90;
    if (w < 380) return 0.95;
    if (w < 840) return 1.0;
    if (w < 1440) return 1.03;
    return 1.06;
  }

  /// Dialog width constrained safely for both small phones (320dp) and desktops.
  static double dialogWidth(BuildContext context, {double max = 480}) {
    final w = MediaQuery.sizeOf(context).width;
    return math.max(180.0, math.min(w - 132.0, max));
  }

  static int gridColumnsForWidth(
    double width, {
    int compact = 1,
    int medium = 2,
    int expanded = 3,
    int large = 4,
  }) {
    if (width < compactMax) return compact;
    if (width < mediumMax) return medium;
    if (width < expandedMax) return expanded;
    return large;
  }
}

/// Constrains ultra-wide screens so content remains readable and centered.
class ResponsiveCenterBox extends StatelessWidget {
  const ResponsiveCenterBox({
    super.key,
    required this.child,
    this.maxWidth = 1440,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Pairs two widgets side-by-side on medium/wide layouts and stacks vertically
/// on narrow smartphones or high accessibility text scales.
class ResponsiveFieldPair extends StatelessWidget {
  const ResponsiveFieldPair({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 480,
    this.spacing = 12,
  });

  final Widget first;
  final Widget second;
  final double breakpoint;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final effectiveBreak = textScale > 1.15 ? breakpoint + 90 : breakpoint;
        if (constraints.maxWidth < effectiveBreak) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              first,
              SizedBox(height: spacing),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: spacing),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

/// Renders children in an intrinsic-height multi-column grid that never clips
/// regardless of font size, language length, or screen aspect ratio.
class AdaptiveIntrinsicGrid extends StatelessWidget {
  const AdaptiveIntrinsicGrid({
    super.key,
    required this.children,
    required this.columnsForWidth,
    this.spacing = 12,
    this.runSpacing = 12,
    this.matchRowHeight = true,
  });

  final List<Widget> children;
  final int Function(double width) columnsForWidth;
  final double spacing;
  final double runSpacing;
  final bool matchRowHeight;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = math.max(1, columnsForWidth(constraints.maxWidth));
        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) SizedBox(height: runSpacing),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          final slice = children.sublist(i, math.min(i + cols, children.length));
          final row = Row(
            crossAxisAlignment: matchRowHeight
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < cols; j++) ...[
                Expanded(
                  child: j < slice.length ? slice[j] : const SizedBox.shrink(),
                ),
                if (j < cols - 1) SizedBox(width: spacing),
              ],
            ],
          );
          rows.add(matchRowHeight ? IntrinsicHeight(child: row) : row);
          if (i + cols < children.length) {
            rows.add(SizedBox(height: runSpacing));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

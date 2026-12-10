import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Original PhaseCue geometric logo + stylized wordmark.
class PhaseCueLogo extends StatelessWidget {
  const PhaseCueLogo({
    super.key,
    this.size = 34,
    this.showText = true,
    this.showTagline = false,
    this.tagline = '',
    this.fontSize = 20,
  });

  final double size;
  final bool showText;
  final bool showTagline;
  final String tagline;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/branding/phasecue_logo.svg',
          width: size,
          height: size,
        ),
        if (showText) ...[
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontFamilyFallback: const ['NotoSansDevanagari'],
                        fontSize: fontSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                      children: [
                        TextSpan(
                          text: 'Phase',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.white
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const TextSpan(
                          text: 'Cue',
                          style: TextStyle(
                            color: AppColors.electricViolet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showTagline && tagline.isNotEmpty)
                    Text(
                      tagline,
                      style: TextStyle(
                        fontSize: fontSize * 0.56,
                        color: context.pcTextSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Decorative glowing violet mountain/aurora backdrop matching the PhaseCue reference designs.
class AuroraHeroBanner extends StatelessWidget {
  const AuroraHeroBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  colors: [
                    Color(0xFF1F1B4D),
                    Color(0xFF141E42),
                    Color(0xFF0E1530),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [
                    Color(0xFFF0EBFF),
                    Color(0xFFE7EDFF),
                    Color(0xFFFFFFFF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: AppColors.electricViolet.withValues(alpha: isDark ? 0.35 : 0.25),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _AuroraMountainPainter(isDark: isDark),
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuroraMountainPainter extends CustomPainter {
  const _AuroraMountainPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.7, -0.5),
        radius: 0.9,
        colors: [
          AppColors.electricViolet.withValues(alpha: isDark ? 0.22 : 0.14),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);

    final mountain1 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.72)
      ..lineTo(size.width * 0.28, size.height * 0.56)
      ..lineTo(size.width * 0.52, size.height * 0.76)
      ..lineTo(size.width * 0.78, size.height * 0.44)
      ..lineTo(size.width, size.height * 0.65)
      ..lineTo(size.width, size.height)
      ..close();

    final p1 = Paint()
      ..color = AppColors.royalPurple.withValues(alpha: isDark ? 0.16 : 0.08);
    canvas.drawPath(mountain1, p1);

    final mountain2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.15, size.height * 0.80)
      ..lineTo(size.width * 0.46, size.height * 0.68)
      ..lineTo(size.width * 0.72, size.height * 0.84)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..close();

    final p2 = Paint()
      ..color = AppColors.electricViolet.withValues(alpha: isDark ? 0.12 : 0.06);
    canvas.drawPath(mountain2, p2);
  }

  @override
  bool shouldRepaint(covariant _AuroraMountainPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

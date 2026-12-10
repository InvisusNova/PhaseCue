import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Bespoke 60fps GPU-driven motion-graphics emblem for PhaseCue.
///
/// Combines multi-ring orbital tracks, gyroscope ellipses, sequential header
/// phase pulses, elastic checkmark drawing, and the signature purple-to-gold
/// orbital swoosh around a gently levitating 3D-tilted calendar core.
class AnimatedPhaseCueLogo extends StatefulWidget {
  const AnimatedPhaseCueLogo({
    super.key,
    this.size = 136,
    this.progress = 0.0,
  });

  /// Square visual stage diameter (includes orbital halos & rings).
  final double size;

  /// Optional 0..1 splash load progress used to accent orbital sweep velocity
  /// and energy intensity as launch nears completion.
  final double progress;

  @override
  State<AnimatedPhaseCueLogo> createState() => _AnimatedPhaseCueLogoState();
}

class _AnimatedPhaseCueLogoState extends State<AnimatedPhaseCueLogo>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _introController;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final badgeScaleFactor = widget.size / 136.0;

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_orbitController, _introController]),
          builder: (context, _) {
            final t = _orbitController.value;
            final intro = _introController.value;
            final pop = Curves.easeOutBack
                .transform((intro * 1.35).clamp(0.0, 1.0))
                .clamp(0.0, 1.12);

            final angle = t * 2 * math.pi;
            final hoverY = math.sin(angle * 2) * 3.0 * badgeScaleFactor;
            final tiltY = math.sin(angle) * 0.13;
            final tiltX = math.cos(angle * 2) * 0.075;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Layer 1: Backlit aura, counter-rotating orbital tracks,
                // diagonal gyroscope ellipses & twinkling corner sparks.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OrbitalStagePainter(
                      t: t,
                      intro: intro,
                      progress: widget.progress.clamp(0.0, 1.0),
                      isDark: isDark,
                    ),
                  ),
                ),

                // Layer 2: Floating 3D-tilted PhaseCue calendar emblem with
                // sequential phase nodes, animated checkmark & signature swoosh.
                Transform.translate(
                  offset: Offset(0, hoverY),
                  child: Transform.scale(
                    scale: pop,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0014)
                        ..rotateY(tiltY)
                        ..rotateX(tiltX),
                      child: SizedBox.square(
                        dimension: widget.size * 0.72,
                        child: CustomPaint(
                          painter: _PhaseCueEmblemPainter(
                            t: t,
                            intro: intro,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OrbitalStagePainter extends CustomPainter {
  const _OrbitalStagePainter({
    required this.t,
    required this.intro,
    required this.progress,
    required this.isDark,
  });

  final double t;
  final double intro;
  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final phase = t * 2 * math.pi;
    final fadeIn = Curves.easeOut.transform(intro.clamp(0.0, 1.0));
    final breathe = 0.94 + 0.06 * math.sin(phase * 2);

    // 1. Soft breathing radial aura
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.electricViolet
              .withValues(alpha: (isDark ? 0.34 : 0.22) * fadeIn),
          AppColors.royalPurple
              .withValues(alpha: (isDark ? 0.16 : 0.11) * fadeIn),
          AppColors.gold
              .withValues(alpha: (isDark ? 0.06 : 0.04) * fadeIn),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.74, 1.0],
      ).createShader(
        Rect.fromCircle(center: center, radius: radius * 0.98 * breathe),
      );
    canvas.drawCircle(center, radius * 0.98 * breathe, auraPaint);

    // 2. Outer dashed phase-tick ring (counter-clockwise)
    final dashRadius = radius * 0.91;
    final dashCount = 24;
    final dashAngle = -phase;
    final tickPaint = Paint()
      ..strokeWidth = (size.shortestSide * 0.013).clamp(1.2, 2.4)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < dashCount; i++) {
      final a = dashAngle + (i * 2 * math.pi / dashCount);
      final isGoldTick = i % 6 == 0;
      tickPaint.color = (isGoldTick
              ? (isDark ? AppColors.gold : AppColors.warmGoldDark)
              : (isDark ? AppColors.lavender : AppColors.royalPurple))
          .withValues(alpha: (isGoldTick ? 0.75 : 0.34) * fadeIn);
      final p1 = Offset(
        center.dx + math.cos(a) * (dashRadius - radius * 0.028),
        center.dy + math.sin(a) * (dashRadius - radius * 0.028),
      );
      final p2 = Offset(
        center.dx + math.cos(a) * (dashRadius + radius * 0.014),
        center.dy + math.sin(a) * (dashRadius + radius * 0.014),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // 3. Diagonal gyroscope orbital ellipses (+28° & -28°)
    _drawGyroOrbit(
      canvas: canvas,
      center: center,
      radiusX: radius * 0.92,
      radiusY: radius * 0.34,
      tiltRad: 0.48,
      orbitAngle: phase * 2,
      dotColor: AppColors.electricViolet,
      ringColor: (isDark ? AppColors.lavender : AppColors.royalPurple)
          .withValues(alpha: (isDark ? 0.30 : 0.28) * fadeIn),
      strokeWidth: (size.shortestSide * 0.012).clamp(1.1, 2.0),
      fadeIn: fadeIn,
    );
    _drawGyroOrbit(
      canvas: canvas,
      center: center,
      radiusX: radius * 0.92,
      radiusY: radius * 0.34,
      tiltRad: -0.48,
      orbitAngle: -phase * 2 + math.pi * 0.65,
      dotColor: isDark ? AppColors.gold : AppColors.warmGoldDark,
      ringColor: (isDark ? AppColors.gold : AppColors.warmGoldDark)
          .withValues(alpha: (isDark ? 0.28 : 0.26) * fadeIn),
      strokeWidth: (size.shortestSide * 0.012).clamp(1.1, 2.0),
      fadeIn: fadeIn,
    );

    // 4. Main clockwise sweep comet arc
    final ringRadius = radius * 0.80;
    final sweepStart = phase;
    final sweepSpan = math.pi * (1.25 + 0.35 * progress);
    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    final sweepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.026).clamp(2.2, 4.2)
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        transform: GradientRotation(sweepStart),
        colors: [
          Colors.transparent,
          AppColors.royalPurple.withValues(alpha: 0.45 * fadeIn),
          AppColors.electricViolet.withValues(alpha: 0.90 * fadeIn),
          (isDark ? AppColors.gold : AppColors.warmGoldDark)
              .withValues(alpha: 0.98 * fadeIn),
          Colors.transparent,
        ],
        stops: const [0.0, 0.22, 0.56, 0.72, 0.76],
      ).createShader(ringRect);

    canvas.drawArc(
      ringRect,
      sweepStart + 0.1,
      sweepSpan,
      false,
      sweepPaint,
    );

    // Secondary opposing violet arc
    final secondaryPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.016).clamp(1.4, 2.6)
      ..strokeCap = StrokeCap.round
      ..color = (isDark ? AppColors.lavender : AppColors.royalPurple)
          .withValues(alpha: 0.45 * fadeIn);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringRadius * 0.92),
      -phase * 1.5,
      math.pi * 0.55,
      false,
      secondaryPaint,
    );

    // 5. Orbiting golden Cue Spark star on the main comet head
    final headAngle = sweepStart + sweepSpan + 0.1;
    final headCenter = Offset(
      center.dx + math.cos(headAngle) * ringRadius,
      center.dy + math.sin(headAngle) * ringRadius,
    );
    _drawGlowDot(
      canvas: canvas,
      center: headCenter,
      radius: size.shortestSide * 0.048,
      color: isDark ? AppColors.gold : AppColors.warmGoldDark,
      coreColor: AppColors.white,
      alpha: fadeIn,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: headCenter,
      outerRadius: size.shortestSide * 0.056,
      rotation: phase * 3,
      color: (isDark ? AppColors.gold : AppColors.warmGoldDark)
          .withValues(alpha: fadeIn),
    );

    // Counter-orbiting lavender energy node
    final tailAngle = -phase * 1.5 + math.pi * 0.55;
    final tailCenter = Offset(
      center.dx + math.cos(tailAngle) * (ringRadius * 0.92),
      center.dy + math.sin(tailAngle) * (ringRadius * 0.92),
    );
    _drawGlowDot(
      canvas: canvas,
      center: tailCenter,
      radius: size.shortestSide * 0.032,
      color: AppColors.electricViolet,
      coreColor: AppColors.white,
      alpha: fadeIn * 0.92,
    );

    // 6. Subtle corner twinkle sparkles
    final sparkleAnchors = [
      (0.75 * math.pi, 0.95, 0.0),
      (-0.22 * math.pi, 0.96, 0.33),
      (0.32 * math.pi, 0.94, 0.66),
    ];
    for (final (a, distFactor, offset) in sparkleAnchors) {
      final twinkle =
          (0.35 + 0.65 * (0.5 + 0.5 * math.sin((t * 3 + offset) * 2 * math.pi))) *
              fadeIn;
      final pos = Offset(
        center.dx + math.cos(a + phase * 0.25) * (radius * distFactor),
        center.dy + math.sin(a + phase * 0.25) * (radius * distFactor),
      );
      _drawFourPointStar(
        canvas: canvas,
        center: pos,
        outerRadius: size.shortestSide * 0.032 * (0.75 + 0.35 * twinkle),
        rotation: phase * 2 + offset,
        color: (isDark ? AppColors.lavender : AppColors.royalPurple)
            .withValues(alpha: twinkle * 0.85),
      );
    }
  }

  void _drawGyroOrbit({
    required Canvas canvas,
    required Offset center,
    required double radiusX,
    required double radiusY,
    required double tiltRad,
    required double orbitAngle,
    required Color dotColor,
    required Color ringColor,
    required double strokeWidth,
    required double fadeIn,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tiltRad);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: radiusX * 2,
      height: radiusY * 2,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = ringColor,
    );

    final satPos = Offset(
      math.cos(orbitAngle) * radiusX,
      math.sin(orbitAngle) * radiusY,
    );
    _drawGlowDot(
      canvas: canvas,
      center: satPos,
      radius: radiusX * 0.055,
      color: dotColor,
      coreColor: AppColors.white,
      alpha: fadeIn,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbitalStagePainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.intro != intro ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark;
  }
}

class _PhaseCueEmblemPainter extends CustomPainter {
  const _PhaseCueEmblemPainter({
    required this.t,
    required this.intro,
    required this.isDark,
  });

  final double t;
  final double intro;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final s = size.shortestSide / 512.0;
    canvas.save();
    canvas.scale(s, s);

    final phase = t * 2 * math.pi;

    // 1. Subtle ambient shadow beneath tilted calendar badge
    final badgeRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(108, 108, 296, 296),
      const Radius.circular(56),
    );
    canvas.drawRRect(
      badgeRect.shift(const Offset(0, 14)),
      Paint()
        ..color = (isDark ? Colors.black : const Color(0xFF1F1B4D))
            .withValues(alpha: isDark ? 0.45 : 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // 2. Golden laurel accent (bottom-left) with gentle breathing pulse
    final laurelPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.gold, Color(0xFFD99B26)],
      ).createShader(const Rect.fromLTWH(56, 270, 94, 148));

    final laurelPaths = [
      Path()
        ..moveTo(84, 328)
        ..cubicTo(64, 316, 56, 294, 68, 282)
        ..cubicTo(82, 290, 92, 310, 84, 328)
        ..close(),
      Path()
        ..moveTo(98, 358)
        ..cubicTo(76, 350, 64, 330, 74, 316)
        ..cubicTo(90, 322, 102, 340, 98, 358)
        ..close(),
      Path()
        ..moveTo(118, 386)
        ..cubicTo(94, 382, 80, 366, 88, 350)
        ..cubicTo(104, 354, 118, 368, 118, 386)
        ..close(),
      Path()
        ..moveTo(144, 408)
        ..cubicTo(120, 408, 104, 396, 110, 380)
        ..cubicTo(126, 382, 140, 394, 144, 408)
        ..close(),
    ];
    for (final path in laurelPaths) {
      canvas.drawPath(path, laurelPaint);
    }

    // 3. Calendar card body (brand signature dark navy gradient)
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A2652), Color(0xFF101936), Color(0xFF0B1126)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(96, 88, 320, 336)),
    );

    // 4. Calendar header band clipped neatly inside card corners
    canvas.save();
    canvas.clipRRect(badgeRect);

    canvas.drawRect(
      const Rect.fromLTWH(108, 108, 296, 84),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.electricViolet,
            AppColors.royalPurple,
            Color(0xFF4A24B8),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(112, 104, 288, 92)),
    );

    // Subtle traveling diagonal glass sheen across the calendar card
    final sheenCycle = (t * 2) % 1.0;
    final sheenX = -160.0 + sheenCycle * 760.0;
    canvas.drawRect(
      const Rect.fromLTWH(108, 108, 296, 296),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            AppColors.white.withValues(alpha: 0.09),
            Colors.transparent,
          ],
          stops: const [0.35, 0.5, 0.65],
        ).createShader(Rect.fromLTWH(sheenX - 180, 108, 320, 296)),
    );
    canvas.restore();

    // Card gradient border
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.lavender,
            AppColors.electricViolet,
            AppColors.royalPurple,
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(96, 96, 320, 320)),
    );

    // 5. Twin binder rings
    for (final x in const [174.0, 306.0]) {
      final ringRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 72, 32, 68),
        const Radius.circular(16),
      );
      canvas.drawRRect(ringRect, Paint()..color = AppColors.white);
      canvas.drawRRect(
        ringRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = const Color(0xFF101936),
      );
    }

    // 6. Sequential phase milestone nodes inside top header
    final linePaint = Paint()
      ..color = AppColors.lavender.withValues(alpha: 0.85)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(202, 154), const Offset(244, 154), linePaint);
    canvas.drawLine(const Offset(268, 154), const Offset(310, 154), linePaint);

    final activePhaseStep = (t * 6) % 3.0;
    const nodes = [
      (190.0, AppColors.white),
      (256.0, AppColors.gold),
      (322.0, AppColors.white),
    ];
    for (var i = 0; i < nodes.length; i++) {
      final (nx, baseColor) = nodes[i];
      final dist = ((activePhaseStep - i).abs()).clamp(0.0, 1.5);
      final glow = (1.0 - dist / 1.2).clamp(0.0, 1.0);
      if (glow > 0.05) {
        canvas.drawCircle(
          Offset(nx, 154),
          14 + glow * 6,
          Paint()
            ..color = AppColors.gold.withValues(alpha: 0.42 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawCircle(
        Offset(nx, 154),
        8 + glow * 2.5,
        Paint()..color = Color.lerp(baseColor, AppColors.gold, glow * 0.6)!,
      );
    }

    // 7. Animated geometric checkmark stroke (draws progressively on mount)
    final checkT = Curves.easeOutCubic
        .transform(((intro - 0.18) / 0.58).clamp(0.0, 1.0));
    final fullCheck = Path()
      ..moveTo(178, 294)
      ..lineTo(232, 344)
      ..lineTo(340, 232);

    final checkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 32
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.white, AppColors.lavender],
      ).createShader(const Rect.fromLTWH(176, 236, 168, 124));

    if (checkT > 0.01) {
      for (final metric in fullCheck.computeMetrics()) {
        final partial = metric.extractPath(0, metric.length * checkT);
        canvas.drawPath(partial, checkPaint);
      }
    }

    // 8. Signature violet-to-gold orbital timeline swoosh wrapping card
    final swooshPath = Path()
      ..moveTo(86, 358)
      ..cubicTo(144, 434, 306, 436, 404, 328)
      ..cubicTo(446, 282, 466, 218, 444, 156)
      ..cubicTo(434, 128, 412, 110, 392, 104)
      ..cubicTo(422, 134, 434, 192, 400, 256)
      ..cubicTo(348, 352, 198, 402, 108, 346)
      ..close();

    canvas.drawPath(
      swooshPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            AppColors.royalPurple,
            AppColors.electricViolet,
            AppColors.gold,
            Color(0xFFFFE08C),
          ],
          stops: [0.0, 0.48, 0.82, 1.0],
        ).createShader(const Rect.fromLTWH(76, 104, 380, 320)),
    );

    // 9. Pulsing cue spark star right on the swoosh tip
    final starPulse = 0.88 + 0.20 * math.sin(phase * 3);
    canvas.save();
    canvas.translate(428, 132);
    canvas.rotate(math.sin(phase * 2) * 0.25);
    canvas.scale(starPulse, starPulse);
    final starPath = Path()
      ..moveTo(0, -20)
      ..lineTo(6, -6)
      ..lineTo(20, 0)
      ..lineTo(6, 6)
      ..lineTo(0, 20)
      ..lineTo(-6, 6)
      ..lineTo(-20, 0)
      ..lineTo(-6, -6)
      ..close();
    canvas.drawPath(
      starPath,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(starPath, Paint()..color = AppColors.gold);
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PhaseCueEmblemPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.intro != intro ||
        oldDelegate.isDark != isDark;
  }
}

void _drawGlowDot({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
  required Color coreColor,
  required double alpha,
}) {
  canvas.drawCircle(
    center,
    radius * 1.9,
    Paint()
      ..color = color.withValues(alpha: 0.35 * alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  canvas.drawCircle(
    center,
    radius,
    Paint()..color = color.withValues(alpha: alpha),
  );
  canvas.drawCircle(
    center,
    radius * 0.45,
    Paint()..color = coreColor.withValues(alpha: 0.9 * alpha),
  );
}

void _drawFourPointStar({
  required Canvas canvas,
  required Offset center,
  required double outerRadius,
  required double rotation,
  required Color color,
}) {
  final inner = outerRadius * 0.32;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(rotation);
  final path = Path()
    ..moveTo(0, -outerRadius)
    ..lineTo(inner, -inner)
    ..lineTo(outerRadius, 0)
    ..lineTo(inner, inner)
    ..lineTo(0, outerRadius)
    ..lineTo(-inner, inner)
    ..lineTo(-outerRadius, 0)
    ..lineTo(-inner, -inner)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
  canvas.restore();
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../widgets/animated_phasecue_logo.dart';
import '../widgets/phasecue_logo.dart';

/// Animated brand launch splash displayed for a minimum duration before
/// transitioning into the main workspace.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.l10n,
    required this.onContinue,
    this.duration = const Duration(seconds: 5),
  });

  final AppLocalizations l10n;
  final VoidCallback onContinue;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _loadController;
  late final AnimationController _shimmerController;
  bool _completedCalled = false;

  @override
  void initState() {
    super.initState();
    _loadController = AnimationController(
      vsync: this,
      duration: widget.duration,
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            !_completedCalled &&
            mounted) {
          _completedCalled = true;
          widget.onContinue();
        }
      })
      ..forward();

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
  }

  @override
  void dispose() {
    _loadController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  String _stageMessage(double progress) {
    if (progress < 0.36) return widget.l10n.tr('splashStageInit');
    if (progress < 0.78) return widget.l10n.tr('splashStageSync');
    return widget.l10n.tr('splashStageReady');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final short = size.height < 520;
    final narrow = size.width < 360;
    final isDark = context.isDark;
    final logoStageSize = short ? 104.0 : (narrow ? 124.0 : 148.0);
    final accentColor = isDark ? AppColors.electricViolet : AppColors.royalPurple;

    return Scaffold(
      body: AuroraHeroBanner(
        borderRadius: 0,
        padding: EdgeInsets.symmetric(
          horizontal: narrow ? 16 : 24,
          vertical: short ? 14 : 28,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: AnimatedBuilder(
                        animation: _loadController,
                        builder: (context, _) {
                          final t = _loadController.value;
                          final copyFade = Curves.easeOutCubic.transform(
                            (t / 0.16).clamp(0.0, 1.0),
                          );
                          final cardFade = Curves.easeOutCubic.transform(
                            ((t - 0.04) / 0.18).clamp(0.0, 1.0),
                          );

                          return Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              const SizedBox.shrink(),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: short ? 8 : 14,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedPhaseCueLogo(
                                      size: logoStageSize,
                                      progress: t,
                                    ),
                                    SizedBox(height: short ? 6 : 14),
                                    Opacity(
                                      opacity: copyFade,
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - copyFade) * 10),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: RichText(
                                                text: TextSpan(
                                                  style: TextStyle(
                                                    fontFamily:
                                                        'PlusJakartaSans',
                                                    fontFamilyFallback: const [
                                                      'NotoSansDevanagari'
                                                    ],
                                                    fontSize: short
                                                        ? 28
                                                        : (narrow ? 32 : 38),
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: -0.6,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: 'Phase',
                                                      style: TextStyle(
                                                        color: context
                                                            .pcTextPrimary,
                                                      ),
                                                    ),
                                                    TextSpan(
                                                      text: 'Cue',
                                                      style: TextStyle(
                                                        color: accentColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              widget.l10n.tr('appTagline'),
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    color: isDark
                                                        ? AppColors.lavender
                                                        : AppColors.royalPurple,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              widget.l10n.tr('appSubTagline'),
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        context.pcTextSecondary,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(height: short ? 8 : 14),
                                  Opacity(
                                    opacity: cardFade,
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.all(short ? 10 : 14),
                                      decoration: BoxDecoration(
                                        color: context.pcSurface.withValues(
                                            alpha: isDark ? 0.72 : 0.88),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                            color: context.pcBorder),
                                        boxShadow: isDark
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: AppColors.royalPurple
                                                      .withValues(alpha: 0.08),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                      ),
                                      child: AdaptiveIntrinsicGrid(
                                        columnsForWidth: (w) => w < 360 ? 2 : 4,
                                        spacing: 8,
                                        runSpacing: 10,
                                        children: [
                                          _PillItem(
                                            Icons.fact_check_rounded,
                                            widget.l10n.tr('navMyExams'),
                                            iconColor: accentColor,
                                          ),
                                          _PillItem(
                                            Icons.timeline_rounded,
                                            widget.l10n.tr('tabStages'),
                                            iconColor: accentColor,
                                          ),
                                          _PillItem(
                                            Icons.notifications_active_rounded,
                                            widget.l10n.tr('navReminders'),
                                            iconColor: accentColor,
                                          ),
                                          _PillItem(
                                            Icons.shield_rounded,
                                            widget.l10n.tr('offlineModeBadge'),
                                            iconColor: accentColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: short ? 12 : 20),
                                  _PremiumLoadingDock(
                                    progress: t,
                                    shimmer: _shimmerController,
                                    statusLabel: _stageMessage(t),
                                    offlineCaption: short
                                        ? null
                                        : widget.l10n.tr('offlineOwnerNote'),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PillItem extends StatelessWidget {
  const _PillItem(
    this.icon,
    this.label, {
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 21),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            color: context.pcTextSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PremiumLoadingDock extends StatelessWidget {
  const _PremiumLoadingDock({
    required this.progress,
    required this.shimmer,
    required this.statusLabel,
    this.offlineCaption,
  });

  final double progress;
  final Animation<double> shimmer;
  final String statusLabel;
  final String? offlineCaption;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final eased = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
    final percent = (eased * 100).round().clamp(0, 100);
    final accentBorder = isDark
        ? AppColors.lavender.withValues(alpha: 0.22)
        : AppColors.royalPurple.withValues(alpha: 0.18);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: shimmer,
                builder: (context, _) {
                  final pulse =
                      0.55 + 0.45 * math.sin(shimmer.value * 2 * math.pi);
                  return Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? AppColors.gold : AppColors.royalPurple,
                      boxShadow: [
                        BoxShadow(
                          color:
                              (isDark ? AppColors.gold : AppColors.royalPurple)
                                  .withValues(alpha: 0.65 * pulse),
                          blurRadius: 8 * pulse,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.pcTextSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.gold : AppColors.royalPurple)
                      .withValues(alpha: isDark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: (isDark ? AppColors.gold : AppColors.royalPurple)
                        .withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isDark ? AppColors.gold : AppColors.royalPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 10,
            width: double.infinity,
            decoration: BoxDecoration(
              color: context.pcSurface.withValues(alpha: isDark ? 0.85 : 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accentBorder),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: AnimatedBuilder(
                animation: shimmer,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _LoadingBarPainter(
                      progress: eased,
                      shimmerPhase: shimmer.value,
                      isDark: isDark,
                    ),
                  );
                },
              ),
            ),
          ),
          if (offlineCaption != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: context.pcTextSecondary.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    offlineCaption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: context.pcTextSecondary.withValues(alpha: 0.88),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadingBarPainter extends CustomPainter {
  const _LoadingBarPainter({
    required this.progress,
    required this.shimmerPhase,
    required this.isDark,
  });

  final double progress;
  final double shimmerPhase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0.001) return;

    final fillWidth = (size.width * progress).clamp(size.height, size.width);
    final fillRect = Rect.fromLTWH(0, 0, fillWidth, size.height);
    final radius = Radius.circular(size.height / 2);

    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, radius),
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.royalPurple,
            AppColors.electricViolet,
            isDark ? AppColors.gold : const Color(0xFFE0A11B),
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(fillRect),
    );

    // Sweeping highlight shimmer inside filled segment
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(fillRect, radius));
    final sheenX = -size.width * 0.25 + shimmerPhase * (size.width * 1.5);
    canvas.drawRect(
      Rect.fromLTWH(sheenX, 0, size.width * 0.28, size.height),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            AppColors.white.withValues(alpha: 0.36),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromLTWH(sheenX, 0, size.width * 0.28, size.height),
        ),
    );
    canvas.restore();

    // Glowing leading spark orb at bar head
    final headX = (fillWidth - size.height * 0.35).clamp(0.0, size.width);
    final headCenter = Offset(headX, size.height / 2);
    canvas.drawCircle(
      headCenter,
      size.height * 0.85,
      Paint()
        ..color = (isDark ? AppColors.gold : AppColors.white)
            .withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      headCenter,
      size.height * 0.28,
      Paint()..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _LoadingBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.shimmerPhase != shimmerPhase ||
        oldDelegate.isDark != isDark;
  }
}

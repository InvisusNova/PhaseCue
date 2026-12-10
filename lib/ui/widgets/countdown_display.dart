import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/countdown_engine.dart';
import '../../core/utils/date_formatter.dart';

/// Live ticking countdown widget supporting ring hero view and responsive unit boxes.
class LiveCountdownRing extends StatefulWidget {
  const LiveCountdownRing({
    super.key,
    required this.targetDate,
    required this.l10n,
    this.format = 'daysHoursMinutesSeconds',
    this.accentColor = AppColors.electricViolet,
    this.subtitle = '',
  });

  final DateTime? targetDate;
  final AppLocalizations l10n;
  final String format;
  final Color accentColor;
  final String subtitle;

  @override
  State<LiveCountdownRing> createState() => _LiveCountdownRingState();
}

class _LiveCountdownRingState extends State<LiveCountdownRing> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final target = widget.targetDate;
    if (target == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: BoxDecoration(
          color: context.pcCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.pcBorder),
        ),
        child: Center(
          child: Text(
            l10n.tr('dateNotSet'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
    }

    final c = CountdownBreakdown.compute(target, now: _now);
    final ringText = c.isToday
        ? l10n.tr('today')
        : (c.isPast
            ? l10n.tr('past')
            : c.calendarDaysRemaining.toString().padLeft(2, '0'));

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final screenH = MediaQuery.sizeOf(context).height;
        final ringSize = math
            .min(availW * 0.48, screenH < 540 ? 116.0 : 152.0)
            .clamp(104.0, 156.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: ringSize,
              height: ringSize,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    widget.accentColor.withValues(alpha: 0.25),
                    context.pcCard,
                  ],
                ),
                border: Border.all(
                  color: widget.accentColor,
                  width: 3.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.35),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ringText,
                      style: TextStyle(
                        fontSize: c.isToday || c.isPast ? 22 : 36,
                        fontWeight: FontWeight.w800,
                        color: context.pcTextPrimary,
                      ),
                    ),
                    if (!c.isToday && !c.isPast)
                      Text(
                        c.calendarDaysRemaining == 1
                            ? l10n.tr('dayLeft')
                            : l10n.tr('daysLeft'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.pcAccentText,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (!c.isPast) ...[
              _ResponsiveUnitsGrid(
                availWidth: availW,
                units: [
                  (c.days.toString().padLeft(2, '0'), l10n.tr('days')),
                  (c.hours.toString().padLeft(2, '0'), l10n.tr('hours')),
                  (c.minutes.toString().padLeft(2, '0'), l10n.tr('minutes')),
                  (c.seconds.toString().padLeft(2, '0'), l10n.tr('seconds')),
                ],
              ),
            ],
            if (widget.subtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              DateFormatter.formatDate(target, l10n),
              style: TextStyle(
                fontSize: 12.5,
                color: context.pcGoldText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ResponsiveUnitsGrid extends StatelessWidget {
  const _ResponsiveUnitsGrid({
    required this.availWidth,
    required this.units,
  });

  final double availWidth;
  final List<(String value, String label)> units;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final useTwoByTwo = availWidth < (240 * textScale);

    if (useTwoByTwo) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: _UnitBox(value: units[0].$1, label: units[0].$2)),
              const SizedBox(width: 8),
              Expanded(child: _UnitBox(value: units[1].$1, label: units[1].$2)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _UnitBox(value: units[2].$1, label: units[2].$2)),
              const SizedBox(width: 8),
              Expanded(child: _UnitBox(value: units[3].$1, label: units[3].$2)),
            ],
          ),
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Row(
        children: [
          for (var i = 0; i < units.length; i++) ...[
            Expanded(
              child: _UnitBox(value: units[i].$1, label: units[i].$2),
            ),
            if (i < units.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _UnitBox extends StatelessWidget {
  const _UnitBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: context.pcCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.pcBorder),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.pcTextPrimary,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: context.pcTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

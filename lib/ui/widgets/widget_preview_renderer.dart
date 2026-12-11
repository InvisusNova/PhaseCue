import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/countdown_engine.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/exam.dart';
import '../../data/models/exam_stage.dart';
import '../../data/models/widget_config.dart';
import 'status_badge.dart';

/// Live visual preview and Desktop Widget Board card renderer for any WidgetConfig.
class WidgetPreviewRenderer extends StatelessWidget {
  const WidgetPreviewRenderer({
    super.key,
    required this.config,
    required this.allExams,
    required this.top5Exams,
    required this.stagesByExam,
    required this.l10n,
    this.onTapExam,
  });

  final WidgetConfig config;
  final List<Exam> allExams;
  final List<Exam> top5Exams;
  final Map<String, List<ExamStage>> stagesByExam;
  final AppLocalizations l10n;
  final void Function(Exam exam)? onTapExam;

  @override
  Widget build(BuildContext context) {
    final bool dark = config.themeMode == 'dark' ||
        (config.themeMode == 'auto' &&
            Theme.of(context).brightness == Brightness.dark);
    final rawAccent = AppColors.fromHex(config.accentColorHex);
    final accent = dark
        ? rawAccent
        : Color.lerp(
            rawAccent,
            AppColors.lightTextPrimary,
            rawAccent.computeLuminance() > 0.35 ? 0.56 : 0.35,
          )!;
    final bg = dark ? const Color(0xFF101936) : const Color(0xFFFFFFFF);
    final fg = dark ? AppColors.white : AppColors.lightTextPrimary;
    final sub = dark ? AppColors.mutedGrey : AppColors.lightTextSecondary;

    final desiredMax = config.size == 'small'
        ? 220.0
        : (config.size == 'medium' ? 340.0 : 440.0);

    final activeExams =
        allExams.where((e) => !e.isArchived).toList(growable: false);
    final selectedExams = config.examIds.isNotEmpty
        ? activeExams.where((e) => config.examIds.contains(e.id)).toList()
        : top5Exams;
    final primaryExam = selectedExams.isNotEmpty
        ? selectedExams.first
        : (top5Exams.isNotEmpty
            ? top5Exams.first
            : (activeExams.isNotEmpty ? activeExams.first : null));

    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveMax = constraints.maxWidth.isFinite
            ? math.min(desiredMax, constraints.maxWidth)
            : desiredMax;
        final effectiveMin = math.min(180.0, effectiveMax);

        return ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: effectiveMax, minWidth: effectiveMin),
          child: Container(
            padding: EdgeInsets.all(config.size == 'small' ? 12 : 16),
            decoration: BoxDecoration(
              color: bg,
              gradient: dark
                  ? LinearGradient(
                      colors: [
                        accent.withValues(alpha: 0.22),
                        const Color(0xFF0E1532),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: accent.withValues(alpha: 0.65), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: _buildBody(
              context: context,
              dark: dark,
              fg: fg,
              sub: sub,
              accent: accent,
              activeExams: activeExams,
              selectedExams: selectedExams,
              primaryExam: primaryExam,
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool dark,
    required Color fg,
    required Color sub,
    required Color accent,
    required List<Exam> activeExams,
    required List<Exam> selectedExams,
    required Exam? primaryExam,
  }) {
    switch (config.widgetType) {
      case 'top5Upcoming':
      case 'multiExamList':
        final list = (config.widgetType == 'top5Upcoming'
                ? top5Exams
                : selectedExams)
            .take(config.size == 'small' ? 3 : 5)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _WidgetHeader(
              title: config.title,
              accent: accent,
              fg: fg,
              icon: Icons.emoji_events_rounded,
            ),
            const SizedBox(height: 10),
            if (list.isEmpty)
              Text(l10n.tr('top5Empty'),
                  style: TextStyle(color: sub, fontSize: 12))
            else
              ...list.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final e = entry.value;
                final daysText = e.examDate != null
                    ? DateFormatter.formatCompactCountdown(
                        e.examDate,
                        l10n,
                        format: config.countdownFormat,
                      )
                    : l10n.tr('dateNotSet');
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onTapExam != null ? () => onTapExam!(e) : null,
                    child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                            border: Border.all(color: accent),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            idx.toString().padLeft(2, '0'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: fg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                              if (config.showDates)
                                Text(
                                  DateFormatter.formatDate(e.examDate, l10n),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 10.5, color: sub),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 2,
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (config.showRemainingDays)
                                Text(
                                  daysText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              if (config.showStatus &&
                                  config.layoutStyle != 'minimal')
                                StatusBadge.examStatus(
                                  e.status,
                                  l10n,
                                  compact: true,
                                  forceDark: dark,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                );
              }),
          ],
        );

      case 'stageProgress':
        final stages = primaryExam != null
            ? (List<ExamStage>.from(
                stagesByExam[primaryExam.id] ?? const <ExamStage>[],
              )..sort((a, b) => a.stageOrder.compareTo(b.stageOrder)))
            : const <ExamStage>[];
        final done = stages.where((s) => s.isCompleted).length;
        final pct = stages.isEmpty ? 0.0 : done / stages.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _WidgetHeader(
              title: primaryExam?.name ?? config.title,
              accent: accent,
              fg: fg,
              icon: Icons.timeline_rounded,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$done/${stages.length} ${l10n.tr('tabStages')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: fg),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${(pct * 100).round()}%',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              borderRadius: BorderRadius.circular(6),
              backgroundColor: accent.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
            if (config.layoutStyle == 'detailed' && stages.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...stages.take(4).map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Icon(
                          s.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 14,
                          color: s.isCompleted
                              ? (dark
                                  ? AppColors.confirmed
                                  : AppColors.lightConfirmedDark)
                              : sub,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: fg),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        );

      case 'calendarWidget':
        final now = DateTime.now();
        final monthExams = activeExams
            .where((e) =>
                e.examDate != null &&
                e.examDate!.year == now.year &&
                e.examDate!.month == now.month)
            .toList()
          ..sort((a, b) => a.examDate!.compareTo(b.examDate!));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _WidgetHeader(
              title: DateFormatter.formatMonthYear(now, l10n),
              accent: accent,
              fg: fg,
              icon: Icons.calendar_month_rounded,
            ),
            const SizedBox(height: 10),
            if (monthExams.isEmpty)
              Text(l10n.tr('noEventsOnDay'),
                  style: TextStyle(fontSize: 12, color: sub))
            else
              ...monthExams.take(3).map((e) => Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onTapExam != null ? () => onTapExam!(e) : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: fg),
                              ),
                            ),
                            if (config.showDates) ...[
                              const SizedBox(width: 8),
                              Text(
                                DateFormatter.formatDate(e.examDate, l10n),
                                style: TextStyle(fontSize: 11, color: sub),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )),
          ],
        );

      case 'examStatusSummary':
        final upcomingTotal = activeExams
            .where((e) =>
                e.status == 'upcoming' ||
                e.status == 'confirmed' ||
                e.status == 'tentative' ||
                e.status == 'dateAwaited')
            .length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _WidgetHeader(
              title: l10n.tr('examStatusSummary'),
              accent: accent,
              fg: fg,
              icon: Icons.pie_chart_outline_rounded,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _MiniStat('${activeExams.length}', l10n.tr('totalExams'), fg, sub),
                _MiniStat(
                    '$upcomingTotal',
                    l10n.tr('upcomingExams'),
                    dark ? AppColors.confirmed : AppColors.lightConfirmedDark,
                    sub),
                _MiniStat(
                    '${activeExams.where((e) => e.status == 'ongoing').length}',
                    l10n.tr('ongoingExams'),
                    dark ? AppColors.ongoing : AppColors.lightOngoingDark,
                    sub),
                _MiniStat(
                    '${activeExams.where((e) => e.status == 'completed').length}',
                    l10n.tr('completedExams'),
                    dark ? AppColors.lavender : AppColors.royalPurple,
                    sub),
              ],
            ),
          ],
        );

      case 'applicationDeadline':
      case 'admitCardCountdown':
      case 'detailedCountdown':
      case 'nextExamCountdown':
      case 'singleCountdown':
      default:
        DateTime? target = primaryExam?.examDate;
        if (config.widgetType == 'applicationDeadline') {
          target = primaryExam?.appLastDate ?? primaryExam?.examDate;
        } else if (config.widgetType == 'admitCardCountdown' &&
            primaryExam != null) {
          final st = (stagesByExam[primaryExam.id] ?? [])
              .where((s) =>
                  s.title.toLowerCase().contains('admit') ||
                  s.title.contains('प्रवेश'))
              .firstOrNull;
          target = st?.stageDate ?? primaryExam.examDate;
        }
        final c = target != null
            ? CountdownBreakdown.compute(target)
            : null;
        final daysValue = c == null
            ? '--'
            : (c.isToday
                ? l10n.tr('today')
                : (c.isPast ? l10n.tr('past') : '${c.calendarDaysRemaining}'));

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: (primaryExam != null && onTapExam != null)
                ? () => onTapExam!(primaryExam)
                : null,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      primaryExam?.name ?? config.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                  ),
                  if (config.showStatus && primaryExam != null) ...[
                    const SizedBox(width: 6),
                    StatusBadge.examStatus(
                      primaryExam.status,
                      l10n,
                      compact: true,
                      forceDark: dark,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              if (config.showRemainingDays)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      daysValue,
                      style: TextStyle(
                        fontSize: config.size == 'small' ? 28 : 34,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    if (c != null && !c.isToday && !c.isPast)
                      Text(
                        c.calendarDaysRemaining == 1
                            ? l10n.tr('dayLeft')
                            : l10n.tr('daysLeft'),
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: sub),
                      ),
                  ],
                ),
              if (config.layoutStyle == 'detailed' && c != null && !c.isPast) ...[
                const SizedBox(height: 6),
                Text(
                  '${c.days}${l10n.tr('shortDay')} : ${c.hours.toString().padLeft(2, '0')}${l10n.tr('shortHour')} : ${c.minutes.toString().padLeft(2, '0')}${l10n.tr('shortMinute')}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: dark ? AppColors.gold : AppColors.warmGoldDark),
                ),
              ],
              if (config.showDates) ...[
                const SizedBox(height: 6),
                Text(
                  DateFormatter.formatDate(target, l10n),
                  style: TextStyle(fontSize: 11.5, color: sub),
                ),
              ],
            ],
          ),
          ),
        );
    }
  }
}

class _WidgetHeader extends StatelessWidget {
  const _WidgetHeader({
    required this.title,
    required this.accent,
    required this.fg,
    required this.icon,
  });

  final String title;
  final Color accent;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.val, this.label, this.valColor, this.subColor);

  final String val;
  final String label;
  final Color valColor;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(val,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: valColor)),
        Text(label, style: TextStyle(fontSize: 10.5, color: subColor)),
      ],
    );
  }
}

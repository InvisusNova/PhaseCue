import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/countdown_engine.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/exam.dart';
import 'status_badge.dart';

/// Signature PhaseCue card displaying the 5 nearest upcoming eligible examinations
/// in strict serial-wise order (01 to 05), adapting smoothly from 320px phones to 4K desktops.
class TopFiveUpcomingCard extends StatefulWidget {
  const TopFiveUpcomingCard({
    super.key,
    required this.exams,
    required this.l10n,
    required this.onTapExam,
    required this.onViewAll,
    this.countdownFormat = 'days',
    this.compact = false,
  });

  final List<Exam> exams;
  final AppLocalizations l10n;
  final void Function(Exam exam) onTapExam;
  final VoidCallback onViewAll;
  final String countdownFormat;
  final bool compact;

  @override
  State<TopFiveUpcomingCard> createState() => _TopFiveUpcomingCardState();
}

class _TopFiveUpcomingCardState extends State<TopFiveUpcomingCard> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant TopFiveUpcomingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countdownFormat != widget.countdownFormat ||
        oldWidget.exams != widget.exams) {
      _now = DateTime.now();
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration? _tickInterval() {
    switch (widget.countdownFormat) {
      case 'daysHoursMinutesSeconds':
        return const Duration(seconds: 1);
      case 'daysHoursMinutes':
      case 'daysHours':
        return const Duration(seconds: 30);
      default:
        return null;
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    final interval = _tickInterval();
    if (interval == null) return;
    final visible = widget.exams.take(5);
    final hasActiveCountdown = visible.any((e) =>
        e.examDate != null &&
        !CountdownBreakdown.compute(e.examDate!, now: _now).hasElapsed);
    if (!hasActiveCountdown) return;
    _timer = Timer.periodic(interval, (_) {
      if (!mounted) return;
      final now = DateTime.now();
      setState(() => _now = now);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final compact = widget.compact;
    final visibleExams = widget.exams.take(5).toList(growable: false);
    final isDark = context.isDark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 340;
        final pad = narrow ? 12.0 : (compact ? 14.0 : 18.0);

        return Container(
          decoration: BoxDecoration(
            gradient: isDark
                ? const LinearGradient(
                    colors: [Color(0xFF141E44), Color(0xFF0E1532)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isDark ? null : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color:
                  AppColors.electricViolet.withValues(alpha: isDark ? 0.45 : 0.3),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    AppColors.royalPurple.withValues(alpha: isDark ? 0.18 : 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: widget.onViewAll,
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: AppColors.gold,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('top5Title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: narrow ? 12.5 : (compact ? 13.5 : 15),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                              color: context.pcTextPrimary,
                            ),
                          ),
                          Text(
                            l10n.tr('top5Subtitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.pcTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 15,
                      color: context.pcAccentText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (visibleExams.isEmpty)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
                  decoration: BoxDecoration(
                    color: context.pcCard.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.pcBorder),
                  ),
                  child: Text(
                    l10n.tr('top5Empty'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              else
                Column(
                  children: visibleExams.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final exam = entry.value;
                    final serial = idx.toString().padLeft(2, '0');
                    final breakdown = exam.examDate == null
                        ? null
                        : CountdownBreakdown.compute(exam.examDate!, now: _now);
                    final daysText = DateFormatter.formatCompactCountdown(
                      exam.examDate,
                      l10n,
                      format: widget.countdownFormat,
                      now: _now,
                    );
                    final isUrgent = breakdown != null &&
                        !breakdown.isPast &&
                        breakdown.calendarDaysRemaining <= 7;

                    return Padding(
                      padding: EdgeInsets.only(
                          bottom: idx < visibleExams.length ? 9 : 0),
                      child: Material(
                        color: context.pcCard
                            .withValues(alpha: isDark ? 0.85 : 0.7),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => widget.onTapExam(exam),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: narrow ? 9 : 12,
                              vertical: compact ? 9 : 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: idx == 1
                                    ? AppColors.electricViolet
                                        .withValues(alpha: 0.5)
                                    : context.pcBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: narrow ? 30 : 34,
                                  height: narrow ? 30 : 34,
                                  decoration: BoxDecoration(
                                    gradient: idx == 1
                                        ? AppColors.primaryGradient
                                        : null,
                                    color: idx == 1
                                        ? null
                                        : AppColors.royalPurple
                                            .withValues(alpha: 0.25),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.electricViolet
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    serial,
                                    style: TextStyle(
                                      fontSize: narrow ? 11.5 : 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: (idx == 1 || isDark)
                                          ? AppColors.white
                                          : AppColors.royalPurple,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        exam.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: narrow
                                              ? 12.5
                                              : (compact ? 13 : 14),
                                          fontWeight: FontWeight.w700,
                                          color: context.pcTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        DateFormatter.formatDate(
                                            exam.examDate, l10n),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.pcTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: narrow ? 116 : 156,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          daysText,
                                          style: TextStyle(
                                            fontSize: narrow ? 11.5 : 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: isUrgent
                                                ? context.pcGoldText
                                                : context.pcAccentText,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: StatusBadge.examStatus(
                                          exam.status,
                                          l10n,
                                          compact: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onViewAll,
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isDark ? AppColors.white : AppColors.royalPurple,
                    side: BorderSide(
                      color: AppColors.electricViolet.withValues(alpha: 0.55),
                    ),
                    backgroundColor:
                        AppColors.royalPurple.withValues(alpha: 0.12),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: Text(
                    '${l10n.tr('viewAllExams')}  →',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

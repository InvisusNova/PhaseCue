import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/countdown_engine.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam.dart';
import '../../data/models/exam_stage.dart';
import '../../state/phasecue_store.dart';
import '../widgets/countdown_display.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/phasecue_logo.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/top_five_card.dart';

enum AppSection {
  dashboard,
  myExams,
  addExam,
  calendar,
  reminders,
  documents,
  notesPlanner,
  resultsAnalytics,
  backupRestore,
  widgets,
  settings,
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigate,
    required this.onOpenExamsWithFilter,
    required this.onOpenExamDetail,
    required this.onAddExam,
  });

  final void Function(AppSection section) onNavigate;
  final void Function(String statusFilter) onOpenExamsWithFilter;
  final void Function(Exam exam) onOpenExamDetail;
  final VoidCallback onAddExam;

  String _greeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n.tr('goodMorning');
    if (hour < 17) return l10n.tr('goodAfternoon');
    return l10n.tr('goodEvening');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final top5 = store.top5UpcomingExams();
    final nextExam = store.nextUpcomingExam;
    final deadlines = store.upcomingApplicationDeadlines.take(4).toList();
    final todaysReminders = store.todaysReminders;
    final nextStage = store.nextUpcomingStage;
    final activities = store.recentActivities;
    final progress = store.overallPreparationProgress;

    final kpis = [
      StatSummaryCard(
        label: l10n.tr('totalExams'),
        count: store.totalExamsCount,
        icon: Icons.layers_rounded,
        accentColor: AppColors.electricViolet,
        onTap: () => onOpenExamsWithFilter('all'),
      ),
      StatSummaryCard(
        label: l10n.tr('upcomingExams'),
        count: store.upcomingCount,
        icon: Icons.upcoming_rounded,
        accentColor: AppColors.confirmed,
        onTap: () => onOpenExamsWithFilter('upcoming'),
      ),
      StatSummaryCard(
        label: l10n.tr('ongoingExams'),
        count: store.ongoingCount,
        icon: Icons.pending_actions_rounded,
        accentColor: AppColors.ongoing,
        onTap: () => onOpenExamsWithFilter('ongoing'),
      ),
      StatSummaryCard(
        label: l10n.tr('completedExams'),
        count: store.completedCount,
        icon: Icons.task_alt_rounded,
        accentColor: AppColors.completed,
        onTap: () => onOpenExamsWithFilter('completed'),
      ),
      StatSummaryCard(
        label: l10n.tr('postponedExams'),
        count: store.postponedCount,
        icon: Icons.pause_circle_outline_rounded,
        accentColor: AppColors.postponed,
        onTap: () => onOpenExamsWithFilter('postponed'),
      ),
      StatSummaryCard(
        label: l10n.tr('cancelledExams'),
        count: store.cancelledCount,
        icon: Icons.cancel_outlined,
        accentColor: AppColors.cancelled,
        onTap: () => onOpenExamsWithFilter('cancelled'),
      ),
    ];

    return ResponsiveCenterBox(
      maxWidth: 1480,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final twoCol = w >= 720;
          final threeCol = w >= 1220;
          final compact = w < 420;

          return ListView(
            padding: ResponsiveLayout.pagePadding(context),
            children: [
              // Greeting Hero Banner
              AuroraHeroBanner(
                padding: EdgeInsets.all(compact ? 14 : 18),
                child: w < 520
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _OfflineBadgePill(l10n: l10n),
                          const SizedBox(height: 10),
                          Text(
                            _greeting(l10n),
                            style: compact
                                ? Theme.of(context).textTheme.titleLarge
                                : Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.tr('companionReady'),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _OfflineBadgePill(l10n: l10n),
                                const SizedBox(height: 10),
                                Text(
                                  _greeting(l10n),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.tr('companionReady'),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          GradientActionButton(
                            label: l10n.tr('addNewExam'),
                            icon: Icons.add_rounded,
                            onPressed: onAddExam,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // Responsive KPI Grid
              AdaptiveIntrinsicGrid(
                columnsForWidth: (width) =>
                    width >= 960 ? 6 : (width >= 520 ? 3 : 2),
                spacing: 10,
                runSpacing: 10,
                children: kpis,
              ),
              const SizedBox(height: 18),

              // Empty State vs Populated Dashboard
              if (store.exams.isEmpty)
                EmptyExamsStateCard(
                  l10n: l10n,
                  onAddFirstExam: onAddExam,
                  onImportBackup: () => onNavigate(AppSection.backupRestore),
                  onHowItWorks: () => _showHowItWorksDialog(context, l10n),
                  onTryDemoMode: () => store.enterDemoMode(),
                  onOpenSettings: () => onNavigate(AppSection.settings),
                )
              else if (threeCol) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          TopFiveUpcomingCard(
                            exams: top5,
                            l10n: l10n,
                            countdownFormat:
                                store.settings.defaultCountdownFormat,
                            onTapExam: onOpenExamDetail,
                            onViewAll: () => onOpenExamsWithFilter('all'),
                          ),
                          const SizedBox(height: 16),
                          _NextStageAndDeadlinesRow(
                            l10n: l10n,
                            deadlines: deadlines,
                            nextStage: nextStage,
                            findExam: store.findExamById,
                            onTapExam: onOpenExamDetail,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          if (nextExam != null) ...[
                            _NextExamHeroCard(
                              exam: nextExam,
                              l10n: l10n,
                              countdownFormat:
                                  store.settings.defaultCountdownFormat,
                              onTap: () => onOpenExamDetail(nextExam),
                            ),
                            const SizedBox(height: 16),
                          ],
                          _QuickActionsCard(
                            l10n: l10n,
                            onAddExam: onAddExam,
                            onNavigate: onNavigate,
                          ),
                          const SizedBox(height: 16),
                          _PreparationProgressCard(
                            progress: progress,
                            l10n: l10n,
                            onTap: () => onNavigate(AppSection.notesPlanner),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          _TodaysRemindersCard(
                            l10n: l10n,
                            remindersCount: todaysReminders.length,
                            titles:
                                todaysReminders.map((r) => r.title).toList(),
                            onTap: () => onNavigate(AppSection.reminders),
                          ),
                          const SizedBox(height: 16),
                          _RecentActivityCard(
                            l10n: l10n,
                            activities: activities,
                            onTapExamId: (id) {
                              final ex = store.findExamById(id);
                              if (ex != null) onOpenExamDetail(ex);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ] else if (twoCol) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        children: [
                          TopFiveUpcomingCard(
                            exams: top5,
                            l10n: l10n,
                            countdownFormat:
                                store.settings.defaultCountdownFormat,
                            onTapExam: onOpenExamDetail,
                            onViewAll: () => onOpenExamsWithFilter('all'),
                          ),
                          const SizedBox(height: 16),
                          _NextStageAndDeadlinesRow(
                            l10n: l10n,
                            deadlines: deadlines,
                            nextStage: nextStage,
                            findExam: store.findExamById,
                            onTapExam: onOpenExamDetail,
                            vertical: w < 900,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _QuickActionsCard(
                            l10n: l10n,
                            onAddExam: onAddExam,
                            onNavigate: onNavigate,
                          ),
                          const SizedBox(height: 16),
                          if (nextExam != null) ...[
                            _NextExamHeroCard(
                              exam: nextExam,
                              l10n: l10n,
                              countdownFormat:
                                  store.settings.defaultCountdownFormat,
                              onTap: () => onOpenExamDetail(nextExam),
                            ),
                            const SizedBox(height: 16),
                          ],
                          _PreparationProgressCard(
                            progress: progress,
                            l10n: l10n,
                            onTap: () => onNavigate(AppSection.notesPlanner),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _TodaysRemindersCard(
                        l10n: l10n,
                        remindersCount: todaysReminders.length,
                        titles: todaysReminders.map((r) => r.title).toList(),
                        onTap: () => onNavigate(AppSection.reminders),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _RecentActivityCard(
                        l10n: l10n,
                        activities: activities,
                        onTapExamId: (id) {
                          final ex = store.findExamById(id);
                          if (ex != null) onOpenExamDetail(ex);
                        },
                      ),
                    ),
                  ],
                ),
              ] else ...[
                TopFiveUpcomingCard(
                  exams: top5,
                  l10n: l10n,
                  countdownFormat: store.settings.defaultCountdownFormat,
                  onTapExam: onOpenExamDetail,
                  onViewAll: () => onOpenExamsWithFilter('all'),
                  compact: true,
                ),
                const SizedBox(height: 16),
                if (nextExam != null) ...[
                  _NextExamHeroCard(
                    exam: nextExam,
                    l10n: l10n,
                    countdownFormat: store.settings.defaultCountdownFormat,
                    onTap: () => onOpenExamDetail(nextExam),
                  ),
                  const SizedBox(height: 16),
                ],
                _QuickActionsCard(
                  l10n: l10n,
                  onAddExam: onAddExam,
                  onNavigate: onNavigate,
                ),
                const SizedBox(height: 16),
                _PreparationProgressCard(
                  progress: progress,
                  l10n: l10n,
                  onTap: () => onNavigate(AppSection.notesPlanner),
                ),
                const SizedBox(height: 16),
                _NextStageAndDeadlinesRow(
                  l10n: l10n,
                  deadlines: deadlines,
                  nextStage: nextStage,
                  findExam: store.findExamById,
                  onTapExam: onOpenExamDetail,
                  vertical: true,
                ),
                const SizedBox(height: 16),
                _TodaysRemindersCard(
                  l10n: l10n,
                  remindersCount: todaysReminders.length,
                  titles: todaysReminders.map((r) => r.title).toList(),
                  onTap: () => onNavigate(AppSection.reminders),
                ),
                const SizedBox(height: 16),
                _RecentActivityCard(
                  l10n: l10n,
                  activities: activities,
                  onTapExamId: (id) {
                    final ex = store.findExamById(id);
                    if (ex != null) onOpenExamDetail(ex);
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _showHowItWorksDialog(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const PhaseCueLogo(size: 28, showText: false),
            const SizedBox(width: 10),
            Expanded(child: Text(l10n.tr('howItWorks'))),
          ],
        ),
        content: SingleChildScrollView(child: Text(l10n.tr('howItWorksBody'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.tr('close')),
          ),
        ],
      ),
    );
  }
}

class _OfflineBadgePill extends StatelessWidget {
  const _OfflineBadgePill({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final successFg = context.pcSuccessText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.confirmed.withValues(alpha: context.isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.confirmed.withValues(alpha: context.isDark ? 0.5 : 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.offline_bolt_rounded, size: 13, color: successFg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              l10n.tr('offlineModeBadge'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: successFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextExamHeroCard extends StatelessWidget {
  const _NextExamHeroCard({
    required this.exam,
    required this.l10n,
    required this.countdownFormat,
    required this.onTap,
  });

  final Exam exam;
  final AppLocalizations l10n;
  final String countdownFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AuroraHeroBanner(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('nextExamCountdown'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.pcAccentText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge.examStatus(exam.status, l10n, compact: true),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                exam.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              LiveCountdownRing(
                targetDate: exam.examDate,
                l10n: l10n,
                format: countdownFormat,
                subtitle: exam.organization,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.l10n,
    required this.onAddExam,
    required this.onNavigate,
  });

  final AppLocalizations l10n;
  final VoidCallback onAddExam;
  final void Function(AppSection section) onNavigate;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.add_circle_outline_rounded, l10n.tr('addNewExam'), onAddExam),
      (
        Icons.widgets_outlined,
        l10n.tr('navWidgets'),
        () => onNavigate(AppSection.widgets)
      ),
      (
        Icons.notifications_none_rounded,
        l10n.tr('navReminders'),
        () => onNavigate(AppSection.reminders)
      ),
      (
        Icons.folder_copy_outlined,
        l10n.tr('navDocuments'),
        () => onNavigate(AppSection.documents)
      ),
      (
        Icons.edit_note_rounded,
        l10n.tr('navNotesPlanner'),
        () => onNavigate(AppSection.notesPlanner)
      ),
      (
        Icons.analytics_outlined,
        l10n.tr('navResultsAnalytics'),
        () => onNavigate(AppSection.resultsAnalytics)
      ),
      (
        Icons.backup_outlined,
        l10n.tr('navBackupRestore'),
        () => onNavigate(AppSection.backupRestore)
      ),
      (
        Icons.calendar_month_outlined,
        l10n.tr('navCalendar'),
        () => onNavigate(AppSection.calendar)
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr('quickActions'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: actions.map((a) {
              return ActionChip(
                avatar: Icon(a.$1, size: 17, color: context.pcAccentText),
                label: Text(a.$2, style: const TextStyle(fontSize: 12.5)),
                onPressed: a.$3,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _PreparationProgressCard extends StatelessWidget {
  const _PreparationProgressCard({
    required this.progress,
    required this.l10n,
    required this.onTap,
  });

  final double progress;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 7,
                      backgroundColor: context.pcElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.pcPrimary,
                      ),
                    ),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$pct%',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: context.pcTextPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('preparationProgress'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.tr('overallProgress'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextStageAndDeadlinesRow extends StatelessWidget {
  const _NextStageAndDeadlinesRow({
    required this.l10n,
    required this.deadlines,
    required this.nextStage,
    required this.findExam,
    required this.onTapExam,
    this.vertical = false,
  });

  final AppLocalizations l10n;
  final List<Exam> deadlines;
  final ExamStage? nextStage;
  final Exam? Function(String id) findExam;
  final void Function(Exam exam) onTapExam;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final deadlinesWidget = Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('upcomingDeadlines'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (deadlines.isEmpty)
              Text(
                l10n.tr('noUpcomingDeadlines'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...deadlines.map((e) {
                final c = CountdownBreakdown.compute(e.appLastDate!);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(DateFormatter.formatDate(e.appLastDate, l10n)),
                  trailing: StatusBadge(
                    label: DateFormatter.formatDaysRemaining(
                        c.calendarDaysRemaining, l10n),
                    color: AppColors.gold,
                    compact: true,
                  ),
                  onTap: () => onTapExam(e),
                );
              }),
          ],
        ),
      ),
    );

    final nextStageWidget = Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('nextExamStage'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (nextStage == null || nextStage!.stageDate == null)
              Text(
                l10n.tr('noUpcomingStages'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Builder(builder: (_) {
                final stage = nextStage!;
                final stageDate = stage.stageDate!;
                final ex = findExam(stage.examId);
                final days = CountdownBreakdown.compute(stageDate)
                    .calendarDaysRemaining;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.flag_circle_rounded,
                    color: context.pcPrimary,
                  ),
                  title: Text(
                    stage.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    ex == null
                        ? DateFormatter.formatDate(stageDate, l10n)
                        : '${ex.name} • ${DateFormatter.formatDate(stageDate, l10n)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: StatusBadge(
                    label: DateFormatter.formatDaysRemaining(days, l10n),
                    color: AppColors.electricViolet,
                    compact: true,
                  ),
                  onTap: ex != null ? () => onTapExam(ex) : null,
                );
              }),
          ],
        ),
      ),
    );

    if (vertical) {
      return Column(
        children: [
          deadlinesWidget,
          const SizedBox(height: 16),
          nextStageWidget,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: deadlinesWidget),
        const SizedBox(width: 16),
        Expanded(child: nextStageWidget),
      ],
    );
  }
}

class _TodaysRemindersCard extends StatelessWidget {
  const _TodaysRemindersCard({
    required this.l10n,
    required this.remindersCount,
    required this.titles,
    required this.onTap,
  });

  final AppLocalizations l10n;
  final int remindersCount;
  final List<String> titles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('todaysReminders'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: '$remindersCount',
                    color: AppColors.electricViolet,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (titles.isEmpty)
                Text(
                  l10n.tr('noTodaysReminders'),
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                ...titles.take(4).map((t) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Icon(Icons.notifications_active_rounded,
                              size: 16, color: context.pcGoldText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({
    required this.l10n,
    required this.activities,
    required this.onTapExamId,
  });

  final AppLocalizations l10n;
  final List<ActivityItem> activities;
  final void Function(String examId) onTapExamId;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('recentActivity'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (activities.isEmpty)
              Text(
                l10n.tr('noRecentActivity'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...activities.take(4).map((a) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(a.icon, size: 18, color: context.pcAccentText),
                    title: Text(
                      a.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      a.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: a.examId == null ? null : () => onTapExamId(a.examId!),
                  )),
          ],
        ),
      ),
    );
  }
}

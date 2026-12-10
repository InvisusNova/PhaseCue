import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/l10n/app_localizations.dart';
import '../core/utils/countdown_engine.dart';
import '../core/utils/date_formatter.dart';
import '../data/models/exam.dart';
import '../data/models/exam_stage.dart';
import '../data/models/widget_config.dart';

/// Synchronizes PhaseCue local data, localized labels, Top 5 Upcoming Exams,
/// and custom widget configurations with native Android AppWidgets and iOS WidgetKit.
class HomeWidgetSyncService {
  HomeWidgetSyncService({this.testMode = false});

  final bool testMode;

  static const String iosAppGroupId = 'group.com.phasecue.widgets';

  static const List<String> androidProviders = [
    'PhaseCueTop5WidgetProvider',
    'PhaseCueCountdownWidgetProvider',
    'PhaseCueCalendarWidgetProvider',
    'PhaseCueProgressWidgetProvider',
  ];

  Future<void> syncAll({
    required List<Exam> allExams,
    required List<Exam> top5Exams,
    required Map<String, List<ExamStage>> stagesByExam,
    required List<WidgetConfig> widgetConfigs,
    required AppLocalizations l10n,
  }) async {
    if (testMode || kIsWeb) return;
    if (!(Platform.isAndroid || Platform.isIOS)) return;

    try {
      if (Platform.isIOS) {
        await HomeWidget.setAppGroupId(iosAppGroupId);
      }

      final now = DateTime.now();

      // 1. Top 5 Upcoming Exams serialized payload (respects active language!)
      final top5List = top5Exams.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final exam = entry.value;
        final c = CountdownBreakdown.compute(exam.examDate!, now: now);
        return {
          'serial': idx.toString().padLeft(2, '0'),
          'id': exam.id,
          'name': exam.name,
          'dateText': DateFormatter.formatDate(exam.examDate, l10n),
          'daysLeft': c.calendarDaysRemaining,
          'daysText': DateFormatter.formatDaysRemaining(
              c.calendarDaysRemaining, l10n),
          'status': exam.status,
          'statusLabel': l10n.statusLabel(exam.status),
        };
      }).toList();

      // 2. Next Single Exam payload
      final nextExam = top5Exams.isNotEmpty ? top5Exams.first : null;
      final nextExamPayload = nextExam == null
          ? <String, dynamic>{'hasExam': false}
          : <String, dynamic>{
              'hasExam': true,
              'id': nextExam.id,
              'name': nextExam.name,
              'dateText': DateFormatter.formatDate(nextExam.examDate, l10n),
              'daysLeft': CountdownBreakdown.compute(nextExam.examDate!, now: now)
                  .calendarDaysRemaining,
              'daysText': DateFormatter.formatDaysRemaining(
                  CountdownBreakdown.compute(nextExam.examDate!, now: now)
                      .calendarDaysRemaining,
                  l10n),
              'statusLabel': l10n.statusLabel(nextExam.status),
            };

      // 3. Stage progress summary for next or configured exam
      final progressExam = nextExam ?? (allExams.isNotEmpty ? allExams.first : null);
      final stages = progressExam != null
          ? (stagesByExam[progressExam.id] ?? const <ExamStage>[])
          : const <ExamStage>[];
      final completedStages = stages.where((s) => s.isCompleted).length;
      final stageSummary = {
        'hasExam': progressExam != null,
        'examId': progressExam?.id ?? '',
        'examName': progressExam?.name ?? '',
        'completedCount': completedStages,
        'totalCount': stages.length,
        'percent': stages.isEmpty
            ? 0
            : ((completedStages / stages.length) * 100).round(),
        'nextStageName': stages
            .where((s) => !s.isCompleted)
            .map((s) => s.title)
            .firstOrNull ?? '',
      };

      // 4. Status counts summary for Calendar / Status widgets
      final statusCounts = {
        'total': allExams.length,
        'upcoming': allExams.where((e) => e.status == 'upcoming' || e.status == 'confirmed').length,
        'ongoing': allExams.where((e) => e.status == 'ongoing').length,
        'completed': allExams.where((e) => e.status == 'completed').length,
        'postponed': allExams.where((e) => e.status == 'postponed').length,
        'cancelled': allExams.where((e) => e.status == 'cancelled').length,
      };

      final payload = {
        'language': l10n.locale.languageCode,
        'updatedAt': now.toIso8601String(),
        'strings': {
          'appName': 'PhaseCue',
          'top5Title': l10n.tr('top5Title'),
          'top5Empty': l10n.tr('top5Empty'),
          'daysLeft': l10n.tr('daysLeft'),
          'today': l10n.tr('today'),
          'noExamsYet': l10n.tr('noExamsYet'),
          'nextExamCountdown': l10n.tr('nextExamCountdown'),
          'examCalendar': l10n.tr('examCalendar'),
          'overallProgress': l10n.tr('overallProgress'),
          'stagesCompletedOf': l10n.tr('stagesCompletedOf'),
          'totalExams': l10n.tr('totalExams'),
          'upcomingExams': l10n.tr('upcomingExams'),
          'ongoingExams': l10n.tr('ongoingExams'),
        },
        'top5': top5List,
        'nextExam': nextExamPayload,
        'stageProgress': stageSummary,
        'statusCounts': statusCounts,
        'widgetConfigs': widgetConfigs.map((w) => w.toJson()).toList(),
      };

      await HomeWidget.saveWidgetData<String>(
        'phasecue_widget_state',
        jsonEncode(payload),
      );
      await HomeWidget.saveWidgetData<String>(
        'phasecue_locale',
        l10n.locale.languageCode,
      );

      for (final provider in androidProviders) {
        await HomeWidget.updateWidget(
          name: provider,
          androidName: provider,
          iOSName: 'PhaseCueWidget',
        );
      }
    } catch (_) {
      // Widget syncing must never crash core offline workflows.
    }
  }

  Future<Uri?> getInitialLaunchUri() async {
    if (testMode || kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return null;
    }
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget();
    } catch (_) {
      return null;
    }
  }

  Stream<Uri?> get widgetClicked {
    if (testMode || kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return const Stream<Uri?>.empty();
    }
    return HomeWidget.widgetClicked;
  }
}

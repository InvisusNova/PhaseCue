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

  static String? _nativeSlotForWidgetType(String widgetType) {
    switch (widgetType) {
      case 'top5Upcoming':
        return 'top5';
      case 'nextExamCountdown':
      case 'singleCountdown':
      case 'detailedCountdown':
      case 'admitCardCountdown':
        return 'countdown';
      case 'calendarWidget':
        return 'calendar';
      case 'stageProgress':
        return 'progress';
      default:
        return null;
    }
  }

  /// Builds the serialized JSON payload consumed by Android AppWidgets and iOS WidgetKit.
  @visibleForTesting
  static Map<String, dynamic> buildPayload({
    required List<Exam> allExams,
    required List<Exam> top5Exams,
    required Map<String, List<ExamStage>> stagesByExam,
    required List<WidgetConfig> widgetConfigs,
    required AppLocalizations l10n,
    String themePreference = 'dark',
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final activeExams =
        allExams.where((e) => !e.isArchived).toList(growable: false);

    // 1. Top 5 Upcoming Exams serialized payload (respects active language!)
    final top5List = top5Exams.asMap().entries.map((entry) {
      final idx = entry.key + 1;
      final exam = entry.value;
      final c = exam.examDate != null
          ? CountdownBreakdown.compute(exam.examDate!, now: refNow)
          : null;
      return {
        'serial': idx.toString().padLeft(2, '0'),
        'id': exam.id,
        'name': exam.name,
        'examDateIso': exam.examDate?.toIso8601String() ?? '',
        'dateText': DateFormatter.formatDate(exam.examDate, l10n),
        'daysLeft': c?.calendarDaysRemaining ?? 0,
        'daysText': c != null
            ? DateFormatter.formatDaysRemaining(c.calendarDaysRemaining, l10n)
            : l10n.tr('dateNotSet'),
        'status': exam.status,
        'statusLabel': l10n.statusLabel(exam.status),
      };
    }).toList();

    // 2. Next Single Exam payload
    final nextExam = top5Exams.isNotEmpty ? top5Exams.first : null;
    final nextC = nextExam?.examDate != null
        ? CountdownBreakdown.compute(nextExam!.examDate!, now: refNow)
        : null;
    final nextExamPayload = nextExam == null
        ? <String, dynamic>{'hasExam': false}
        : <String, dynamic>{
            'hasExam': true,
            'id': nextExam.id,
            'name': nextExam.name,
            'examDateIso': nextExam.examDate?.toIso8601String() ?? '',
            'dateText': DateFormatter.formatDate(nextExam.examDate, l10n),
            'daysLeft': nextC?.calendarDaysRemaining ?? 0,
            'daysText': nextC != null
                ? DateFormatter.formatDaysRemaining(
                    nextC.calendarDaysRemaining,
                    l10n,
                  )
                : l10n.tr('dateNotSet'),
            'statusLabel': l10n.statusLabel(nextExam.status),
          };

    // 3. Stage progress summary for next or configured exam
    final progressExam =
        nextExam ?? (activeExams.isNotEmpty ? activeExams.first : null);
    final stages = progressExam != null
        ? (List<ExamStage>.from(
            stagesByExam[progressExam.id] ?? const <ExamStage>[],
          )..sort((a, b) => a.stageOrder.compareTo(b.stageOrder)))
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
      'nextStageName':
          stages.where((s) => !s.isCompleted).map((s) => s.title).firstOrNull ??
              '',
    };

    // 4. Status counts summary for Calendar / Status widgets
    final statusCounts = {
      'total': activeExams.length,
      'upcoming': activeExams
          .where((e) =>
              e.status == 'upcoming' ||
              e.status == 'confirmed' ||
              e.status == 'tentative' ||
              e.status == 'dateAwaited')
          .length,
      'ongoing': activeExams.where((e) => e.status == 'ongoing').length,
      'completed': activeExams.where((e) => e.status == 'completed').length,
      'postponed': activeExams.where((e) => e.status == 'postponed').length,
      'cancelled': activeExams.where((e) => e.status == 'cancelled').length,
    };

    // 5. Latest saved WidgetConfig styling keyed by native widget slot
    final configBySlot = <String, Map<String, dynamic>>{};
    final sortedConfigs = List<WidgetConfig>.from(widgetConfigs)
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    for (final cfg in sortedConfigs) {
      final slot = _nativeSlotForWidgetType(cfg.widgetType);
      if (slot == null) continue;
      configBySlot[slot] = {
        'id': cfg.id,
        'title': cfg.title,
        'widgetType': cfg.widgetType,
        'themeMode': cfg.themeMode,
        'accentHex': cfg.accentColorHex,
        'countdownFormat': cfg.countdownFormat,
        'layoutStyle': cfg.layoutStyle,
        'showStatus': cfg.showStatus,
        'showDates': cfg.showDates,
        'showRemainingDays': cfg.showRemainingDays,
      };
    }

    return {
      'language': l10n.locale.languageCode,
      'themeMode': themePreference,
      'updatedAt': refNow.toIso8601String(),
      'strings': {
        'appName': 'PhaseCue',
        'top5Title': l10n.tr('top5Title'),
        'top5Empty': l10n.tr('top5Empty'),
        'daysLeft': l10n.tr('daysLeft'),
        'today': l10n.tr('today'),
        'pastLabel': l10n.tr('past'),
        'dayUnitShort': l10n.tr('shortDay'),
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
      'widgetConfigByType': configBySlot,
      'widgetConfigs': widgetConfigs.map((w) => w.toJson()).toList(),
    };
  }

  Future<void> syncAll({
    required List<Exam> allExams,
    required List<Exam> top5Exams,
    required Map<String, List<ExamStage>> stagesByExam,
    required List<WidgetConfig> widgetConfigs,
    required AppLocalizations l10n,
    String themePreference = 'dark',
  }) async {
    if (testMode || kIsWeb) return;
    if (!(Platform.isAndroid || Platform.isIOS)) return;

    try {
      if (Platform.isIOS) {
        await HomeWidget.setAppGroupId(iosAppGroupId);
      }

      final payload = buildPayload(
        allExams: allExams,
        top5Exams: top5Exams,
        stagesByExam: stagesByExam,
        widgetConfigs: widgetConfigs,
        l10n: l10n,
        themePreference: themePreference,
      );

      await HomeWidget.saveWidgetData<String>(
        'phasecue_widget_state',
        jsonEncode(payload),
      );
      await HomeWidget.saveWidgetData<String>(
        'phasecue_locale',
        l10n.locale.languageCode,
      );

      if (Platform.isAndroid) {
        for (final provider in androidProviders) {
          await HomeWidget.updateWidget(
            name: provider,
            androidName: provider,
          );
        }
      } else if (Platform.isIOS) {
        await HomeWidget.updateWidget(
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

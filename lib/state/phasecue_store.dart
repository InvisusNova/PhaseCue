import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/l10n/app_localizations.dart';
import '../core/utils/date_formatter.dart';
import '../data/db/database_helper.dart';
import '../data/models/app_settings.dart';
import '../data/models/backup_metadata.dart';
import '../data/models/calendar_event.dart';
import '../data/models/exam.dart';
import '../data/models/exam_history_entry.dart';
import '../data/models/exam_resource.dart';
import '../data/models/exam_result.dart';
import '../data/models/exam_stage.dart';
import '../data/models/local_document.dart';
import '../data/models/note_item.dart';
import '../data/models/reminder_item.dart';
import '../data/models/study_task.dart';
import '../data/models/widget_config.dart';
import '../data/repositories/phasecue_repository.dart';
import '../services/backup_service.dart';
import '../services/demo_mode_service.dart';
import '../services/file_storage_service.dart';
import '../services/home_widget_sync_service.dart';
import '../services/notification_service.dart';
import '../services/platform_service.dart';

class ActivityItem {
  const ActivityItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.icon,
    this.examId,
  });

  final String title;
  final String subtitle;
  final DateTime timestamp;
  final IconData icon;
  final String? examId;
}

class GlobalSearchResults {
  const GlobalSearchResults({
    this.exams = const [],
    this.stages = const [],
    this.resources = const [],
    this.documents = const [],
    this.notes = const [],
  });

  final List<Exam> exams;
  final List<ExamStage> stages;
  final List<ExamResource> resources;
  final List<LocalDocument> documents;
  final List<NoteItem> notes;

  bool get isEmpty =>
      exams.isEmpty &&
      stages.isEmpty &&
      resources.isEmpty &&
      documents.isEmpty &&
      notes.isEmpty;
}

/// Central reactive state store for PhaseCue.
class PhaseCueStore extends ChangeNotifier {
  PhaseCueStore({
    required PhaseCueRepository realRepository,
    required FileStorageService fileStorage,
    required this.notificationService,
    required this.homeWidgetSync,
    PlatformService? platformService,
  })  : _realRepository = realRepository,
        _activeRepository = realRepository,
        _realFileStorage = fileStorage,
        _activeFileStorage = fileStorage,
        platformService = platformService ??
            PlatformService(
              testMode:
                  notificationService.testMode || homeWidgetSync.testMode,
            ) {
    backupService = BackupService(
      repository: _realRepository,
      fileStorage: _activeFileStorage,
    );
  }

  final PhaseCueRepository _realRepository;
  PhaseCueRepository _activeRepository;
  DatabaseHelper? _demoHelper;

  final FileStorageService _realFileStorage;
  FileStorageService _activeFileStorage;
  Directory? _demoTempDir;
  FileStorageService get fileStorage => _activeFileStorage;

  final NotificationService notificationService;
  final HomeWidgetSyncService homeWidgetSync;
  final PlatformService platformService;
  late BackupService backupService;

  bool get isNotificationSchedulingSupported =>
      notificationService.supportsScheduledNotifications;
  bool get isLinuxNotificationLimited => notificationService.isLinuxLimited;

  final _uuid = const Uuid();
  final _rng = Random();
  StreamSubscription<Uri?>? _widgetClickSub;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  bool _isDemoMode = false;
  bool get isDemoMode => _isDemoMode;

  String? _pendingExamId;
  String? get pendingExamId => _pendingExamId;

  String? _pendingSection;
  String? get pendingSection => _pendingSection;

  String? consumePendingExamId() {
    final id = _pendingExamId;
    _pendingExamId = null;
    return id;
  }

  String? consumePendingSection() {
    final sec = _pendingSection;
    _pendingSection = null;
    return sec;
  }

  void handleNotificationPayload(String? payload) {
    final trimmed = payload?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      _pendingExamId = trimmed;
      notifyListeners();
    }
  }

  void handleDeepLinkUri(Uri? uri) {
    if (uri == null) return;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (uri.host == 'exam' && segments.isNotEmpty) {
      _pendingExamId = segments.first;
      notifyListeners();
    } else if (uri.host == 'section' && segments.isNotEmpty) {
      _pendingSection = segments.first;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    _demoHelper?.close();
    final dir = _demoTempDir;
    _demoTempDir = null;
    if (dir != null) {
      unawaited(dir.delete(recursive: true).catchError((_) => dir));
    }
    super.dispose();
  }

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;
  AppLocalizations get l10n => AppLocalizations(_settings.locale);

  List<Exam> _exams = const [];
  List<ExamStage> _stages = const [];
  List<ExamResource> _resources = const [];
  List<LocalDocument> _documents = const [];
  List<ReminderItem> _reminders = const [];
  List<NotificationHistoryItem> _notificationHistory = const [];
  List<CalendarEvent> _calendarEvents = const [];
  List<NoteItem> _notes = const [];
  List<StudyTask> _studyTasks = const [];
  List<ExamResult> _results = const [];
  List<WidgetConfig> _widgetConfigs = const [];
  List<ExamHistoryEntry> _history = const [];
  List<BackupMetadata> _backupHistory = const [];

  List<Exam> get exams => _exams;
  List<ExamStage> get stages => _stages;
  List<ExamResource> get resources => _resources;
  List<LocalDocument> get documents => _documents;
  List<ReminderItem> get reminders => _reminders;
  List<NotificationHistoryItem> get notificationHistory => _notificationHistory;
  List<CalendarEvent> get calendarEvents => _calendarEvents;
  List<NoteItem> get notes => _notes;
  List<StudyTask> get studyTasks => _studyTasks;
  List<ExamResult> get results => _results;
  List<WidgetConfig> get widgetConfigs => _widgetConfigs;
  List<ExamHistoryEntry> get history => _history;
  List<BackupMetadata> get backupHistory => _backupHistory;

  PhaseCueRepository get activeRepository => _activeRepository;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    await notificationService.initialize(
      onSelectNotification: handleNotificationPayload,
    );
    _settings = await _realRepository.loadSettings();
    await platformService.syncWindowTheme(_settings.themePreference);
    await reloadAll();

    await platformService.initialize(onDeepLink: handleDeepLinkUri);
    final launchPayload = await notificationService.getLaunchPayload();
    if (launchPayload != null && launchPayload.trim().isNotEmpty) {
      _pendingExamId = launchPayload.trim();
    }
    final launchUri = await homeWidgetSync.getInitialLaunchUri();
    if (launchUri != null) {
      handleDeepLinkUri(launchUri);
    }
    _widgetClickSub ??=
        homeWidgetSync.widgetClicked.listen(handleDeepLinkUri);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> reloadAll() async {
    _exams = await _activeRepository.getAllExams();
    _stages = await _activeRepository.getAllStages();
    _resources = await _activeRepository.getAllResources();
    _documents = await _activeRepository.getAllDocuments();
    _reminders = await _activeRepository.getAllReminders();
    _notificationHistory = await _activeRepository.getNotificationHistory();
    _calendarEvents = await _activeRepository.getAllCalendarEvents();
    _notes = await _activeRepository.getAllNotes();
    _studyTasks = await _activeRepository.getAllStudyTasks();
    _results = await _activeRepository.getAllResults();
    _widgetConfigs = await _activeRepository.getAllWidgetConfigs();
    _history = await _activeRepository.getAllHistory();
    _backupHistory = await _realRepository.getBackupHistory();

    await _syncNativeWidgets();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // COMPUTED METRICS & TOP 5 UPCOMING EXAMS
  // ---------------------------------------------------------------------------

  List<Exam> get activeExams => _exams.where((e) => !e.isArchived).toList();

  int get totalExamsCount => activeExams.length;

  int get upcomingCount => activeExams
      .where((e) =>
          e.status == 'upcoming' ||
          e.status == 'confirmed' ||
          e.status == 'tentative' ||
          e.status == 'dateAwaited')
      .length;

  int get ongoingCount =>
      activeExams.where((e) => e.status == 'ongoing').length;

  int get completedCount =>
      activeExams.where((e) => e.status == 'completed').length;

  int get postponedCount =>
      activeExams.where((e) => e.status == 'postponed').length;

  int get cancelledCount =>
      activeExams.where((e) => e.status == 'cancelled').length;

  /// Top 5 Upcoming Exams sorted strictly ascending by next examination date.
  /// Excludes archived, user-excluded, completed, cancelled, and dateless exams.
  List<Exam> top5UpcomingExams({DateTime? now}) {
    final current = now ?? DateTime.now();
    final todayStart = DateTime(current.year, current.month, current.day);

    final eligible = _exams.where((e) {
      if (!e.isEligibleForTop5) return false;
      final d = e.examDate!;
      final examDay = DateTime(d.year, d.month, d.day);
      return !examDay.isBefore(todayStart);
    }).toList();

    eligible.sort((a, b) => a.examDate!.compareTo(b.examDate!));
    return eligible.take(5).toList();
  }

  Exam? get nextUpcomingExam {
    final list = top5UpcomingExams();
    return list.isEmpty ? null : list.first;
  }

  List<Exam> get upcomingApplicationDeadlines {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final list = activeExams.where((e) {
      if (e.status == 'completed' || e.status == 'cancelled') return false;
      final d = e.appLastDate;
      if (d == null) return false;
      final dayOnly = DateTime(d.year, d.month, d.day);
      return !dayOnly.isBefore(todayStart);
    }).toList();
    list.sort((a, b) => a.appLastDate!.compareTo(b.appLastDate!));
    return list;
  }

  List<ReminderItem> get todaysReminders {
    final now = DateTime.now();
    return _reminders.where((r) {
      if (!r.isEnabled) return false;
      final d = r.scheduledAt;
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
  }

  ExamStage? get nextUpcomingStage {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final activeIds = activeExams
        .where((e) => e.status != 'completed' && e.status != 'cancelled')
        .map((e) => e.id)
        .toSet();
    final list = _stages.where((s) {
      if (s.isCompleted || !activeIds.contains(s.examId)) return false;
      final d = s.stageDate;
      if (d == null) return false;
      final dayOnly = DateTime(d.year, d.month, d.day);
      return !dayOnly.isBefore(todayStart);
    }).toList();
    list.sort((a, b) => a.stageDate!.compareTo(b.stageDate!));
    return list.isEmpty ? null : list.first;
  }

  double get overallPreparationProgress {
    final totalItems = _stages.length + _studyTasks.length;
    if (totalItems == 0) return 0.0;
    final doneItems = _stages.where((s) => s.isCompleted).length +
        _studyTasks.where((t) => t.isCompleted).length;
    return (doneItems / totalItems).clamp(0.0, 1.0);
  }

  List<ActivityItem> get recentActivities {
    final items = <ActivityItem>[];
    for (final e in _exams.take(8)) {
      items.add(ActivityItem(
        title: e.name,
        subtitle: '${e.organization.isNotEmpty ? "${e.organization} • " : ""}${l10n.statusLabel(e.status)}',
        timestamp: e.updatedAt,
        icon: Icons.event_note_rounded,
        examId: e.id,
      ));
    }
    for (final s in _stages.where((s) => s.isCompleted && s.completedAt != null)) {
      final ex = findExamById(s.examId);
      items.add(ActivityItem(
        title: s.title,
        subtitle: ex?.name ?? '',
        timestamp: s.completedAt!,
        icon: Icons.check_circle_rounded,
        examId: s.examId,
      ));
    }
    for (final r in _resources.take(5)) {
      items.add(ActivityItem(
        title: r.title,
        subtitle: l10n.resourceTypeLabel(r.resourceType),
        timestamp: r.dateAdded,
        icon: Icons.link_rounded,
        examId: r.examId,
      ));
    }
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items.take(6).toList();
  }

  Exam? findExamById(String id) {
    for (final e in _exams) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<ExamStage> stagesForExam(String examId) {
    final list = _stages.where((s) => s.examId == examId).toList();
    list.sort((a, b) => a.stageOrder.compareTo(b.stageOrder));
    return list;
  }

  List<ExamResource> resourcesForExam(String examId) =>
      _resources.where((r) => r.examId == examId).toList();

  List<LocalDocument> documentsForExam(String examId) =>
      _documents.where((d) => d.examId == examId).toList();

  List<ReminderItem> remindersForExam(String examId) =>
      _reminders.where((r) => r.examId == examId).toList();

  List<NoteItem> notesForExam(String examId) =>
      _notes.where((n) => n.examId == examId).toList();

  List<StudyTask> tasksForExam(String examId) =>
      _studyTasks.where((t) => t.examId == examId).toList();

  List<ExamResult> resultsForExam(String examId) =>
      _results.where((r) => r.examId == examId).toList();

  List<ExamHistoryEntry> historyForExam(String examId) =>
      _history.where((h) => h.examId == examId).toList();

  // ---------------------------------------------------------------------------
  // GLOBAL OFFLINE SEARCH
  // ---------------------------------------------------------------------------

  GlobalSearchResults globalSearch(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const GlobalSearchResults();

    final matchedExams = _exams.where((e) {
      final dateStr =
          DateFormatter.formatDate(e.examDate, l10n).toLowerCase();
      final appLastStr =
          DateFormatter.formatDate(e.appLastDate, l10n).toLowerCase();
      return e.name.toLowerCase().contains(q) ||
          e.organization.toLowerCase().contains(q) ||
          e.department.toLowerCase().contains(q) ||
          e.advtNumber.toLowerCase().contains(q) ||
          e.notificationNumber.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q) ||
          e.city.toLowerCase().contains(q) ||
          dateStr.contains(q) ||
          appLastStr.contains(q);
    }).toList();

    final matchedStages = _stages.where((s) {
      final d = DateFormatter.formatDate(s.stageDate, l10n).toLowerCase();
      return s.title.toLowerCase().contains(q) ||
          s.venue.toLowerCase().contains(q) ||
          s.notes.toLowerCase().contains(q) ||
          d.contains(q);
    }).toList();

    final matchedResources = _resources.where((r) {
      return r.title.toLowerCase().contains(q) ||
          r.url.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q) ||
          r.personalNotes.toLowerCase().contains(q);
    }).toList();

    final matchedDocs = _documents.where((d) {
      return d.title.toLowerCase().contains(q) ||
          d.fileName.toLowerCase().contains(q) ||
          d.notes.toLowerCase().contains(q);
    }).toList();

    final matchedNotes = _notes.where((n) {
      return n.title.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q);
    }).toList();

    return GlobalSearchResults(
      exams: matchedExams,
      stages: matchedStages,
      resources: matchedResources,
      documents: matchedDocs,
      notes: matchedNotes,
    );
  }

  // ---------------------------------------------------------------------------
  // MUTATIONS
  // ---------------------------------------------------------------------------

  Future<void> saveExam(
    Exam exam, {
    List<ExamStage>? stages,
    String dateChangeReason = '',
    String dateChangeNotes = '',
  }) async {
    final existing = findExamById(exam.id);
    ExamHistoryEntry? historyEntry;
    if (existing != null && existing.examDate != exam.examDate) {
      historyEntry = ExamHistoryEntry(
        id: _uuid.v4(),
        examId: exam.id,
        previousDate: existing.examDate,
        newDate: exam.examDate,
        changeDate: DateTime.now(),
        reason: dateChangeReason,
        notes: dateChangeNotes,
      );
    }
    await _activeRepository.upsertExam(
      exam,
      stages: stages,
      historyEntry: historyEntry,
    );
    if (existing != null &&
        existing.examDate != null &&
        exam.examDate != null &&
        existing.examDate != exam.examDate) {
      final delta = exam.examDate!.difference(existing.examDate!);
      for (final r in remindersForExam(exam.id)) {
        if (!r.isEnabled ||
            r.category.contains('application') ||
            r.offsetDays <= 0) {
          continue;
        }
        final shifted = r.copyWith(scheduledAt: r.scheduledAt.add(delta));
        await _activeRepository.upsertReminder(shifted);
        if (!_isDemoMode) {
          await notificationService.syncReminder(
            reminder: shifted,
            exam: exam,
            l10n: l10n,
          );
        }
      }
    }
    await reloadAll();
  }

  Future<void> deleteExam(String examId) async {
    if (!_isDemoMode) {
      final examReminders = remindersForExam(examId);
      for (final r in examReminders) {
        await notificationService.cancelReminder(r.notificationId);
      }
    }
    final examDocs = documentsForExam(examId);
    final docPaths = <String>{};
    for (final doc in examDocs) {
      if (doc.filePath.isNotEmpty) {
        docPaths.add(doc.filePath);
        await fileStorage.deleteLocalFile(doc.filePath);
      }
    }
    final examResources = resourcesForExam(examId);
    for (final res in examResources) {
      final path = res.localFilePath;
      if (path != null && path.isNotEmpty && !docPaths.contains(path)) {
        await fileStorage.deleteLocalFile(path);
      }
    }
    await _activeRepository.deleteExam(examId);
    await reloadAll();
  }

  Future<Exam> duplicateExam(Exam source) async {
    final newId = _uuid.v4();
    final now = DateTime.now();
    final copy = source.copyWith(
      id: newId,
      name: '${source.name} ${l10n.tr('copySuffix')}',
      isFavorite: false,
      createdAt: now,
      updatedAt: now,
    );
    final oldStages = stagesForExam(source.id);
    final newStages = oldStages
        .map((s) => s.copyWith(
              id: _uuid.v4(),
              examId: newId,
              isCompleted: false,
              clearCompletedAt: true,
              createdAt: now,
            ))
        .toList();
    final oldResources = resourcesForExam(source.id);
    await _activeRepository.upsertExam(copy, stages: newStages);
    for (final r in oldResources) {
      if (r.url.trim().isEmpty) continue;
      await _activeRepository.upsertResource(r.copyWith(
        id: _uuid.v4(),
        examId: newId,
        clearStageId: true,
        clearLocalFile: true,
        availabilityStatus: 'onlineLink',
        isFavorite: false,
        dateAdded: now,
      ));
    }
    await reloadAll();
    return copy;
  }

  Future<void> updateExamStatus(Exam exam, String newStatus) async {
    await saveExam(exam.copyWith(status: newStatus, updatedAt: DateTime.now()));
  }

  Future<void> toggleExamFavorite(Exam exam) async {
    await saveExam(
        exam.copyWith(isFavorite: !exam.isFavorite, updatedAt: DateTime.now()));
  }

  Future<void> toggleExamArchived(Exam exam) async {
    await saveExam(
        exam.copyWith(isArchived: !exam.isArchived, updatedAt: DateTime.now()));
  }

  Future<void> saveStage(ExamStage stage) async {
    await _activeRepository.upsertStage(stage);
    await reloadAll();
  }

  Future<void> toggleStageCompleted(ExamStage stage) async {
    final completed = !stage.isCompleted;
    await _activeRepository.upsertStage(stage.copyWith(
      isCompleted: completed,
      completedAt: completed ? DateTime.now() : null,
      clearCompletedAt: !completed,
    ));
    await reloadAll();
  }

  Future<void> deleteStage(String stageId) async {
    await _activeRepository.deleteStage(stageId);
    await reloadAll();
  }

  Future<void> reorderExamStages(String examId, int oldIndex, int newIndex) async {
    final list = List<ExamStage>.from(stagesForExam(examId));
    if (oldIndex < newIndex) newIndex--;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    await _activeRepository.reorderStages(list);
    await reloadAll();
  }

  Future<void> saveResource(ExamResource resource) async {
    await _activeRepository.upsertResource(resource);
    await reloadAll();
  }

  Future<void> deleteResource(String id) async {
    final target = _resources.where((r) => r.id == id).firstOrNull;
    final localPath = target?.localFilePath;
    if (localPath != null && localPath.isNotEmpty) {
      final referencedByDoc = _documents.any((d) => d.filePath == localPath);
      final referencedElsewhere =
          _resources.any((r) => r.id != id && r.localFilePath == localPath);
      if (!referencedByDoc && !referencedElsewhere) {
        await fileStorage.deleteLocalFile(localPath);
      }
    }
    await _activeRepository.deleteResource(id);
    await reloadAll();
  }

  Future<void> saveDocument(LocalDocument doc) async {
    await _activeRepository.upsertDocument(doc);
    await reloadAll();
  }

  Future<void> deleteDocument(LocalDocument doc) async {
    await _activeRepository.deleteDocument(doc.id);
    if (doc.filePath.isNotEmpty) {
      final referencedByDoc =
          _documents.any((d) => d.id != doc.id && d.filePath == doc.filePath);
      final referencedByResource = _resources.any(
        (r) => r.localDocumentId != doc.id && r.localFilePath == doc.filePath,
      );
      if (!referencedByDoc && !referencedByResource) {
        await fileStorage.deleteLocalFile(doc.filePath);
      }
    }
    await reloadAll();
  }

  int _allocateUniqueNotificationId() {
    final used = _reminders.map((r) => r.notificationId).toSet();
    int candidate;
    do {
      candidate = 100000 + _rng.nextInt(800000);
    } while (used.contains(candidate));
    return candidate;
  }

  Future<void> saveReminder(ReminderItem reminder) async {
    final withId = reminder.notificationId == 0
        ? reminder.copyWith(notificationId: _allocateUniqueNotificationId())
        : reminder;
    await _activeRepository.upsertReminder(withId);
    final exam = findExamById(withId.examId);
    if (!_isDemoMode) {
      final scheduled = await notificationService.syncReminder(
        reminder: withId,
        exam: exam,
        l10n: l10n,
      );
      if (withId.isEnabled) {
        final historyStatus = scheduled
            ? 'scheduled'
            : (notificationService.supportsScheduledNotifications
                ? 'failed'
                : 'inAppOnly');
        await _activeRepository.logNotificationHistory(
          NotificationHistoryItem(
            id: _uuid.v4(),
            reminderId: withId.id,
            examId: withId.examId,
            title: withId.title,
            body: exam?.name ?? '',
            triggeredAt: withId.scheduledAt,
            status: historyStatus,
          ),
        );
      }
    }
    await reloadAll();
  }

  Future<void> deleteReminder(ReminderItem reminder) async {
    if (!_isDemoMode) {
      await notificationService.cancelReminder(reminder.notificationId);
    }
    await _activeRepository.deleteReminder(reminder.id);
    await reloadAll();
  }

  Future<void> sendTestNotification() async {
    // Disjoint range [90000, 99999] from reminder IDs [100000, 899999].
    final id = 90000 + _rng.nextInt(10000);
    final title = l10n.isHindi
        ? 'PhaseCue परीक्षण अलर्ट'
        : 'PhaseCue Test Alert';
    final body = l10n.isHindi
        ? 'ऑफ़लाइन स्थानीय सूचनाएं सही ढंग से काम कर रही हैं।'
        : 'Offline local notifications are configured and working properly.';
    if (!_isDemoMode) {
      await notificationService.showInstantAlert(
        id: id,
        title: title,
        body: body,
        l10n: l10n,
      );
    }
    await _activeRepository.logNotificationHistory(
      NotificationHistoryItem(
        id: _uuid.v4(),
        title: title,
        body: body,
        triggeredAt: DateTime.now(),
        status: 'delivered',
      ),
    );
    await reloadAll();
  }

  Future<void> saveCalendarEvent(CalendarEvent event) async {
    await _activeRepository.upsertCalendarEvent(event);
    await reloadAll();
  }

  Future<void> deleteCalendarEvent(String id) async {
    await _activeRepository.deleteCalendarEvent(id);
    await reloadAll();
  }

  Future<void> saveNote(NoteItem note) async {
    await _activeRepository.upsertNote(note);
    await reloadAll();
  }

  Future<void> deleteNote(String id) async {
    await _activeRepository.deleteNote(id);
    await reloadAll();
  }

  Future<void> saveStudyTask(StudyTask task) async {
    await _activeRepository.upsertStudyTask(task);
    await reloadAll();
  }

  Future<void> deleteStudyTask(String id) async {
    await _activeRepository.deleteStudyTask(id);
    await reloadAll();
  }

  Future<void> saveResult(ExamResult result) async {
    await _activeRepository.upsertResult(result);
    await reloadAll();
  }

  Future<void> deleteResult(String id) async {
    await _activeRepository.deleteResult(id);
    await reloadAll();
  }

  Future<void> saveWidgetConfig(WidgetConfig config) async {
    await _activeRepository.upsertWidgetConfig(config);
    await reloadAll();
  }

  Future<void> deleteWidgetConfig(String id) async {
    await _activeRepository.deleteWidgetConfig(id);
    await reloadAll();
  }

  Future<void> duplicateWidgetConfig(WidgetConfig source) async {
    final now = DateTime.now();
    await saveWidgetConfig(source.copyWith(
      id: _uuid.v4(),
      title: '${source.title} ${l10n.tr('copySuffix')}',
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<void> applyBackupRestore(
    BackupBundle bundle, {
    required bool replaceExisting,
    Set<String> duplicateExamIds = const {},
  }) async {
    final previousReminders = List<ReminderItem>.from(_reminders);
    await backupService.applyRestore(
      bundle,
      replaceExisting: replaceExisting,
      duplicateExamIds: duplicateExamIds,
    );
    if (!_isDemoMode && replaceExisting) {
      await notificationService.cancelAllReminders(previousReminders);
    }
    await reloadAll();

    if (!_isDemoMode) {
      final examMap = {for (final e in _exams) e.id: e};
      await notificationService.rescheduleAll(
        reminders: _reminders,
        examById: examMap,
        l10n: l10n,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // SETTINGS, LANGUAGE SWITCHING, DEMO MODE & WIPE
  // ---------------------------------------------------------------------------

  Future<void> setLocaleCode(String code) async {
    final normalized = code == 'hi' ? 'hi' : 'en';
    _settings = _settings.copyWith(localeCode: normalized);
    if (!_isDemoMode) {
      await _realRepository.saveSettings(_settings);
    }
    notifyListeners();

    if (!_isDemoMode) {
      final examMap = {for (final e in _exams) e.id: e};
      await notificationService.rescheduleAll(
        reminders: _reminders,
        examById: examMap,
        l10n: l10n,
      );
      await _syncNativeWidgets();
    }
  }

  Future<void> setThemePreference(String themePref) async {
    _settings = _settings.copyWith(themePreference: themePref);
    if (!_isDemoMode) {
      await _realRepository.saveSettings(_settings);
    }
    await platformService.syncWindowTheme(themePref);
    notifyListeners();
    if (!_isDemoMode) {
      await _syncNativeWidgets();
    }
  }

  Future<void> setDefaultCountdownFormat(String format) async {
    _settings = _settings.copyWith(defaultCountdownFormat: format);
    if (!_isDemoMode) {
      await _realRepository.saveSettings(_settings);
    }
    notifyListeners();
  }

  Future<void> addCustomCategory(String category) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) return;
    if (_settings.customCategories.contains(trimmed)) return;
    _settings = _settings.copyWith(
      customCategories: [..._settings.customCategories, trimmed],
    );
    if (!_isDemoMode) {
      await _realRepository.saveSettings(_settings);
    }
    notifyListeners();
  }

  Future<void> clearAllLocalData() async {
    final paths = <String>{
      for (final doc in _documents)
        if (doc.filePath.isNotEmpty) doc.filePath,
      for (final res in _resources)
        if (res.localFilePath != null && res.localFilePath!.isNotEmpty)
          res.localFilePath!,
    };
    for (final path in paths) {
      await fileStorage.deleteLocalFile(path);
    }
    if (!_isDemoMode) {
      for (final r in _reminders) {
        await notificationService.cancelReminder(r.notificationId);
      }
    }
    await _activeRepository.clearAllUserData(keepSettings: true);
    await reloadAll();
  }

  Future<void> enterDemoMode() async {
    if (_isDemoMode) return;
    final env = await DemoModeService.createDemoEnvironment();
    _demoHelper = env.helper;
    _activeRepository = env.repo;
    if (!kIsWeb) {
      _demoTempDir = await Directory.systemTemp.createTemp('phasecue_demo_');
      _activeFileStorage = FileStorageService(customRootDir: _demoTempDir!.path);
    }
    backupService = BackupService(
      repository: _activeRepository,
      fileStorage: _activeFileStorage,
    );
    _isDemoMode = true;
    await reloadAll();
  }

  Future<void> exitDemoMode() async {
    if (!_isDemoMode) return;
    await _demoHelper?.close();
    _demoHelper = null;
    final demoDir = _demoTempDir;
    _demoTempDir = null;
    if (demoDir != null) {
      try {
        if (await demoDir.exists()) {
          await demoDir.delete(recursive: true);
        }
      } catch (_) {}
    }
    _activeRepository = _realRepository;
    _activeFileStorage = _realFileStorage;
    backupService = BackupService(
      repository: _realRepository,
      fileStorage: _realFileStorage,
    );
    _isDemoMode = false;
    _settings = await _realRepository.loadSettings();
    await reloadAll();
  }

  Future<void> syncWidgetsManually() async {
    await _syncNativeWidgets();
  }

  Future<void> _syncNativeWidgets() async {
    if (_isDemoMode) return;
    final stagesByExam = <String, List<ExamStage>>{};
    for (final s in _stages) {
      stagesByExam.putIfAbsent(s.examId, () => []).add(s);
    }
    for (final list in stagesByExam.values) {
      list.sort((a, b) => a.stageOrder.compareTo(b.stageOrder));
    }
    await homeWidgetSync.syncAll(
      allExams: _exams,
      top5Exams: top5UpcomingExams(),
      stagesByExam: stagesByExam,
      widgetConfigs: _widgetConfigs,
      l10n: l10n,
      themePreference: _settings.themePreference,
    );
  }
}

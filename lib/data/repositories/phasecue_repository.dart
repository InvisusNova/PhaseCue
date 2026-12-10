import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../db/database_helper.dart';
import '../models/app_settings.dart';
import '../models/backup_metadata.dart';
import '../models/calendar_event.dart';
import '../models/exam.dart';
import '../models/exam_history_entry.dart';
import '../models/exam_resource.dart';
import '../models/exam_result.dart';
import '../models/exam_stage.dart';
import '../models/local_document.dart';
import '../models/note_item.dart';
import '../models/reminder_item.dart';
import '../models/study_task.dart';
import '../models/widget_config.dart';

/// Transactional SQLite repository for all PhaseCue local data entities.
class PhaseCueRepository {
  PhaseCueRepository(this._helper);

  final DatabaseHelper _helper;

  Future<Database> get _db => _helper.database;

  // ---------------------------------------------------------------------------
  // EXAMS & HISTORY
  // ---------------------------------------------------------------------------

  Future<List<Exam>> getAllExams() async {
    final db = await _db;
    final rows = await db.query('exams', orderBy: 'created_at DESC');
    return rows.map(Exam.fromDbMap).toList();
  }

  Future<void> upsertExam(
    Exam exam, {
    List<ExamStage>? stages,
    ExamHistoryEntry? historyEntry,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'exams',
        exam.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (stages != null) {
        await txn.delete('exam_stages', where: 'exam_id = ?', whereArgs: [exam.id]);
        for (var i = 0; i < stages.length; i++) {
          final st = stages[i].copyWith(examId: exam.id, stageOrder: i);
          await txn.insert(
            'exam_stages',
            st.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      if (historyEntry != null) {
        await txn.insert(
          'exam_history',
          historyEntry.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteExam(String examId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('exams', where: 'id = ?', whereArgs: [examId]);
    });
  }

  Future<List<ExamHistoryEntry>> getAllHistory() async {
    final db = await _db;
    final rows = await db.query('exam_history', orderBy: 'change_date DESC');
    return rows.map(ExamHistoryEntry.fromDbMap).toList();
  }

  Future<void> addHistoryEntry(ExamHistoryEntry entry) async {
    final db = await _db;
    await db.insert(
      'exam_history',
      entry.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // STAGES
  // ---------------------------------------------------------------------------

  Future<List<ExamStage>> getAllStages() async {
    final db = await _db;
    final rows = await db.query('exam_stages', orderBy: 'stage_order ASC');
    return rows.map(ExamStage.fromDbMap).toList();
  }

  Future<void> upsertStage(ExamStage stage) async {
    final db = await _db;
    await db.insert(
      'exam_stages',
      stage.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteStage(String stageId) async {
    final db = await _db;
    await db.delete('exam_stages', where: 'id = ?', whereArgs: [stageId]);
  }

  Future<void> reorderStages(List<ExamStage> orderedStages) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < orderedStages.length; i++) {
        await txn.update(
          'exam_stages',
          {'stage_order': i},
          where: 'id = ?',
          whereArgs: [orderedStages[i].id],
        );
      }
    });
  }

  // ---------------------------------------------------------------------------
  // OFFICIAL LINKS & RESOURCES
  // ---------------------------------------------------------------------------

  Future<List<ExamResource>> getAllResources() async {
    final db = await _db;
    final rows = await db.query('exam_resources', orderBy: 'date_added DESC');
    return rows.map(ExamResource.fromDbMap).toList();
  }

  Future<void> upsertResource(ExamResource resource) async {
    final db = await _db;
    await db.insert(
      'exam_resources',
      resource.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteResource(String resourceId) async {
    final db = await _db;
    await db.delete('exam_resources', where: 'id = ?', whereArgs: [resourceId]);
  }

  // ---------------------------------------------------------------------------
  // LOCAL DOCUMENTS
  // ---------------------------------------------------------------------------

  Future<List<LocalDocument>> getAllDocuments() async {
    final db = await _db;
    final rows = await db.query('local_documents', orderBy: 'created_at DESC');
    return rows.map(LocalDocument.fromDbMap).toList();
  }

  Future<void> upsertDocument(LocalDocument doc) async {
    final db = await _db;
    await db.insert(
      'local_documents',
      doc.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteDocument(String docId) async {
    final db = await _db;
    await db.delete('local_documents', where: 'id = ?', whereArgs: [docId]);
  }

  // ---------------------------------------------------------------------------
  // REMINDERS & NOTIFICATION HISTORY
  // ---------------------------------------------------------------------------

  Future<List<ReminderItem>> getAllReminders() async {
    final db = await _db;
    final rows = await db.query('reminders', orderBy: 'scheduled_at ASC');
    return rows.map(ReminderItem.fromDbMap).toList();
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    final db = await _db;
    await db.insert(
      'reminders',
      reminder.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteReminder(String id) async {
    final db = await _db;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<NotificationHistoryItem>> getNotificationHistory() async {
    final db = await _db;
    final rows =
        await db.query('notification_history', orderBy: 'triggered_at DESC');
    return rows.map(NotificationHistoryItem.fromDbMap).toList();
  }

  Future<void> logNotificationHistory(NotificationHistoryItem item) async {
    final db = await _db;
    await db.insert(
      'notification_history',
      item.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // CALENDAR EVENTS
  // ---------------------------------------------------------------------------

  Future<List<CalendarEvent>> getAllCalendarEvents() async {
    final db = await _db;
    final rows = await db.query('calendar_events', orderBy: 'event_date ASC');
    return rows.map(CalendarEvent.fromDbMap).toList();
  }

  Future<void> upsertCalendarEvent(CalendarEvent event) async {
    final db = await _db;
    await db.insert(
      'calendar_events',
      event.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCalendarEvent(String id) async {
    final db = await _db;
    await db.delete('calendar_events', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // NOTES & STUDY TASKS
  // ---------------------------------------------------------------------------

  Future<List<NoteItem>> getAllNotes() async {
    final db = await _db;
    final rows = await db.query(
      'notes',
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(NoteItem.fromDbMap).toList();
  }

  Future<void> upsertNote(NoteItem note) async {
    final db = await _db;
    await db.insert(
      'notes',
      note.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteNote(String id) async {
    final db = await _db;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<StudyTask>> getAllStudyTasks() async {
    final db = await _db;
    final rows = await db.query(
      'study_tasks',
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(StudyTask.fromDbMap).toList();
  }

  Future<void> upsertStudyTask(StudyTask task) async {
    final db = await _db;
    await db.insert(
      'study_tasks',
      task.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteStudyTask(String id) async {
    final db = await _db;
    await db.delete('study_tasks', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // RESULTS
  // ---------------------------------------------------------------------------

  Future<List<ExamResult>> getAllResults() async {
    final db = await _db;
    final rows = await db.query('results', orderBy: 'created_at DESC');
    return rows.map(ExamResult.fromDbMap).toList();
  }

  Future<void> upsertResult(ExamResult result) async {
    final db = await _db;
    await db.insert(
      'results',
      result.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteResult(String id) async {
    final db = await _db;
    await db.delete('results', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // WIDGET CONFIGURATIONS
  // ---------------------------------------------------------------------------

  Future<List<WidgetConfig>> getAllWidgetConfigs() async {
    final db = await _db;
    final rows = await db.query('widget_configs', orderBy: 'updated_at DESC');
    return rows.map(WidgetConfig.fromDbMap).toList();
  }

  Future<void> upsertWidgetConfig(WidgetConfig config) async {
    final db = await _db;
    await db.insert(
      'widget_configs',
      config.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteWidgetConfig(String id) async {
    final db = await _db;
    await db.delete('widget_configs', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // APPLICATION SETTINGS
  // ---------------------------------------------------------------------------

  Future<AppSettings> loadSettings() async {
    final db = await _db;
    final rows = await db.query('app_settings');
    final map = <String, String>{};
    for (final row in rows) {
      map[row['key'] as String] = row['value'] as String;
    }

    final rawCats = map['custom_categories'];
    List<String> cats = [];
    if (rawCats != null && rawCats.isNotEmpty) {
      final decoded = jsonDecode(rawCats);
      if (decoded is List) {
        cats = decoded.map((e) => e.toString()).toList();
      }
    }

    return AppSettings(
      localeCode: map['locale_code'] ?? 'en',
      themePreference: map['theme_preference'] ?? 'dark',
      defaultCountdownFormat: map['default_countdown_format'] ?? 'daysHours',
      customCategories: cats,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await _db;
    final entries = <String, String>{
      'locale_code': settings.localeCode,
      'theme_preference': settings.themePreference,
      'default_countdown_format': settings.defaultCountdownFormat,
      'custom_categories': jsonEncode(settings.customCategories),
    };
    await db.transaction((txn) async {
      for (final e in entries.entries) {
        await txn.insert(
          'app_settings',
          {'key': e.key, 'value': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // ---------------------------------------------------------------------------
  // BACKUP METADATA & BULK CLEAR / RESTORE
  // ---------------------------------------------------------------------------

  Future<List<BackupMetadata>> getBackupHistory() async {
    final db = await _db;
    final rows = await db.query('backup_metadata', orderBy: 'created_at DESC');
    return rows.map(BackupMetadata.fromDbMap).toList();
  }

  Future<void> addBackupMetadata(BackupMetadata meta) async {
    final db = await _db;
    await db.insert(
      'backup_metadata',
      meta.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearAllUserData({bool keepSettings = true}) async {
    final db = await _db;
    await db.transaction((txn) async {
      const tables = [
        'exam_resources',
        'local_documents',
        'reminders',
        'notification_history',
        'calendar_events',
        'notes',
        'study_tasks',
        'results',
        'exam_history',
        'exam_stages',
        'exams',
        'widget_configs',
      ];
      for (final t in tables) {
        await txn.delete(t);
      }
      if (!keepSettings) {
        await txn.delete('app_settings');
      }
    });
  }

  /// Inserts an entire restored dataset in a single atomic transaction.
  Future<void> restoreDataset({
    required bool replaceExisting,
    required List<Exam> exams,
    required List<ExamStage> stages,
    required List<ExamResource> resources,
    required List<LocalDocument> documents,
    required List<ReminderItem> reminders,
    required List<CalendarEvent> events,
    required List<NoteItem> notes,
    required List<StudyTask> tasks,
    required List<ExamResult> results,
    required List<WidgetConfig> widgets,
    required List<ExamHistoryEntry> history,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (replaceExisting) {
        const tables = [
          'exam_resources',
          'local_documents',
          'reminders',
          'calendar_events',
          'notes',
          'study_tasks',
          'results',
          'exam_history',
          'exam_stages',
          'exams',
          'widget_configs',
        ];
        for (final t in tables) {
          await txn.delete(t);
        }
      }

      for (final item in exams) {
        await txn.insert('exams', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in stages) {
        await txn.insert('exam_stages', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in documents) {
        await txn.insert('local_documents', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in resources) {
        await txn.insert('exam_resources', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in reminders) {
        await txn.insert('reminders', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in events) {
        await txn.insert('calendar_events', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in notes) {
        await txn.insert('notes', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in tasks) {
        await txn.insert('study_tasks', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in results) {
        await txn.insert('results', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in widgets) {
        await txn.insert('widget_configs', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in history) {
        await txn.insert('exam_history', item.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}

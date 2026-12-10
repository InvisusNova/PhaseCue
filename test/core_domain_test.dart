import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:phasecue/core/l10n/strings_en.dart';
import 'package:phasecue/core/l10n/strings_hi.dart';
import 'package:phasecue/core/utils/countdown_engine.dart';
import 'package:phasecue/core/utils/url_validator.dart';
import 'package:phasecue/data/db/database_helper.dart';
import 'package:phasecue/data/db/database_schema.dart';
import 'package:phasecue/data/models/exam.dart';
import 'package:phasecue/data/models/exam_resource.dart';
import 'package:phasecue/data/models/exam_stage.dart';
import 'package:phasecue/data/models/reminder_item.dart';
import 'package:phasecue/data/models/widget_config.dart';
import 'package:phasecue/data/repositories/phasecue_repository.dart';
import 'package:phasecue/services/file_storage_service.dart';
import 'package:phasecue/services/home_widget_sync_service.dart';
import 'package:phasecue/services/notification_service.dart';
import 'package:phasecue/state/phasecue_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    DatabaseHelper.initializeForTests();
  });

  group('Localization Parity & Completeness', () {
    test('English and Hindi dictionaries have 100% matching non-empty keys', () {
      expect(stringsEn.keys.toSet(), equals(stringsHi.keys.toSet()));
      for (final entry in stringsEn.entries) {
        expect(entry.value.trim().isNotEmpty, isTrue,
            reason: 'Empty English string for ${entry.key}');
        expect((stringsHi[entry.key] ?? '').trim().isNotEmpty, isTrue,
            reason: 'Empty Hindi string for ${entry.key}');
      }
    });
  });

  group('Countdown Engine Accuracy', () {
    test('Computes exact calendar days, hours, minutes, seconds, months', () {
      final now = DateTime(2026, 3, 1, 10, 0, 0);
      final target = DateTime(2026, 5, 16, 14, 30, 15);
      final c = CountdownBreakdown.compute(target, now: now);

      expect(c.isToday, isFalse);
      expect(c.isPast, isFalse);
      expect(c.calendarDaysRemaining, 76);
      expect(c.days, 76);
      expect(c.hours, 4);
      expect(c.minutes, 30);
      expect(c.seconds, 15);
      expect(c.months, 2);
      expect(c.daysAfterMonths, 15);
    });

    test('Handles same-day and past dates accurately', () {
      final now = DateTime(2026, 6, 10, 8, 0);
      final sameDay = DateTime(2026, 6, 10, 14, 0);
      final yesterday = DateTime(2026, 6, 9, 10, 0);

      final cToday = CountdownBreakdown.compute(sameDay, now: now);
      expect(cToday.isToday, isTrue);
      expect(cToday.isPast, isFalse);
      expect(cToday.calendarDaysRemaining, 0);

      final cPast = CountdownBreakdown.compute(yesterday, now: now);
      expect(cPast.isPast, isTrue);
      expect(cPast.calendarDaysRemaining, -1);
    });
  });

  group('URL Validator & Provider Detection', () {
    test('Detects Google Drive, Docs, Sheets, Forms, Gov, PDF and rejects unsafe schemes', () {
      final drive = UrlValidator.validate(
          'https://drive.google.com/file/d/1AbCdEfGhIjK/view?usp=sharing');
      expect(drive.isValid, isTrue);
      expect(drive.provider, ResourceProvider.googleDrive);
      expect(UrlValidator.extractGoogleDriveFileId(drive.normalizedUrl),
          '1AbCdEfGhIjK');
      expect(UrlValidator.resolveDownloadCandidateUrl(drive.normalizedUrl),
          'https://drive.google.com/uc?export=download&id=1AbCdEfGhIjK');

      final docs = UrlValidator.validate('https://docs.google.com/document/d/xyz');
      expect(docs.provider, ResourceProvider.googleDocs);

      final sheets =
          UrlValidator.validate('https://docs.google.com/spreadsheets/d/xyz');
      expect(sheets.provider, ResourceProvider.googleSheets);

      final gov = UrlValidator.validate('https://upsc.gov.in/notices.pdf');
      expect(gov.provider, ResourceProvider.govPortal);

      final directPdf =
          UrlValidator.validate('https://example.org/syllabus.pdf');
      expect(directPdf.provider, ResourceProvider.directPdf);

      expect(UrlValidator.validate('javascript:alert(1)').isValid, isFalse);
      expect(UrlValidator.validate('file:///etc/passwd').isValid, isFalse);
      expect(UrlValidator.validate('').isValid, isFalse);
    });
  });

  group('Database, Migrations, CRUD, Top 5 Sorting & Restart Persistence', () {
    late Directory tempDir;
    late String dbPath;
    final openedHelpers = <DatabaseHelper>[];

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('phasecue_core_test_');
      dbPath = p.join(tempDir.path, 'phasecue.db');
    });

    tearDown(() async {
      for (final h in openedHelpers) {
        await h.close();
      }
      openedHelpers.clear();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<PhaseCueStore> createStore({String? customDb}) async {
      final helper = DatabaseHelper(customPath: customDb ?? dbPath);
      openedHelpers.add(helper);
      final repo = PhaseCueRepository(helper);
      final store = PhaseCueStore(
        realRepository: repo,
        fileStorage: FileStorageService(customRootDir: tempDir.path),
        notificationService: NotificationService(testMode: true),
        homeWidgetSync: HomeWidgetSyncService(testMode: true),
      );
      await store.initialize();
      return store;
    }

    test('First launch database is strictly empty with English & Dark defaults',
        () async {
      final store = await createStore();
      expect(store.exams, isEmpty);
      expect(store.stages, isEmpty);
      expect(store.resources, isEmpty);
      expect(store.documents, isEmpty);
      expect(store.reminders, isEmpty);
      expect(store.notes, isEmpty);
      expect(store.results, isEmpty);
      expect(store.settings.localeCode, 'en');
      expect(store.settings.themePreference, 'dark');
    });

    test('Exam CRUD, Stages reordering, Date Change History & Cascade Delete',
        () async {
      final store = await createStore();
      final now = DateTime.now();
      final d1 = now.add(const Duration(days: 30));
      final d2 = now.add(const Duration(days: 45));

      final exam = Exam(
        id: 'ex_1',
        name: 'UPSC Prelims',
        organization: 'UPSC',
        category: 'UPSC',
        examDate: d1,
        status: 'confirmed',
        isOfficialDate: true,
        createdAt: now,
        updatedAt: now,
      );

      final stages = [
        ExamStage(
            id: 'st_1',
            examId: 'ex_1',
            title: 'Notification',
            stageOrder: 0,
            createdAt: now),
        ExamStage(
            id: 'st_2',
            examId: 'ex_1',
            title: 'Admit Card',
            stageOrder: 1,
            stageDate: now.add(const Duration(days: 15)),
            createdAt: now),
      ];

      await store.saveExam(exam, stages: stages);
      expect(store.exams.length, 1);
      expect(store.stagesForExam('ex_1').length, 2);

      // Reorder stages
      await store.reorderExamStages('ex_1', 1, 0);
      final reordered = store.stagesForExam('ex_1');
      expect(reordered.first.id, 'st_2');
      expect(reordered.last.id, 'st_1');

      // Mark stage completed
      await store.toggleStageCompleted(reordered.first);
      expect(store.stagesForExam('ex_1').first.isCompleted, isTrue);

      // Update exam date and verify ExamHistoryEntry logging
      await store.saveExam(
        exam.copyWith(examDate: d2, updatedAt: DateTime.now()),
        dateChangeReason: 'Official postponement notice',
      );
      expect(store.historyForExam('ex_1').length, 1);
      expect(store.historyForExam('ex_1').first.reason,
          'Official postponement notice');

      // Add resource & reminder then cascade delete exam
      await store.saveResource(ExamResource(
        id: 'res_1',
        examId: 'ex_1',
        title: 'Notification PDF',
        resourceType: 'officialNotificationPdf',
        sourceProvider: 'googleDrive',
        url: 'https://drive.google.com/file/d/abc/view',
        dateAdded: now,
      ));
      await store.saveReminder(ReminderItem(
        id: 'rem_1',
        examId: 'ex_1',
        title: 'Admit Card Check',
        category: 'admitCardRelease',
        scheduledAt: now.add(const Duration(days: 10)),
        notificationId: 4001,
        createdAt: now,
      ));

      await store.deleteExam('ex_1');
      expect(store.exams, isEmpty);
      expect(store.stages, isEmpty);
      expect(store.resources, isEmpty);
      expect(store.reminders, isEmpty);
      expect(store.history, isEmpty);
    });

    test('Top 5 Upcoming Exams sorts automatically, excludes completed/cancelled/dateless/excluded, and reorders on date edit',
        () async {
      final store = await createStore();
      final base = DateTime(2026, 6, 1, 9, 0);

      Future<void> addExam(
        String id,
        String name,
        int? offsetDays, {
        String status = 'upcoming',
        bool exclude = false,
      }) async {
        await store.saveExam(Exam(
          id: id,
          name: name,
          examDate:
              offsetDays == null ? null : base.add(Duration(days: offsetDays)),
          status: status,
          excludeFromTop5: exclude,
          createdAt: base,
          updatedAt: base,
        ));
      }

      await addExam('e_100', 'Exam 100d', 100);
      await addExam('e_10', 'Exam 10d', 10);
      await addExam('e_completed', 'Completed Exam', 2, status: 'completed');
      await addExam('e_cancelled', 'Cancelled Exam', 3, status: 'cancelled');
      await addExam('e_excluded', 'Excluded Exam', 4, exclude: true);
      await addExam('e_nodate', 'No Date Exam', null, status: 'dateAwaited');
      await addExam('e_40', 'Exam 40d', 40);
      await addExam('e_20', 'Exam 20d', 20);
      await addExam('e_60', 'Exam 60d', 60);
      await addExam('e_80', 'Exam 80d', 80);

      final top5 = store.top5UpcomingExams(now: base);
      expect(top5.map((e) => e.id).toList(),
          ['e_10', 'e_20', 'e_40', 'e_60', 'e_80']);

      // Move e_100 to +5 days and verify automatic reordering
      final ex100 = store.findExamById('e_100')!;
      await store.saveExam(
        ex100.copyWith(examDate: base.add(const Duration(days: 5))),
      );

      final reorderedTop5 = store.top5UpcomingExams(now: base);
      expect(reorderedTop5.map((e) => e.id).toList(),
          ['e_100', 'e_10', 'e_20', 'e_40', 'e_60']);
    });

    test('Settings, language preference & widget configs persist across app restart',
        () async {
      final store1 = await createStore();
      await store1.setLocaleCode('hi');
      await store1.setThemePreference('light');
      await store1.saveWidgetConfig(WidgetConfig(
        id: 'w1',
        widgetType: 'top5Upcoming',
        title: 'मेरा विजेट',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // Reopen a fresh store against the same SQLite file
      final store2 = await createStore();
      expect(store2.settings.localeCode, 'hi');
      expect(store2.settings.themePreference, 'light');
      expect(store2.widgetConfigs.length, 1);
      expect(store2.widgetConfigs.first.title, 'मेरा विजेट');
    });

    test('Demo mode operates strictly in-memory without polluting real database',
        () async {
      final store = await createStore();
      expect(store.exams, isEmpty);

      await store.enterDemoMode();
      expect(store.isDemoMode, isTrue);
      expect(store.exams.length, greaterThanOrEqualTo(5));

      await store.exitDemoMode();
      expect(store.isDemoMode, isFalse);
      expect(store.exams, isEmpty);
    });

    test('Global offline search finds matches across exams, stages, resources',
        () async {
      final store = await createStore();
      final now = DateTime.now();
      await store.saveExam(
        Exam(
          id: 's1',
          name: 'SSC CGL Tier I',
          organization: 'Staff Selection Commission',
          advtNumber: 'ADV-991',
          createdAt: now,
          updatedAt: now,
        ),
        stages: [
          ExamStage(
            id: 'st_s1',
            examId: 's1',
            title: 'Document Verification',
            stageOrder: 0,
            createdAt: now,
          ),
        ],
      );
      await store.saveResource(ExamResource(
        id: 'r_s1',
        examId: 's1',
        title: 'Syllabus Mirror',
        resourceType: 'syllabusPdf',
        sourceProvider: 'googleDrive',
        url: 'https://drive.google.com/file/d/cgl-syllabus/view',
        dateAdded: now,
      ));

      expect(store.globalSearch('ADV-991').exams.length, 1);
      expect(store.globalSearch('Verification').stages.length, 1);
      expect(store.globalSearch('cgl-syllabus').resources.length, 1);
    });

    test('Database migration from v1 to v2 preserves existing user records',
        () async {
      final migPath = p.join(tempDir.path, 'mig_v1.db');
      final v1Db = await openDatabase(
        migPath,
        version: 1,
        onCreate: (db, version) async {
          for (final ddl in DatabaseSchema.v1Tables) {
            await db.execute(ddl);
          }
        },
      );
      final nowStr = DateTime.now().toIso8601String();
      await v1Db.insert('exams', {
        'id': 'legacy_exam_1',
        'name': 'Legacy State PSC',
        'created_at': nowStr,
        'updated_at': nowStr,
      });
      await v1Db.close();

      // Reopen with current DatabaseHelper (v2)
      final helper = DatabaseHelper(customPath: migPath);
      final repo = PhaseCueRepository(helper);
      final exams = await repo.getAllExams();
      expect(exams.length, 1);
      expect(exams.first.name, 'Legacy State PSC');

      final db = await helper.database;
      final migRows = await db.query('schema_migrations');
      expect(migRows.any((r) => r['version'] == 2), isTrue);
      await helper.close();
    });

    test(
        'duplicateExam localizes copy suffix & copies URL links; deleteResource removes unreferenced local file',
        () async {
      final store = await createStore();
      final now = DateTime.now();
      await store.setLocaleCode('hi');

      await store.saveExam(
        Exam(
          id: 'orig_1',
          name: 'UPSC CSE',
          organization: 'UPSC',
          createdAt: now,
          updatedAt: now,
        ),
        stages: [
          ExamStage(
            id: 'st_orig_1',
            examId: 'orig_1',
            title: 'Prelims',
            stageOrder: 0,
            isCompleted: true,
            createdAt: now,
          ),
        ],
      );

      final localCopy = await store.fileStorage.saveBytesLocally(
        bytes: [1, 2, 3, 4],
        fileName: 'notice.pdf',
        examId: 'orig_1',
        documentId: 'res_doc_1',
      );
      expect(localCopy.success, isTrue);
      expect(await File(localCopy.localPath!).exists(), isTrue);

      await store.saveResource(ExamResource(
        id: 'res_1',
        examId: 'orig_1',
        title: 'Official Notification',
        resourceType: 'officialNotificationPdf',
        sourceProvider: 'officialGov',
        url: 'https://upsc.gov.in/notice.pdf',
        availabilityStatus: 'savedOffline',
        localFilePath: localCopy.localPath,
        dateAdded: now,
      ));

      final dup = await store.duplicateExam(store.findExamById('orig_1')!);
      expect(dup.name, 'UPSC CSE (प्रति)');
      expect(store.stagesForExam(dup.id).length, 1);
      expect(store.stagesForExam(dup.id).first.isCompleted, isFalse);
      final dupResources = store.resourcesForExam(dup.id);
      expect(dupResources.length, 1);
      expect(dupResources.first.url, 'https://upsc.gov.in/notice.pdf');
      expect(dupResources.first.availabilityStatus, 'onlineLink');
      expect(dupResources.first.localFilePath, isNull);

      // Deleting original resource deletes its unreferenced local file on disk
      await store.deleteResource('res_1');
      expect(await File(localCopy.localPath!).exists(), isFalse);
    });
  });
}

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:phasecue/core/constants/exam_constants.dart';
import 'package:phasecue/core/l10n/app_localizations.dart';
import 'package:phasecue/core/l10n/strings_en.dart';
import 'package:phasecue/core/l10n/strings_hi.dart';
import 'package:phasecue/core/utils/countdown_engine.dart';
import 'package:phasecue/core/utils/date_formatter.dart';
import 'package:phasecue/core/utils/url_validator.dart';
import 'package:phasecue/data/db/database_helper.dart';
import 'package:phasecue/data/db/database_schema.dart';
import 'package:phasecue/data/models/calendar_event.dart';
import 'package:phasecue/data/models/exam.dart';
import 'package:phasecue/data/models/exam_resource.dart';
import 'package:phasecue/data/models/exam_result.dart';
import 'package:phasecue/data/models/exam_stage.dart';
import 'package:phasecue/data/models/local_document.dart';
import 'package:phasecue/data/models/note_item.dart';
import 'package:phasecue/data/models/reminder_item.dart';
import 'package:phasecue/data/models/study_task.dart';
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

    test('Exam category & exam type helpers localize built-ins cleanly and preserve custom labels',
        () {
      const en = AppLocalizations(Locale('en'));
      const hi = AppLocalizations(Locale('hi'));

      for (final c in ExamConstants.defaultCategories) {
        expect(en.examCategoryLabel(c), c);
        expect(hi.examCategoryLabel(c).trim().isNotEmpty, isTrue);
        expect(hi.examCategoryLabel(c), isNot(c));
      }
      for (final t in ExamConstants.defaultExamTypes) {
        expect(en.examTypeLabel(t), t);
        expect(hi.examTypeLabel(t).trim().isNotEmpty, isTrue);
        expect(hi.examTypeLabel(t), isNot(t));
      }
      expect(hi.examCategoryLabel('Custom Board'), 'Custom Board');
      expect(hi.examTypeLabel('Custom Viva'), 'Custom Viva');

      expect(stringsHi['sortByNameAsc'], isNot(contains('A–Z')));
      expect(stringsHi['eventsOnDate'], isNot(endsWith(':')));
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

    test(
        'Preserves original day-of-month anchor across short months and tracks elapsed status',
        () {
      final jan31 = DateTime(2026, 1, 31, 9, 0);
      final mar31 = DateTime(2026, 3, 31, 9, 0);
      final cAnchor = CountdownBreakdown.compute(mar31, now: jan31);
      expect(cAnchor.months, 2);
      expect(cAnchor.daysAfterMonths, 0);

      final morning = DateTime(2026, 6, 10, 9, 30);
      final midnightToday = DateTime(2026, 6, 10, 0, 0);
      final cElapsed = CountdownBreakdown.compute(midnightToday, now: morning);
      expect(cElapsed.isToday, isTrue);
      expect(cElapsed.isPast, isFalse);
      expect(cElapsed.hasElapsed, isTrue);

      final utcFuture = DateTime.utc(2026, 6, 15, 0, 0);
      final utcNow = DateTime.utc(2026, 6, 10, 0, 0);
      final cUtc = CountdownBreakdown.compute(utcFuture, now: utcNow);
      expect(cUtc.calendarDaysRemaining, 5);
    });

    test(
        'DateFormatter normalizes UTC, honors sub-day Today countdowns, and uses localized Hindi units',
        () {
      const en = AppLocalizations(Locale('en'));
      const hi = AppLocalizations(Locale('hi'));

      final nowMorning = DateTime(2026, 4, 10, 8, 0);
      final laterToday = DateTime(2026, 4, 10, 14, 0);
      final earlierToday = DateTime(2026, 4, 10, 0, 0);

      expect(
        DateFormatter.formatCompactCountdown(laterToday, en,
            format: 'daysHours', now: nowMorning),
        '0d 6h',
      );
      expect(
        DateFormatter.formatCompactCountdown(earlierToday, en,
            format: 'daysHours', now: nowMorning),
        'Today',
      );

      final future2d = nowMorning.add(const Duration(days: 2, hours: 3, minutes: 15));
      final hiCompact = DateFormatter.formatCompactCountdown(future2d, hi,
          format: 'daysHoursMinutes', now: nowMorning);
      expect(hiCompact, contains('दि'));
      expect(hiCompact, contains('घं'));
      expect(hiCompact, contains('मि'));

      final oneMonthExact = DateTime(2026, 5, 10, 8, 0);
      expect(
        DateFormatter.formatCompactCountdown(oneMonthExact, hi,
            format: 'monthsDays', now: nowMorning),
        '1 माह',
      );
      expect(
        DateFormatter.formatMonthYear(DateTime.utc(2026, 3, 15, 12, 0), en),
        'March 2026',
      );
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

    test(
        'Blocks mailto/userInfo/localhost/private IPs and tightens gov/Drive matching',
        () {
      final mailto = UrlValidator.validate('mailto:admin@example.com');
      expect(mailto.isValid, isFalse);
      expect(mailto.errorKey, 'urlUnsafeScheme');

      expect(
        UrlValidator.validate('https://user:pass@example.com/file.pdf').isValid,
        isFalse,
      );
      expect(UrlValidator.validate('http://127.0.0.1/test').isValid, isFalse);
      expect(
          UrlValidator.validate('http://192.168.1.50/test').isValid, isFalse);
      expect(UrlValidator.validate('http://169.254.169.254/latest').isValid,
          isFalse);
      expect(
          UrlValidator.validate('https://localhost:8080/api').isValid, isFalse);

      final spoofedGov =
          UrlValidator.validate('https://fake.gov.attacker.com/notice.pdf');
      expect(spoofedGov.isValid, isTrue);
      expect(spoofedGov.provider, isNot(ResourceProvider.govPortal));

      expect(
        UrlValidator.extractGoogleDriveFileId(
            'HTTPS://DRIVE.GOOGLE.COM/file/d/AbC_123-xyz/'),
        'AbC_123-xyz',
      );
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

    test(
        'P0: updating exam/stage preserves child data and stage links; deleteDocument detaches resources; in-memory DBs stay isolated',
        () async {
      final store = await createStore();
      final now = DateTime.now();

      final exam = Exam(
        id: 'ex_preserve',
        name: 'GATE CS',
        organization: 'IIT',
        examDate: now.add(const Duration(days: 30)),
        createdAt: now,
        updatedAt: now,
      );
      final st1 = ExamStage(
        id: 'st_p1',
        examId: 'ex_preserve',
        title: 'Application',
        stageOrder: 0,
        createdAt: now,
      );
      final st2 = ExamStage(
        id: 'st_p2',
        examId: 'ex_preserve',
        title: 'Admit Card',
        stageOrder: 1,
        createdAt: now,
      );
      await store.saveExam(exam, stages: [st1, st2]);

      final savedDoc = await store.fileStorage.saveBytesLocally(
        bytes: [1, 2, 3, 4],
        fileName: 'admit.pdf',
        examId: 'ex_preserve',
        documentId: 'doc_p1',
      );
      await store.saveDocument(LocalDocument(
        id: 'doc_p1',
        examId: 'ex_preserve',
        stageId: 'st_p1',
        title: 'Admit File',
        category: 'admitCard',
        filePath: savedDoc.localPath!,
        fileName: 'admit.pdf',
        createdAt: now,
      ));
      await store.saveResource(ExamResource(
        id: 'res_p1',
        examId: 'ex_preserve',
        stageId: 'st_p1',
        title: 'Portal Link',
        resourceType: 'admitCardLink',
        sourceProvider: 'govPortal',
        url: 'https://gate.iitk.ac.in',
        availabilityStatus: 'savedOffline',
        localFilePath: savedDoc.localPath,
        localDocumentId: 'doc_p1',
        dateAdded: now,
      ));
      await store.saveReminder(ReminderItem(
        id: 'rem_p1',
        examId: 'ex_preserve',
        stageId: 'st_p1',
        title: 'Check Admit Card',
        category: 'admitCardRelease',
        scheduledAt: now.add(const Duration(days: 5)),
        offsetDays: 5,
        notificationId: 0,
        createdAt: now,
      ));
      await store.saveNote(NoteItem(
        id: 'note_p1',
        examId: 'ex_preserve',
        title: 'Formula Sheet',
        content: 'OS & DBMS',
        createdAt: now,
        updatedAt: now,
      ));
      await store.saveStudyTask(StudyTask(
        id: 'task_p1',
        examId: 'ex_preserve',
        title: 'Solve PYQs',
        createdAt: now,
      ));
      await store.saveCalendarEvent(CalendarEvent(
        id: 'cal_p1',
        examId: 'ex_preserve',
        title: 'Mock Exam',
        eventType: 'custom',
        eventDate: now.add(const Duration(days: 7)),
        createdAt: now,
      ));
      await store.saveResult(ExamResult(
        id: 'rslt_p1',
        examId: 'ex_preserve',
        stageName: 'Mock 1',
        totalScore: 72,
        maxScore: 100,
        createdAt: now,
      ));

      // Mutate parent exam & stage repeatedly -> zero child loss
      await store.toggleExamFavorite(store.findExamById('ex_preserve')!);
      await store.updateExamStatus(
          store.findExamById('ex_preserve')!, 'confirmed');
      await store.saveExam(
        store.findExamById('ex_preserve')!.copyWith(
              examDate: now.add(const Duration(days: 45)),
              updatedAt: DateTime.now(),
            ),
        stages: [st1, st2],
        dateChangeReason: 'Rescheduled',
      );
      await store.toggleStageCompleted(store.stagesForExam('ex_preserve').first);

      expect(store.resourcesForExam('ex_preserve').length, 1);
      expect(store.resourcesForExam('ex_preserve').first.stageId, 'st_p1');
      expect(store.documentsForExam('ex_preserve').length, 1);
      expect(store.documentsForExam('ex_preserve').first.stageId, 'st_p1');
      expect(store.remindersForExam('ex_preserve').length, 1);
      expect(store.remindersForExam('ex_preserve').first.stageId, 'st_p1');
      expect(
        store.remindersForExam('ex_preserve').first.notificationId,
        greaterThanOrEqualTo(100000),
      );
      expect(store.notesForExam('ex_preserve').length, 1);
      expect(store.tasksForExam('ex_preserve').length, 1);
      expect(store.calendarEvents.length, 1);
      expect(store.resultsForExam('ex_preserve').length, 1);
      expect(store.historyForExam('ex_preserve').length, 1);

      // Deleting document detaches ExamResource & deletes file on disk
      await store.deleteDocument(store.documents.first);
      expect(store.documents, isEmpty);
      expect(await File(savedDoc.localPath!).exists(), isFalse);
      final updatedRes = store.resourcesForExam('ex_preserve').first;
      expect(updatedRes.localDocumentId, isNull);
      expect(updatedRes.localFilePath, isNull);
      expect(updatedRes.availabilityStatus, 'onlineLink');

      // Standalone ExamResource file cleanup on clearAllLocalData
      final standalone = await store.fileStorage.saveBytesLocally(
        bytes: [9, 8, 7],
        fileName: 'syllabus.pdf',
        examId: 'ex_preserve',
        documentId: 'standalone_doc',
      );
      await store.saveResource(updatedRes.copyWith(
        localFilePath: standalone.localPath,
        availabilityStatus: 'savedOffline',
      ));
      await store.clearAllLocalData();
      expect(await File(standalone.localPath!).exists(), isFalse);

      // Two concurrent in-memory DatabaseHelpers stay strictly isolated
      final memA = DatabaseHelper(inMemory: true);
      final memB = DatabaseHelper(inMemory: true);
      openedHelpers.addAll([memA, memB]);
      final repoA = PhaseCueRepository(memA);
      final repoB = PhaseCueRepository(memB);
      await repoA.upsertExam(exam);
      expect((await repoA.getAllExams()).length, 1);
      expect(await repoB.getAllExams(), isEmpty);
    });

    test(
        'P3: HomeWidgetSyncService.buildPayload emits examDateIso, themeMode, and widgetConfigByType; NotificationService returns honest scheduling status',
        () async {
      final refNow = DateTime(2026, 6, 10, 9, 0);
      final targetDate = DateTime(2026, 6, 25);
      final exam = Exam(
        id: 'ex_hw_1',
        name: 'CDS II 2026',
        examDate: targetDate,
        status: 'confirmed',
        createdAt: refNow,
        updatedAt: refNow,
      );
      final stage = ExamStage(
        id: 'st_hw_1',
        examId: 'ex_hw_1',
        title: 'Written Exam',
        stageOrder: 1,
        isCompleted: true,
        createdAt: refNow,
      );
      final cfgTop5 = WidgetConfig(
        id: 'wc_top5',
        widgetType: 'top5Upcoming',
        title: 'My Top 5',
        themeMode: 'light',
        accentColorHex: '#6638E8',
        createdAt: refNow,
        updatedAt: refNow,
      );
      final cfgCountdown = WidgetConfig(
        id: 'wc_cd',
        widgetType: 'nextExamCountdown',
        title: 'Countdown Card',
        themeMode: 'dark',
        accentColorHex: '#F4C45E',
        createdAt: refNow,
        updatedAt: refNow.add(const Duration(minutes: 1)),
      );

      const hi = AppLocalizations(Locale('hi'));
      final payload = HomeWidgetSyncService.buildPayload(
        allExams: [exam],
        top5Exams: [exam],
        stagesByExam: {
          'ex_hw_1': [stage]
        },
        widgetConfigs: [cfgTop5, cfgCountdown],
        l10n: hi,
        themePreference: 'light',
        now: refNow,
      );

      expect(payload['language'], 'hi');
      expect(payload['themeMode'], 'light');

      final strings = payload['strings'] as Map<String, dynamic>;
      expect(strings['pastLabel'], hi.tr('past'));
      expect(strings['dayUnitShort'], hi.tr('shortDay'));

      final top5 = payload['top5'] as List;
      expect(top5.length, 1);
      final firstTop5 = top5.first as Map<String, dynamic>;
      expect(firstTop5['examDateIso'], targetDate.toIso8601String());
      expect(firstTop5['daysLeft'], 15);

      final nextExam = payload['nextExam'] as Map<String, dynamic>;
      expect(nextExam['hasExam'], isTrue);
      expect(nextExam['examDateIso'], targetDate.toIso8601String());

      final byType = payload['widgetConfigByType'] as Map<String, dynamic>;
      expect((byType['top5'] as Map<String, dynamic>)['themeMode'], 'light');
      expect(
        (byType['countdown'] as Map<String, dynamic>)['accentHex'],
        '#F4C45E',
      );
      expect((payload['widgetConfigs'] as List).length, 2);

      // NotificationService scheduling contract (enabled future -> true; disabled or past -> false)
      final notif = NotificationService(testMode: true);
      const en = AppLocalizations(Locale('en'));
      final futureRem = ReminderItem(
        id: 'rem_future',
        examId: 'ex_hw_1',
        title: 'Admit Card Alert',
        category: 'admitCard',
        scheduledAt: DateTime.now().add(const Duration(days: 3)),
        isEnabled: true,
        notificationId: 120001,
        createdAt: refNow,
      );
      expect(
        await notif.syncReminder(reminder: futureRem, exam: exam, l10n: en),
        isTrue,
      );
      expect(
        await notif.syncReminder(
          reminder: futureRem.copyWith(isEnabled: false),
          exam: exam,
          l10n: en,
        ),
        isFalse,
      );
      expect(
        await notif.syncReminder(
          reminder: futureRem.copyWith(
            scheduledAt: DateTime.now().subtract(const Duration(hours: 2)),
          ),
          exam: exam,
          l10n: en,
        ),
        isFalse,
      );
    });
  });
}

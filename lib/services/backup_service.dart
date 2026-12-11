import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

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
import 'file_storage_service.dart';

class BackupBundle {
  const BackupBundle({
    required this.schemaVersion,
    required this.exportedAt,
    required this.exams,
    required this.stages,
    required this.resources,
    required this.documents,
    required this.reminders,
    required this.events,
    required this.notes,
    required this.tasks,
    required this.results,
    required this.widgets,
    required this.history,
    this.attachmentBytes = const {},
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<Exam> exams;
  final List<ExamStage> stages;
  final List<ExamResource> resources;
  final List<LocalDocument> documents;
  final List<ReminderItem> reminders;
  final List<CalendarEvent> events;
  final List<NoteItem> notes;
  final List<StudyTask> tasks;
  final List<ExamResult> results;
  final List<WidgetConfig> widgets;
  final List<ExamHistoryEntry> history;
  /// Map from `doc.id` -> raw bytes extracted from ZIP archive.
  final Map<String, List<int>> attachmentBytes;

  Map<String, dynamic> toJson() {
    return {
      'app': 'PhaseCue',
      'backupSchemaVersion': schemaVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'exams': exams.map((e) => e.toJson()).toList(),
      'stages': stages.map((e) => e.toJson()).toList(),
      'resources': resources.map((e) => e.toJson()).toList(),
      'documents': documents.map((e) => e.toJson()).toList(),
      'reminders': reminders.map((e) => e.toJson()).toList(),
      'events': events.map((e) => e.toJson()).toList(),
      'notes': notes.map((e) => e.toJson()).toList(),
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'results': results.map((e) => e.toJson()).toList(),
      'widgets': widgets.map((e) => e.toJson()).toList(),
      'history': history.map((e) => e.toJson()).toList(),
    };
  }

  static BackupBundle fromJson(Map<String, dynamic> json) {
    final version = (json['backupSchemaVersion'] as num?)?.toInt() ?? 1;
    // Forward/backward schema migration support
    final migrated = _migrateJsonPayload(json, version);

    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) builder) {
      final raw = migrated[key];
      if (raw is! List) return <T>[];
      return raw
          .whereType<Map>()
          .map((m) => builder(m.cast<String, dynamic>()))
          .toList();
    }

    return BackupBundle(
      schemaVersion: BackupService.currentBackupSchemaVersion,
      exportedAt: DateTime.tryParse(migrated['exportedAt'] as String? ?? '') ??
          DateTime.now(),
      exams: parseList('exams', Exam.fromJson),
      stages: parseList('stages', ExamStage.fromJson),
      resources: parseList('resources', ExamResource.fromJson),
      documents: parseList('documents', LocalDocument.fromJson),
      reminders: parseList('reminders', ReminderItem.fromJson),
      events: parseList('events', CalendarEvent.fromJson),
      notes: parseList('notes', NoteItem.fromJson),
      tasks: parseList('tasks', StudyTask.fromJson),
      results: parseList('results', ExamResult.fromJson),
      widgets: parseList('widgets', WidgetConfig.fromJson),
      history: parseList('history', ExamHistoryEntry.fromJson),
    );
  }

  static Map<String, dynamic> _migrateJsonPayload(
      Map<String, dynamic> raw, int fromVersion) {
    final copy = Map<String, dynamic>.from(raw);
    if (fromVersion < 1) {
      copy['backupSchemaVersion'] = 1;
    }
    return copy;
  }
}

class BackupPreviewResult {
  const BackupPreviewResult({
    required this.isValid,
    this.isEncrypted = false,
    this.needsPassword = false,
    this.wrongPassword = false,
    this.errorMessage,
    this.bundle,
    this.duplicateExamIds = const {},
    this.duplicateExamNames = const [],
  });

  final bool isValid;
  final bool isEncrypted;
  final bool needsPassword;
  final bool wrongPassword;
  final String? errorMessage;
  final BackupBundle? bundle;
  final Set<String> duplicateExamIds;
  final List<String> duplicateExamNames;
}

class BackupService {
  BackupService({
    required this.repository,
    required this.fileStorage,
  });

  static const int currentBackupSchemaVersion = 1;
  static const int _maxZipUncompressedBytes = 150 * 1024 * 1024;
  static const int _minPbkdf2Iterations = 10000;
  static const int _maxPbkdf2Iterations = 1000000;
  static const int _minReminderNotifId = 100000;
  static const int _reminderNotifSpan = 800000;

  final PhaseCueRepository repository;
  final FileStorageService fileStorage;
  final _uuid = const Uuid();
  final _rng = Random();

  Future<String> _resolveOutputPath(String fileName, String? outputPath) async {
    if (outputPath != null) {
      await File(outputPath).parent.create(recursive: true);
      return outputPath;
    }
    final dir = await fileStorage.getBackupDirectoryPath();
    final extDot = fileName.indexOf('.');
    final stem = extDot == -1 ? fileName : fileName.substring(0, extDot);
    final ext = extDot == -1 ? '' : fileName.substring(extDot);
    var candidate = p.join(dir, fileName);
    var counter = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(dir, '${stem}_$counter$ext');
      counter++;
    }
    return candidate;
  }

  Future<BackupBundle> buildBundle({Set<String>? selectedExamIds}) async {
    final allExams = await repository.getAllExams();
    final filter = selectedExamIds != null && selectedExamIds.isNotEmpty;
    final exams = filter
        ? allExams.where((e) => selectedExamIds.contains(e.id)).toList()
        : allExams;
    final examIds = exams.map((e) => e.id).toSet();

    final stages = (await repository.getAllStages())
        .where((s) => !filter || examIds.contains(s.examId))
        .toList();
    final resources = (await repository.getAllResources())
        .where((r) => !filter || examIds.contains(r.examId))
        .toList();
    final documents = (await repository.getAllDocuments())
        .where((d) => !filter || examIds.contains(d.examId))
        .toList();
    final reminders = (await repository.getAllReminders())
        .where((r) => !filter || examIds.contains(r.examId))
        .toList();
    final events = (await repository.getAllCalendarEvents())
        .where((ev) => !filter || (ev.examId != null && examIds.contains(ev.examId)))
        .toList();
    final notes = (await repository.getAllNotes())
        .where((n) => !filter || (n.examId != null && examIds.contains(n.examId)))
        .toList();
    final tasks = (await repository.getAllStudyTasks())
        .where((t) => !filter || (t.examId != null && examIds.contains(t.examId)))
        .toList();
    final results = (await repository.getAllResults())
        .where((r) => !filter || examIds.contains(r.examId))
        .toList();
    final widgets = filter
        ? <WidgetConfig>[]
        : await repository.getAllWidgetConfigs();
    final history = (await repository.getAllHistory())
        .where((h) => !filter || examIds.contains(h.examId))
        .toList();

    return BackupBundle(
      schemaVersion: currentBackupSchemaVersion,
      exportedAt: DateTime.now(),
      exams: exams,
      stages: stages,
      resources: resources,
      documents: documents,
      reminders: reminders,
      events: events,
      notes: notes,
      tasks: tasks,
      results: results,
      widgets: widgets,
      history: history,
    );
  }

  /// Creates a JSON (or AES-256 encrypted JSON) backup file and logs metadata.
  Future<BackupMetadata> exportJsonBackup({
    Set<String>? selectedExamIds,
    String? password,
    String? outputPath,
  }) async {
    final bundle = await buildBundle(selectedExamIds: selectedExamIds);
    final rawJson = const JsonEncoder.withIndent('  ').convert(bundle.toJson());
    final hasPassword = password != null && password.isNotEmpty;

    final String contentToWrite;
    if (hasPassword) {
      contentToWrite = await _encryptPayload(utf8.encode(rawJson), password);
    } else {
      contentToWrite = rawJson;
    }

    final stamp = _timestampSlug();
    final ext = hasPassword ? 'phasecue.enc.json' : 'phasecue.json';
    final fileName = 'phasecue_backup_$stamp.$ext';
    final targetPath = await _resolveOutputPath(fileName, outputPath);

    await File(targetPath).writeAsString(contentToWrite, flush: true);

    final meta = BackupMetadata(
      id: _uuid.v4(),
      format: hasPassword ? 'json_encrypted' : 'json',
      fileName: p.basename(targetPath),
      filePath: targetPath,
      examCount: bundle.exams.length,
      isEncrypted: hasPassword,
      createdAt: DateTime.now(),
    );
    await repository.addBackupMetadata(meta);
    return meta;
  }

  /// Creates a portable ZIP backup including local attachments (optionally encrypted).
  Future<BackupMetadata> exportZipBackup({
    Set<String>? selectedExamIds,
    String? password,
    String? outputPath,
  }) async {
    final bundle = await buildBundle(selectedExamIds: selectedExamIds);
    final hasPassword = password != null && password.isNotEmpty;
    final archive = Archive();

    final rawJson = const JsonEncoder.withIndent('  ').convert(bundle.toJson());
    if (hasPassword) {
      final enc = await _encryptPayload(utf8.encode(rawJson), password);
      final bytes = utf8.encode(enc);
      archive.addFile(ArchiveFile('manifest.enc.json', bytes.length, bytes));
    } else {
      final bytes = utf8.encode(rawJson);
      archive.addFile(ArchiveFile('manifest.json', bytes.length, bytes));
    }

    for (final doc in bundle.documents) {
      final f = File(doc.filePath);
      if (await f.exists()) {
        final docBytes = await f.readAsBytes();
        final entryName = 'attachments/${doc.id}__${doc.fileName}';
        if (hasPassword) {
          final encDoc = await _encryptPayload(docBytes, password);
          final encBytes = utf8.encode(encDoc);
          archive.addFile(
              ArchiveFile('$entryName.enc', encBytes.length, encBytes));
        } else {
          archive.addFile(ArchiveFile(entryName, docBytes.length, docBytes));
        }
      }
    }

    final zipBytes = ZipEncoder().encode(archive);
    final stamp = _timestampSlug();
    final fileName = 'phasecue_backup_$stamp.phasecue.zip';
    final targetPath = await _resolveOutputPath(fileName, outputPath);

    await File(targetPath).writeAsBytes(zipBytes, flush: true);

    final meta = BackupMetadata(
      id: _uuid.v4(),
      format: hasPassword ? 'zip_encrypted' : 'zip',
      fileName: p.basename(targetPath),
      filePath: targetPath,
      examCount: bundle.exams.length,
      isEncrypted: hasPassword,
      createdAt: DateTime.now(),
    );
    await repository.addBackupMetadata(meta);
    return meta;
  }

  /// Exports selected or all examinations as a clean spreadsheet CSV file.
  Future<BackupMetadata> exportCsv({
    Set<String>? selectedExamIds,
    String? outputPath,
  }) async {
    final bundle = await buildBundle(selectedExamIds: selectedExamIds);
    final stagesByExam = <String, int>{};
    for (final s in bundle.stages) {
      stagesByExam[s.examId] = (stagesByExam[s.examId] ?? 0) + 1;
    }
    final resByExam = <String, int>{};
    for (final r in bundle.resources) {
      resByExam[r.examId] = (resByExam[r.examId] ?? 0) + 1;
    }

    final rows = <List<dynamic>>[
      [
        'Exam ID',
        'Examination Name',
        'Organization',
        'Department',
        'Category',
        'Exam Type',
        'Advertisement No.',
        'Notification No.',
        'Status',
        'Priority',
        'Application Start',
        'Application Last Date',
        'Exam Date',
        'Official Date',
        'Reporting Time',
        'Exam Time',
        'Venue',
        'City',
        'Official Website',
        'Stages Count',
        'Resources Count',
        'Personal Notes',
      ],
      ...bundle.exams.map((e) => [
            _csvSafeCell(e.id),
            _csvSafeCell(e.name),
            _csvSafeCell(e.organization),
            _csvSafeCell(e.department),
            _csvSafeCell(e.category),
            _csvSafeCell(e.examType),
            _csvSafeCell(e.advtNumber),
            _csvSafeCell(e.notificationNumber),
            _csvSafeCell(e.status),
            _csvSafeCell(e.priority),
            _csvSafeCell(e.appStartDate?.toIso8601String() ?? ''),
            _csvSafeCell(e.appLastDate?.toIso8601String() ?? ''),
            _csvSafeCell(e.examDate?.toIso8601String() ?? ''),
            e.isOfficialDate ? 'Official' : 'Expected',
            _csvSafeCell(e.reportingTime),
            _csvSafeCell(e.examTime),
            _csvSafeCell(e.venue),
            _csvSafeCell(e.city),
            _csvSafeCell(e.officialWebsite),
            stagesByExam[e.id] ?? 0,
            resByExam[e.id] ?? 0,
            _csvSafeCell(e.personalNotes),
          ]),
    ];

    final csvString = csv.encode(rows);
    final stamp = _timestampSlug();
    final fileName = 'phasecue_exams_$stamp.csv';
    final targetPath = await _resolveOutputPath(fileName, outputPath);
    await File(targetPath).writeAsBytes(
      [0xEF, 0xBB, 0xBF, ...utf8.encode(csvString)],
      flush: true,
    );

    final meta = BackupMetadata(
      id: _uuid.v4(),
      format: 'csv',
      fileName: p.basename(targetPath),
      filePath: targetPath,
      examCount: bundle.exams.length,
      isEncrypted: false,
      createdAt: DateTime.now(),
    );
    await repository.addBackupMetadata(meta);
    return meta;
  }

  /// Validates a backup file, handles decryption if encrypted, and detects duplicate exams.
  Future<BackupPreviewResult> inspectBackupFile(
    String filePath, {
    String? password,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return const BackupPreviewResult(
          isValid: false,
          errorMessage: 'File does not exist.',
        );
      }

      final bytes = await file.readAsBytes();
      BackupBundle? bundle;
      var wasEncrypted = false;

      // Detect ZIP header (PK\x03\x04)
      final isZip = bytes.length >= 4 &&
          bytes[0] == 0x50 &&
          bytes[1] == 0x4B &&
          bytes[2] == 0x03 &&
          bytes[3] == 0x04;

      if (isZip) {
        final archive = ZipDecoder().decodeBytes(bytes);
        var totalUncompressed = 0;
        for (final entry in archive.files) {
          if (entry.isFile) {
            totalUncompressed += entry.size;
            if (totalUncompressed > _maxZipUncompressedBytes) {
              return const BackupPreviewResult(
                isValid: false,
                errorMessage: 'Backup archive exceeds maximum safe extraction size.',
              );
            }
          }
        }

        final plainManifest = archive.findFile('manifest.json');
        final encManifest = archive.findFile('manifest.enc.json');
        if (encManifest != null) {
          wasEncrypted = true;
          if (password == null || password.isEmpty) {
            return const BackupPreviewResult(
              isValid: false,
              isEncrypted: true,
              needsPassword: true,
            );
          }
          try {
            final encStr = utf8.decode(encManifest.content as List<int>);
            final decBytes = await _decryptPayload(encStr, password);
            final map =
                jsonDecode(utf8.decode(decBytes)) as Map<String, dynamic>;
            bundle = BackupBundle.fromJson(map);
          } catch (_) {
            return const BackupPreviewResult(
              isValid: false,
              isEncrypted: true,
              wrongPassword: true,
            );
          }
        } else if (plainManifest != null) {
          final map =
              jsonDecode(utf8.decode(plainManifest.content as List<int>))
                  as Map<String, dynamic>;
          bundle = BackupBundle.fromJson(map);
        } else {
          return const BackupPreviewResult(
            isValid: false,
            errorMessage: 'Missing PhaseCue manifest inside ZIP.',
          );
        }

        // Extract attachments into memory map keyed by doc.id
        final attachmentMap = <String, List<int>>{};
        for (final entry in archive.files) {
          if (entry.isFile && entry.name.startsWith('attachments/')) {
            final base = p.basename(entry.name);
            final idx = base.indexOf('__');
            if (idx > 0) {
              final docId = base.substring(0, idx);
              final rawContent = entry.content as List<int>;
              if (entry.name.endsWith('.enc')) {
                wasEncrypted = true;
                if (password == null || password.isEmpty) {
                  return const BackupPreviewResult(
                    isValid: false,
                    isEncrypted: true,
                    needsPassword: true,
                  );
                }
                try {
                  final dec = await _decryptPayload(
                      utf8.decode(rawContent), password);
                  attachmentMap[docId] = dec;
                } catch (_) {
                  return const BackupPreviewResult(
                    isValid: false,
                    isEncrypted: true,
                    wrongPassword: true,
                  );
                }
              } else {
                attachmentMap[docId] = rawContent;
              }
            }
          }
        }

        bundle = BackupBundle(
          schemaVersion: bundle.schemaVersion,
          exportedAt: bundle.exportedAt,
          exams: bundle.exams,
          stages: bundle.stages,
          resources: bundle.resources,
          documents: bundle.documents,
          reminders: bundle.reminders,
          events: bundle.events,
          notes: bundle.notes,
          tasks: bundle.tasks,
          results: bundle.results,
          widgets: bundle.widgets,
          history: bundle.history,
          attachmentBytes: attachmentMap,
        );
      } else {
        final rawText = utf8.decode(bytes);
        final decoded = jsonDecode(rawText);
        if (decoded is! Map<String, dynamic>) {
          return const BackupPreviewResult(
            isValid: false,
            errorMessage: 'Invalid JSON backup structure.',
          );
        }

        if (decoded['format'] == 'phasecue_encrypted_v1') {
          wasEncrypted = true;
          if (password == null || password.isEmpty) {
            return const BackupPreviewResult(
              isValid: false,
              isEncrypted: true,
              needsPassword: true,
            );
          }
          try {
            final decBytes = await _decryptPayload(rawText, password);
            final inner =
                jsonDecode(utf8.decode(decBytes)) as Map<String, dynamic>;
            bundle = BackupBundle.fromJson(inner);
          } catch (_) {
            return const BackupPreviewResult(
              isValid: false,
              isEncrypted: true,
              wrongPassword: true,
            );
          }
        } else {
          if (decoded['app'] != 'PhaseCue' && decoded['exams'] == null) {
            return const BackupPreviewResult(
              isValid: false,
              errorMessage: 'Not a recognized PhaseCue backup file.',
            );
          }
          bundle = BackupBundle.fromJson(decoded);
        }
      }

      // Duplicate detection by ID or normalized (name + organization)
      final existing = await repository.getAllExams();
      final existingIds = existing.map((e) => e.id).toSet();
      final existingKeys = existing
          .map((e) =>
              '${e.name.trim().toLowerCase()}|${e.organization.trim().toLowerCase()}')
          .toSet();

      final dupIds = <String>{};
      final dupNames = <String>[];
      for (final incoming in bundle.exams) {
        final key =
            '${incoming.name.trim().toLowerCase()}|${incoming.organization.trim().toLowerCase()}';
        if (existingIds.contains(incoming.id) || existingKeys.contains(key)) {
          dupIds.add(incoming.id);
          dupNames.add(incoming.name);
        }
      }

      return BackupPreviewResult(
        isValid: true,
        isEncrypted: wasEncrypted,
        bundle: bundle,
        duplicateExamIds: dupIds,
        duplicateExamNames: dupNames,
      );
    } catch (e) {
      return BackupPreviewResult(
        isValid: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Restores a validated backup bundle, skipping duplicates in merge mode
  /// or replacing all existing records atomically.
  Future<void> applyRestore(
    BackupBundle bundle, {
    required bool replaceExisting,
    Set<String> duplicateExamIds = const {},
  }) async {
    final skipIds = replaceExisting ? <String>{} : duplicateExamIds;

    final stalePaths = <String>{};
    if (replaceExisting) {
      final oldDocs = await repository.getAllDocuments();
      for (final d in oldDocs) {
        if (d.filePath.isNotEmpty) stalePaths.add(d.filePath);
      }
      final oldResources = await repository.getAllResources();
      for (final r in oldResources) {
        if (r.localFilePath != null && r.localFilePath!.isNotEmpty) {
          stalePaths.add(r.localFilePath!);
        }
      }
    }

    final examsToRestore =
        bundle.exams.where((e) => !skipIds.contains(e.id)).toList();
    final allowedExamIds = examsToRestore.map((e) => e.id).toSet();

    final stagesToRestore = bundle.stages
        .where((s) => allowedExamIds.contains(s.examId))
        .toList();
    final restoredStageIds = stagesToRestore.map((s) => s.id).toSet();
    final existingStageIds = replaceExisting
        ? <String>{}
        : (await repository.getAllStages()).map((s) => s.id).toSet();
    final validStageIds = {...restoredStageIds, ...existingStageIds};

    // Restore attachment files from ZIP bundle and track newly written files for rollback
    final docPathMap = <String, String>{};
    final createdPaths = <String>[];
    final docsToRestore = <LocalDocument>[];
    try {
      for (final doc in bundle.documents) {
        if (!allowedExamIds.contains(doc.examId)) continue;
        final safeDoc =
            (doc.stageId != null && !validStageIds.contains(doc.stageId))
                ? doc.copyWith(clearStageId: true)
                : doc;
        final bytes = bundle.attachmentBytes[safeDoc.id];
        if (bytes != null) {
          final saved = await fileStorage.saveBytesLocally(
            bytes: bytes,
            fileName: safeDoc.fileName,
            examId: safeDoc.examId,
            documentId: safeDoc.id,
          );
          if (saved.success && saved.localPath != null) {
            docPathMap[safeDoc.id] = saved.localPath!;
            createdPaths.add(saved.localPath!);
            docsToRestore.add(safeDoc.copyWith(filePath: saved.localPath));
            continue;
          }
        }
        final existsLocally = await fileStorage.fileExists(safeDoc.filePath);
        docsToRestore.add(
          existsLocally ? safeDoc : safeDoc.copyWith(filePath: ''),
        );
      }

      final resourcesToRestore = <ExamResource>[];
      for (final rawRes in bundle.resources) {
        if (!allowedExamIds.contains(rawRes.examId)) continue;
        var res = (rawRes.stageId != null &&
                !validStageIds.contains(rawRes.stageId))
            ? rawRes.copyWith(clearStageId: true)
            : rawRes;
        final remapped =
            res.localDocumentId != null ? docPathMap[res.localDocumentId!] : null;
        if (remapped != null) {
          res = res.copyWith(
            localFilePath: remapped,
            availabilityStatus: 'savedOffline',
          );
        } else if (res.localFilePath != null &&
            res.localFilePath!.isNotEmpty &&
            !(await fileStorage.fileExists(res.localFilePath))) {
          res = res.copyWith(
            clearLocalFile: true,
            availabilityStatus: 'onlineLink',
          );
        }
        resourcesToRestore.add(res);
      }

      final usedNotifIds = replaceExisting
          ? <int>{}
          : (await repository.getAllReminders())
              .map((r) => r.notificationId)
              .toSet();
      final remindersToRestore = <ReminderItem>[];
      for (final rawRem in bundle.reminders) {
        if (!allowedExamIds.contains(rawRem.examId)) continue;
        var rem = (rawRem.stageId != null &&
                !validStageIds.contains(rawRem.stageId))
            ? rawRem.copyWith(clearStageId: true)
            : rawRem;
        var notifId = rem.notificationId;
        if (notifId <= 0 || usedNotifIds.contains(notifId)) {
          do {
            notifId = _minReminderNotifId + _rng.nextInt(_reminderNotifSpan);
          } while (usedNotifIds.contains(notifId));
          rem = rem.copyWith(notificationId: notifId);
        }
        usedNotifIds.add(notifId);
        remindersToRestore.add(rem);
      }

      await repository.restoreDataset(
        replaceExisting: replaceExisting,
        exams: examsToRestore,
        stages: stagesToRestore,
        resources: resourcesToRestore,
        documents: docsToRestore,
        reminders: remindersToRestore,
        events: bundle.events
            .where((e) => e.examId == null || allowedExamIds.contains(e.examId))
            .toList(),
        notes: bundle.notes
            .where((n) => n.examId == null || allowedExamIds.contains(n.examId))
            .toList(),
        tasks: bundle.tasks
            .where((t) => t.examId == null || allowedExamIds.contains(t.examId))
            .toList(),
        results: bundle.results
            .where((r) => allowedExamIds.contains(r.examId))
            .toList(),
        widgets: replaceExisting ? bundle.widgets : const [],
        history: bundle.history
            .where((h) => allowedExamIds.contains(h.examId))
            .toList(),
      );

      if (replaceExisting && stalePaths.isNotEmpty) {
        final keptPaths = {
          ...docPathMap.values,
          for (final d in docsToRestore)
            if (d.filePath.isNotEmpty) d.filePath,
          for (final r in resourcesToRestore)
            if (r.localFilePath != null && r.localFilePath!.isNotEmpty)
              r.localFilePath!,
        };
        for (final oldPath in stalePaths) {
          if (!keptPaths.contains(oldPath)) {
            await fileStorage.deleteLocalFile(oldPath);
          }
        }
      }
    } catch (_) {
      for (final p in createdPaths) {
        if (!stalePaths.contains(p)) {
          await fileStorage.deleteLocalFile(p);
        }
      }
      rethrow;
    }
  }

  Future<String> _encryptPayload(List<int> plaintext, String password) async {
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final cipher = AesGcm.with256bits();
    final box = await cipher.encrypt(plaintext, secretKey: secretKey);

    return jsonEncode({
      'format': 'phasecue_encrypted_v1',
      'kdf': 'pbkdf2_hmac_sha256',
      'iterations': 100000,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'ciphertext': base64Encode(box.cipherText),
    });
  }

  Future<List<int>> _decryptPayload(String envelopeJson, String password) async {
    final map = jsonDecode(envelopeJson) as Map<String, dynamic>;
    if (map['format'] != 'phasecue_encrypted_v1') {
      throw const FormatException('Unsupported encrypted format');
    }
    if (map['kdf'] != 'pbkdf2_hmac_sha256') {
      throw const FormatException('Unsupported KDF algorithm');
    }
    final salt = base64Decode(map['salt'] as String);
    final nonce = base64Decode(map['nonce'] as String);
    final macBytes = base64Decode(map['mac'] as String);
    final cipherText = base64Decode(map['ciphertext'] as String);
    final iterations = (map['iterations'] as num?)?.toInt() ?? 100000;
    if (iterations < _minPbkdf2Iterations || iterations > _maxPbkdf2Iterations) {
      throw const FormatException('Invalid KDF iteration count');
    }

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final cipher = AesGcm.with256bits();
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    return cipher.decrypt(box, secretKey: secretKey);
  }

  String _csvSafeCell(String value) {
    final trimmedLeft = value.trimLeft();
    if (trimmedLeft.isNotEmpty) {
      final first = trimmedLeft[0];
      if (first == '=' ||
          first == '+' ||
          first == '-' ||
          first == '@' ||
          first == '\t' ||
          first == '\r') {
        return "'$value";
      }
    }
    return value;
  }

  String _timestampSlug() {
    final n = DateTime.now();
    return '${n.year}${n.month.toString().padLeft(2, '0')}${n.day.toString().padLeft(2, '0')}_'
        '${n.hour.toString().padLeft(2, '0')}${n.minute.toString().padLeft(2, '0')}${n.second.toString().padLeft(2, '0')}';
  }
}

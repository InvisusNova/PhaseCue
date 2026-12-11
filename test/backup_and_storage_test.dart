import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:phasecue/data/db/database_helper.dart';
import 'package:phasecue/data/models/exam.dart';
import 'package:phasecue/data/models/exam_resource.dart';
import 'package:phasecue/data/models/exam_result.dart';
import 'package:phasecue/data/models/exam_stage.dart';
import 'package:phasecue/data/models/local_document.dart';
import 'package:phasecue/data/models/note_item.dart';
import 'package:phasecue/data/repositories/phasecue_repository.dart';
import 'package:phasecue/services/backup_service.dart';
import 'package:phasecue/services/file_storage_service.dart';

void main() {
  setUpAll(() {
    DatabaseHelper.initializeForTests();
  });

  group('Backup, Encryption, ZIP Attachments, CSV & Duplicate Detection', () {
    late Directory srcDir;
    late Directory destDir;
    late DatabaseHelper srcDb;
    late DatabaseHelper destDb;
    late PhaseCueRepository srcRepo;
    late PhaseCueRepository destRepo;
    late FileStorageService srcStorage;
    late FileStorageService destStorage;
    late BackupService srcBackup;
    late BackupService destBackup;

    setUp(() async {
      srcDir = await Directory.systemTemp.createTemp('phasecue_bkp_src_');
      destDir = await Directory.systemTemp.createTemp('phasecue_bkp_dest_');
      srcDb = DatabaseHelper(customPath: p.join(srcDir.path, 'src.db'));
      destDb = DatabaseHelper(customPath: p.join(destDir.path, 'dest.db'));
      srcRepo = PhaseCueRepository(srcDb);
      destRepo = PhaseCueRepository(destDb);
      srcStorage = FileStorageService(customRootDir: srcDir.path);
      destStorage = FileStorageService(customRootDir: destDir.path);
      srcBackup = BackupService(repository: srcRepo, fileStorage: srcStorage);
      destBackup =
          BackupService(repository: destRepo, fileStorage: destStorage);

      final now = DateTime(2026, 4, 1);
      final exam = Exam(
        id: 'ex_bkp_1',
        name: 'RRB NTPC',
        organization: 'RRB',
        category: 'Railway',
        examDate: now.add(const Duration(days: 50)),
        status: 'confirmed',
        createdAt: now,
        updatedAt: now,
      );
      await srcRepo.upsertExam(
        exam,
        stages: [
          ExamStage(
            id: 'st_bkp_1',
            examId: 'ex_bkp_1',
            title: 'CBT Stage 1',
            stageOrder: 0,
            stageDate: now.add(const Duration(days: 50)),
            createdAt: now,
          ),
        ],
      );

      final fakePdfBytes = Uint8List.fromList([37, 80, 68, 70, 45, 49, 46, 52]);
      final savedFile = await srcStorage.saveBytesLocally(
        bytes: fakePdfBytes,
        fileName: 'syllabus.pdf',
        examId: 'ex_bkp_1',
        documentId: 'doc_bkp_1',
      );
      await srcRepo.upsertDocument(LocalDocument(
        id: 'doc_bkp_1',
        examId: 'ex_bkp_1',
        title: 'Official Syllabus',
        category: 'syllabus',
        filePath: savedFile.localPath!,
        fileName: 'syllabus.pdf',
        fileSizeBytes: fakePdfBytes.length,
        createdAt: now,
      ));
      await srcRepo.upsertResource(ExamResource(
        id: 'res_bkp_1',
        examId: 'ex_bkp_1',
        title: 'Syllabus Copy',
        resourceType: 'syllabusPdf',
        sourceProvider: 'googleDrive',
        url: 'https://drive.google.com/file/d/rrb-123/view',
        availabilityStatus: 'savedOffline',
        localFilePath: savedFile.localPath,
        localDocumentId: 'doc_bkp_1',
        dateAdded: now,
      ));
      await srcRepo.upsertNote(NoteItem(
        id: 'note_bkp_1',
        examId: 'ex_bkp_1',
        title: 'Maths Formulae',
        content: 'Trigonometry & Algebra notes',
        createdAt: now,
        updatedAt: now,
      ));
      await srcRepo.upsertResult(ExamResult(
        id: 'rslt_bkp_1',
        examId: 'ex_bkp_1',
        stageName: 'Mock 1',
        totalScore: 88.5,
        cutoffScore: 76.0,
        qualificationStatus: 'qualified',
        createdAt: now,
      ));
    });

    tearDown(() async {
      await srcDb.close();
      await destDb.close();
      if (await srcDir.exists()) await srcDir.delete(recursive: true);
      if (await destDir.exists()) await destDir.delete(recursive: true);
    });

    test('JSON backup export, preview, duplicate detection, merge and replace',
        () async {
      final meta = await srcBackup.exportJsonBackup();
      expect(await File(meta.filePath).exists(), isTrue);

      final preview = await destBackup.inspectBackupFile(meta.filePath);
      expect(preview.isValid, isTrue);
      expect(preview.bundle!.exams.length, 1);
      expect(preview.duplicateExamIds, isEmpty);

      await destBackup.applyRestore(preview.bundle!, replaceExisting: false);
      expect((await destRepo.getAllExams()).length, 1);
      expect((await destRepo.getAllStages()).length, 1);
      expect((await destRepo.getAllNotes()).length, 1);
      expect((await destRepo.getAllResults()).length, 1);

      // Re-inspect same backup against populated destRepo -> detects duplicate
      final dupPreview = await destBackup.inspectBackupFile(meta.filePath);
      expect(dupPreview.duplicateExamIds.contains('ex_bkp_1'), isTrue);
    });

    test('AES-256 Encrypted JSON backup rejects wrong password and restores with valid password',
        () async {
      final meta =
          await srcBackup.exportJsonBackup(password: 'PhaseCueSecret#2026');
      expect(meta.isEncrypted, isTrue);

      final needsPwd = await destBackup.inspectBackupFile(meta.filePath);
      expect(needsPwd.needsPassword, isTrue);
      expect(needsPwd.isValid, isFalse);

      final wrongPwd = await destBackup.inspectBackupFile(meta.filePath,
          password: 'WrongPassword');
      expect(wrongPwd.wrongPassword, isTrue);
      expect(wrongPwd.isValid, isFalse);

      final ok = await destBackup.inspectBackupFile(meta.filePath,
          password: 'PhaseCueSecret#2026');
      expect(ok.isValid, isTrue);
      expect(ok.bundle!.exams.first.name, 'RRB NTPC');
    });

    test('ZIP backup bundles local attachments and remaps paths on restore',
        () async {
      final meta = await srcBackup.exportZipBackup();
      expect(await File(meta.filePath).exists(), isTrue);

      final preview = await destBackup.inspectBackupFile(meta.filePath);
      expect(preview.isValid, isTrue);
      expect(preview.bundle!.attachmentBytes['doc_bkp_1'], isNotNull);

      await destBackup.applyRestore(preview.bundle!, replaceExisting: true);
      final restoredDocs = await destRepo.getAllDocuments();
      expect(restoredDocs.length, 1);
      final restoredPath = restoredDocs.first.filePath;
      expect(restoredPath.startsWith(destDir.path), isTrue);
      expect(await File(restoredPath).exists(), isTrue);

      final restoredRes = await destRepo.getAllResources();
      expect(restoredRes.first.localFilePath, restoredPath);
      expect(restoredRes.first.availabilityStatus, 'savedOffline');
    });

    test('CSV export writes structured spreadsheet rows', () async {
      final meta = await srcBackup.exportCsv();
      final csvBytes = await File(meta.filePath).readAsBytes();
      final csvText = await File(meta.filePath).readAsString();
      expect(csvBytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);
      expect(csvText.contains('Examination Name'), isTrue);
      expect(csvText.contains('RRB NTPC'), isTrue);
      expect(csvText.contains('Railway'), isTrue);
    });

    test(
        'P0: sanitizes traversal paths, clears stale JSON offline paths, preserves unencrypted flag, blocks tampered KDF, and neutralizes CSV formulas',
        () async {
      // Path traversal containment in FileStorageService
      final traversalSave = await srcStorage.saveBytesLocally(
        bytes: [1, 2, 3],
        fileName: '../../evil.pdf',
        examId: '../../outside_exam',
        documentId: '../bad_doc',
      );
      expect(traversalSave.success, isTrue);
      expect(
        p.isWithin(p.normalize(srcDir.path), p.normalize(traversalSave.localPath!)),
        isTrue,
      );

      // Passing non-empty password on plain backup keeps isEncrypted=false
      final plainMeta = await srcBackup.exportJsonBackup();
      final plainPreview = await destBackup.inspectBackupFile(
        plainMeta.filePath,
        password: 'unusedPassword',
      );
      expect(plainPreview.isValid, isTrue);
      expect(plainPreview.isEncrypted, isFalse);

      // Cross-device JSON restore removes dead missing file paths
      await srcStorage.deleteLocalFile(
        (await srcRepo.getAllDocuments()).first.filePath,
      );
      await destBackup.applyRestore(
        plainPreview.bundle!,
        replaceExisting: true,
      );
      final restoredDocs = await destRepo.getAllDocuments();
      expect(restoredDocs.first.filePath, isEmpty);
      final restoredRes = await destRepo.getAllResources();
      expect(restoredRes.first.availabilityStatus, 'onlineLink');
      expect(restoredRes.first.localFilePath, isNull);

      // Tampered KDF iterations / algorithm rejected cleanly
      final encMeta = await srcBackup.exportJsonBackup(password: 'Strong#2026');
      final encMap = jsonDecode(await File(encMeta.filePath).readAsString())
          as Map<String, dynamic>;
      encMap['iterations'] = 1;
      final tamperedPath = p.join(srcDir.path, 'tampered.phasecue.enc.json');
      await File(tamperedPath).writeAsString(jsonEncode(encMap));
      final tamperedPreview = await destBackup.inspectBackupFile(
        tamperedPath,
        password: 'Strong#2026',
      );
      expect(tamperedPreview.isValid, isFalse);
      expect(tamperedPreview.wrongPassword, isTrue);

      // CSV formula injection neutralization
      final now = DateTime(2026, 5, 1);
      await srcRepo.upsertExam(Exam(
        id: 'ex_formula',
        name: '=CMD|calc',
        organization: '+EVIL',
        createdAt: now,
        updatedAt: now,
      ));
      final csvMeta = await srcBackup.exportCsv();
      final formulaCsv = await File(csvMeta.filePath).readAsString();
      expect(formulaCsv.contains("'=CMD|calc"), isTrue);
      expect(formulaCsv.contains("'+EVIL"), isTrue);
    });

    test(
        'P3: downloadUrlLocally handles valid PDFs, HTML/auth barriers, invalid schemes, and HTTP errors cleanly',
        () async {
      final mockClient = MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('valid.pdf')) {
          return http.Response.bytes(
            utf8.encode('%PDF-1.4\n%PhaseCue\n'),
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        if (url.contains('auth-locked')) {
          return http.Response('Unauthorized', 403);
        }
        if (url.contains('drive-webpage')) {
          return http.Response(
            '<html><body>Sign in</body></html>',
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }
        if (url.contains('empty-body')) {
          return http.Response.bytes(
            const <int>[],
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final netStorage = FileStorageService(
        customRootDir: srcDir.path,
        httpClient: mockClient,
      );

      final ok = await netStorage.downloadUrlLocally(
        url: 'https://example.org/docs/valid.pdf',
        title: 'UPSC Syllabus',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_1',
      );
      expect(ok.success, isTrue);
      expect(ok.mimeType, 'application/pdf');
      expect(ok.localPath, isNotNull);
      expect(await File(ok.localPath!).exists(), isTrue);

      final driveAuth = await netStorage.downloadUrlLocally(
        url: 'https://drive.google.com/file/d/1234567890abcdef/view',
        title: 'Private Drive',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_2',
      );
      // Resolved download URL hits MockClient 404 unless matched — verify auth/webpage path explicitly:
      expect(driveAuth.success, isFalse);

      final forbidden = await netStorage.downloadUrlLocally(
        url: 'https://example.org/auth-locked',
        title: 'Locked PDF',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_3',
      );
      expect(forbidden.success, isFalse);
      expect(forbidden.requiresAuthOrWebpage, isTrue);

      final htmlGate = await netStorage.downloadUrlLocally(
        url: 'https://example.org/drive-webpage',
        title: 'Preview HTML',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_4',
      );
      expect(htmlGate.success, isFalse);
      expect(htmlGate.requiresAuthOrWebpage, isTrue);

      final emptyRes = await netStorage.downloadUrlLocally(
        url: 'https://example.org/empty-body',
        title: 'Empty PDF',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_5',
      );
      expect(emptyRes.success, isFalse);
      expect(emptyRes.errorMessage, contains('empty'));

      final badScheme = await netStorage.downloadUrlLocally(
        url: 'file:///etc/passwd',
        title: 'Unsafe',
        examId: 'ex_dl_1',
        documentId: 'doc_dl_6',
      );
      expect(badScheme.success, isFalse);
      expect(badScheme.errorMessage, 'Invalid URL.');
    });
  });
}

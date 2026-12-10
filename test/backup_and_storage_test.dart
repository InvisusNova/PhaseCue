import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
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
      final csvText = await File(meta.filePath).readAsString();
      expect(csvText.contains('Examination Name'), isTrue);
      expect(csvText.contains('RRB NTPC'), isTrue);
      expect(csvText.contains('Railway'), isTrue);
    });
  });
}

import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils/url_validator.dart';

class SavedLocalFileResult {
  const SavedLocalFileResult({
    required this.success,
    this.localPath,
    this.fileName,
    this.mimeType,
    this.sizeBytes = 0,
    this.requiresAuthOrWebpage = false,
    this.errorMessage,
  });

  final bool success;
  final String? localPath;
  final String? fileName;
  final String? mimeType;
  final int sizeBytes;
  final bool requiresAuthOrWebpage;
  final String? errorMessage;
}

/// Manages PhaseCue's local private attachment storage for offline access.
class FileStorageService {
  FileStorageService({this.customRootDir, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String? customRootDir;
  final http.Client _httpClient;

  Future<Directory> _rootDir() async {
    if (customRootDir != null) {
      final dir = Directory(customRootDir!);
      await dir.create(recursive: true);
      return dir;
    }
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'phasecue_files'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<String> getBackupDirectoryPath() async {
    if (customRootDir != null) {
      final dir = Directory(p.join(customRootDir!, 'backups'));
      await dir.create(recursive: true);
      return dir.path;
    }
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'phasecue_backups'));
    await dir.create(recursive: true);
    return dir.path;
  }

  String _sanitizeSegment(String value, {required String fallback}) {
    var cleaned = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'^\.+'), '');
    if (cleaned.length > 96) {
      cleaned = cleaned.substring(0, 96);
    }
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      return fallback;
    }
    return cleaned;
  }

  String _sanitizeFileName(String name) =>
      _sanitizeSegment(name, fallback: 'document.pdf');

  File _resolveSafeFile(
    Directory root, {
    required String examId,
    required String documentId,
    required String fileName,
  }) {
    final safeExam = _sanitizeSegment(examId, fallback: 'exam');
    final safeDoc = _sanitizeSegment(documentId, fallback: 'doc');
    final safeName = _sanitizeFileName(fileName);
    final examDir = Directory(p.join(root.path, safeExam));
    final destFile = File(p.join(examDir.path, '${safeDoc}_$safeName'));
    final normRoot = p.normalize(root.absolute.path);
    final normDest = p.normalize(destFile.absolute.path);
    if (!p.isWithin(normRoot, normDest)) {
      throw const FileSystemException('Unsafe file path outside app storage');
    }
    return destFile;
  }

  /// Copies a user-selected local file into PhaseCue's private offline directory.
  Future<SavedLocalFileResult> importLocalFile({
    required String sourcePath,
    required String examId,
    required String documentId,
  }) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) {
        return const SavedLocalFileResult(
          success: false,
          errorMessage: 'Selected file does not exist.',
        );
      }
      final root = await _rootDir();
      final origName = p.basename(sourcePath);
      final destFile = _resolveSafeFile(
        root,
        examId: examId,
        documentId: documentId,
        fileName: origName,
      );
      await destFile.parent.create(recursive: true);
      await src.copy(destFile.path);
      final stat = await destFile.stat();

      return SavedLocalFileResult(
        success: true,
        localPath: destFile.path,
        fileName: origName,
        mimeType: _inferMimeType(origName),
        sizeBytes: stat.size,
      );
    } catch (e) {
      return SavedLocalFileResult(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Writes raw bytes into PhaseCue's private offline directory (e.g. from ZIP restore).
  Future<SavedLocalFileResult> saveBytesLocally({
    required List<int> bytes,
    required String fileName,
    required String examId,
    required String documentId,
  }) async {
    try {
      final root = await _rootDir();
      final destFile = _resolveSafeFile(
        root,
        examId: examId,
        documentId: documentId,
        fileName: fileName,
      );
      await destFile.parent.create(recursive: true);
      await destFile.writeAsBytes(bytes, flush: true);

      return SavedLocalFileResult(
        success: true,
        localPath: destFile.path,
        fileName: fileName,
        mimeType: _inferMimeType(fileName),
        sizeBytes: bytes.length,
      );
    } catch (e) {
      return SavedLocalFileResult(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Explicitly downloads a publicly accessible PDF/document URL when the user
  /// taps "Save File Locally". Respects Google Drive permissions & never bypasses auth.
  Future<SavedLocalFileResult> downloadUrlLocally({
    required String url,
    required String title,
    required String examId,
    required String documentId,
  }) async {
    final validation = UrlValidator.validate(url);
    if (!validation.isValid) {
      return const SavedLocalFileResult(
        success: false,
        errorMessage: 'Invalid URL.',
      );
    }

    try {
      final downloadUrl =
          UrlValidator.resolveDownloadCandidateUrl(validation.normalizedUrl);
      final response = await _httpClient
          .get(Uri.parse(downloadUrl))
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 401 || response.statusCode == 403) {
        return const SavedLocalFileResult(
          success: false,
          requiresAuthOrWebpage: true,
        );
      }

      if (response.statusCode != 200) {
        return SavedLocalFileResult(
          success: false,
          errorMessage: 'HTTP ${response.statusCode}',
        );
      }

      final contentType =
          (response.headers['content-type'] ?? '').toLowerCase();
      if (contentType.contains('text/html')) {
        // Likely a Google Drive sign-in or preview webpage rather than raw file bytes.
        return const SavedLocalFileResult(
          success: false,
          requiresAuthOrWebpage: true,
        );
      }

      if (response.bodyBytes.isEmpty) {
        return const SavedLocalFileResult(
          success: false,
          errorMessage: 'Downloaded file is empty.',
        );
      }
      if (response.bodyBytes.length > 50 * 1024 * 1024) {
        return const SavedLocalFileResult(
          success: false,
          errorMessage: 'File exceeds 50 MB offline download limit.',
        );
      }

      final ext = _inferExtension(contentType, validation.normalizedUrl);
      final fileName = _sanitizeFileName('$title$ext');
      final saved = await saveBytesLocally(
        bytes: response.bodyBytes,
        fileName: fileName,
        examId: examId,
        documentId: documentId,
      );
      return saved;
    } catch (e) {
      return SavedLocalFileResult(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> fileExists(String? path) async {
    if (path == null || path.isEmpty) return false;
    try {
      return await File(path).exists();
    } catch (_) {
      return false;
    }
  }

  Future<void> deleteLocalFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
      final parent = f.parent;
      final root = await _rootDir();
      if (p.isWithin(p.normalize(root.absolute.path),
              p.normalize(parent.absolute.path)) &&
          await parent.exists()) {
        if (await parent.list().isEmpty) {
          await parent.delete();
        }
      }
    } catch (_) {
      // Locked or already removed files must never abort DB cleanup.
    }
  }

  String _inferMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.txt')) return 'text/plain';
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return 'application/msword';
    }
    return 'application/octet-stream';
  }

  String _inferExtension(String contentType, String url) {
    if (contentType.contains('pdf') || url.toLowerCase().endsWith('.pdf')) {
      return '.pdf';
    }
    if (contentType.contains('png')) return '.png';
    if (contentType.contains('jpeg') || contentType.contains('jpg')) {
      return '.jpg';
    }
    return '.pdf';
  }
}

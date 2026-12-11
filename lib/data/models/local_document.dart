import 'dart:convert';

class LocalDocument {
  const LocalDocument({
    required this.id,
    required this.examId,
    this.stageId,
    required this.title,
    required this.category,
    required this.filePath,
    required this.fileName,
    this.mimeType = 'application/pdf',
    this.fileSizeBytes = 0,
    this.bookmarks = const [],
    this.notes = '',
    required this.createdAt,
  });

  final String id;
  final String examId;
  final String? stageId;
  final String title;
  final String category;
  final String filePath;
  final String fileName;
  final String mimeType;
  final int fileSizeBytes;
  final List<int> bookmarks;
  final String notes;
  final DateTime createdAt;

  bool get isPdf =>
      mimeType.toLowerCase().contains('pdf') ||
      fileName.toLowerCase().endsWith('.pdf');

  bool get isImage =>
      mimeType.toLowerCase().startsWith('image/') ||
      fileName.toLowerCase().endsWith('.png') ||
      fileName.toLowerCase().endsWith('.jpg') ||
      fileName.toLowerCase().endsWith('.jpeg');

  LocalDocument copyWith({
    String? id,
    String? examId,
    String? stageId,
    bool clearStageId = false,
    String? title,
    String? category,
    String? filePath,
    String? fileName,
    String? mimeType,
    int? fileSizeBytes,
    List<int>? bookmarks,
    String? notes,
    DateTime? createdAt,
  }) {
    return LocalDocument(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      stageId: clearStageId ? null : (stageId ?? this.stageId),
      title: title ?? this.title,
      category: category ?? this.category,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      bookmarks: bookmarks ?? this.bookmarks,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'stage_id': stageId,
      'title': title,
      'category': category,
      'file_path': filePath,
      'file_name': fileName,
      'mime_type': mimeType,
      'file_size_bytes': fileSizeBytes,
      'bookmarks_json': jsonEncode(bookmarks),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory LocalDocument.fromDbMap(Map<String, Object?> map) {
    final rawBm = map['bookmarks_json'] as String? ?? '[]';
    final decoded = jsonDecode(rawBm);
    final list = <int>[];
    if (decoded is List) {
      for (final item in decoded) {
        if (item is int) list.add(item);
      }
    }
    return LocalDocument(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      stageId: map['stage_id'] as String?,
      title: map['title'] as String,
      category: map['category'] as String? ?? 'otherDocuments',
      filePath: map['file_path'] as String,
      fileName: map['file_name'] as String,
      mimeType: map['mime_type'] as String? ?? 'application/octet-stream',
      fileSizeBytes: map['file_size_bytes'] as int? ?? 0,
      bookmarks: list,
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory LocalDocument.fromJson(Map<String, dynamic> json) =>
      LocalDocument.fromDbMap(json.cast<String, Object?>());
}

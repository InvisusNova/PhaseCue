class BackupMetadata {
  const BackupMetadata({
    required this.id,
    required this.format,
    required this.fileName,
    required this.filePath,
    this.examCount = 0,
    this.isEncrypted = false,
    required this.createdAt,
  });

  final String id;
  final String format;
  final String fileName;
  final String filePath;
  final int examCount;
  final bool isEncrypted;
  final DateTime createdAt;

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'format': format,
      'file_name': fileName,
      'file_path': filePath,
      'exam_count': examCount,
      'is_encrypted': isEncrypted ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory BackupMetadata.fromDbMap(Map<String, Object?> map) {
    return BackupMetadata(
      id: map['id'] as String,
      format: map['format'] as String? ?? 'json',
      fileName: map['file_name'] as String? ?? '',
      filePath: map['file_path'] as String? ?? '',
      examCount: map['exam_count'] as int? ?? 0,
      isEncrypted: (map['is_encrypted'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

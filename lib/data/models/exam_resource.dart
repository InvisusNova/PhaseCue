class ExamResource {
  const ExamResource({
    required this.id,
    required this.examId,
    this.stageId,
    required this.title,
    required this.resourceType,
    required this.sourceProvider,
    required this.url,
    this.description = '',
    this.personalNotes = '',
    this.availabilityStatus = 'onlineLink',
    this.localFilePath,
    this.localDocumentId,
    this.isFavorite = false,
    required this.dateAdded,
  });

  final String id;
  final String examId;
  final String? stageId;
  final String title;
  final String resourceType;
  final String sourceProvider;
  final String url;
  final String description;
  final String personalNotes;
  /// One of: 'onlineLink', 'savedOffline', 'localFile', 'unavailable'
  final String availabilityStatus;
  final String? localFilePath;
  final String? localDocumentId;
  final bool isFavorite;
  final DateTime dateAdded;

  bool get hasOfflineCopy =>
      (availabilityStatus == 'savedOffline' || availabilityStatus == 'localFile') &&
      localFilePath != null &&
      localFilePath!.isNotEmpty;

  ExamResource copyWith({
    String? id,
    String? examId,
    String? stageId,
    bool clearStageId = false,
    String? title,
    String? resourceType,
    String? sourceProvider,
    String? url,
    String? description,
    String? personalNotes,
    String? availabilityStatus,
    String? localFilePath,
    String? localDocumentId,
    bool clearLocalFile = false,
    bool? isFavorite,
    DateTime? dateAdded,
  }) {
    return ExamResource(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      stageId: clearStageId ? null : (stageId ?? this.stageId),
      title: title ?? this.title,
      resourceType: resourceType ?? this.resourceType,
      sourceProvider: sourceProvider ?? this.sourceProvider,
      url: url ?? this.url,
      description: description ?? this.description,
      personalNotes: personalNotes ?? this.personalNotes,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      localFilePath:
          clearLocalFile ? null : (localFilePath ?? this.localFilePath),
      localDocumentId:
          clearLocalFile ? null : (localDocumentId ?? this.localDocumentId),
      isFavorite: isFavorite ?? this.isFavorite,
      dateAdded: dateAdded ?? this.dateAdded,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'stage_id': stageId,
      'title': title,
      'resource_type': resourceType,
      'source_provider': sourceProvider,
      'url': url,
      'description': description,
      'personal_notes': personalNotes,
      'availability_status': availabilityStatus,
      'local_file_path': localFilePath,
      'local_document_id': localDocumentId,
      'is_favorite': isFavorite ? 1 : 0,
      'date_added': dateAdded.toIso8601String(),
    };
  }

  factory ExamResource.fromDbMap(Map<String, Object?> map) {
    return ExamResource(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      stageId: map['stage_id'] as String?,
      title: map['title'] as String,
      resourceType: map['resource_type'] as String? ?? 'otherDocument',
      sourceProvider: map['source_provider'] as String? ?? 'otherHttps',
      url: map['url'] as String? ?? '',
      description: map['description'] as String? ?? '',
      personalNotes: map['personal_notes'] as String? ?? '',
      availabilityStatus: map['availability_status'] as String? ?? 'onlineLink',
      localFilePath: map['local_file_path'] as String?,
      localDocumentId: map['local_document_id'] as String?,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      dateAdded: DateTime.tryParse(map['date_added'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory ExamResource.fromJson(Map<String, dynamic> json) =>
      ExamResource.fromDbMap(json.cast<String, Object?>());
}

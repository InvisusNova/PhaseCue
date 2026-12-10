class ExamStage {
  const ExamStage({
    required this.id,
    required this.examId,
    required this.title,
    required this.stageOrder,
    this.stageDate,
    this.stageTime = '',
    this.venue = '',
    this.notes = '',
    this.isCompleted = false,
    this.completedAt,
    this.isOfficialDate = false,
    required this.createdAt,
  });

  final String id;
  final String examId;
  final String title;
  final int stageOrder;
  final DateTime? stageDate;
  final String stageTime;
  final String venue;
  final String notes;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isOfficialDate;
  final DateTime createdAt;

  ExamStage copyWith({
    String? id,
    String? examId,
    String? title,
    int? stageOrder,
    DateTime? stageDate,
    bool clearStageDate = false,
    String? stageTime,
    String? venue,
    String? notes,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isOfficialDate,
    DateTime? createdAt,
  }) {
    return ExamStage(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      title: title ?? this.title,
      stageOrder: stageOrder ?? this.stageOrder,
      stageDate: clearStageDate ? null : (stageDate ?? this.stageDate),
      stageTime: stageTime ?? this.stageTime,
      venue: venue ?? this.venue,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isOfficialDate: isOfficialDate ?? this.isOfficialDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'title': title,
      'stage_order': stageOrder,
      'stage_date': stageDate?.toIso8601String(),
      'stage_time': stageTime,
      'venue': venue,
      'notes': notes,
      'is_completed': isCompleted ? 1 : 0,
      'completed_at': completedAt?.toIso8601String(),
      'is_official_date': isOfficialDate ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ExamStage.fromDbMap(Map<String, Object?> map) {
    return ExamStage(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      title: map['title'] as String,
      stageOrder: map['stage_order'] as int? ?? 0,
      stageDate: _parse(map['stage_date']),
      stageTime: map['stage_time'] as String? ?? '',
      venue: map['venue'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      completedAt: _parse(map['completed_at']),
      isOfficialDate: (map['is_official_date'] as int? ?? 0) == 1,
      createdAt: _parse(map['created_at']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory ExamStage.fromJson(Map<String, dynamic> json) =>
      ExamStage.fromDbMap(json.cast<String, Object?>());

  static DateTime? _parse(Object? v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
}

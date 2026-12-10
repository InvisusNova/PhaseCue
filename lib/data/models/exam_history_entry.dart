class ExamHistoryEntry {
  const ExamHistoryEntry({
    required this.id,
    required this.examId,
    this.previousDate,
    this.newDate,
    required this.changeDate,
    this.reason = '',
    this.notes = '',
  });

  final String id;
  final String examId;
  final DateTime? previousDate;
  final DateTime? newDate;
  final DateTime changeDate;
  final String reason;
  final String notes;

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'previous_date': previousDate?.toIso8601String(),
      'new_date': newDate?.toIso8601String(),
      'change_date': changeDate.toIso8601String(),
      'reason': reason,
      'notes': notes,
    };
  }

  factory ExamHistoryEntry.fromDbMap(Map<String, Object?> map) {
    return ExamHistoryEntry(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      previousDate: _parse(map['previous_date']),
      newDate: _parse(map['new_date']),
      changeDate: _parse(map['change_date']) ?? DateTime.now(),
      reason: map['reason'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory ExamHistoryEntry.fromJson(Map<String, dynamic> json) =>
      ExamHistoryEntry.fromDbMap(json.cast<String, Object?>());

  static DateTime? _parse(Object? v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
}

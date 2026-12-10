class CalendarEvent {
  const CalendarEvent({
    required this.id,
    this.examId,
    required this.title,
    required this.eventType,
    required this.eventDate,
    this.eventTime = '',
    this.colorHex = '#F472B6',
    this.notes = '',
    required this.createdAt,
  });

  final String id;
  final String? examId;
  final String title;
  /// 'exam', 'application', 'admitCard', 'result', 'stage', 'custom'
  final String eventType;
  final DateTime eventDate;
  final String eventTime;
  final String colorHex;
  final String notes;
  final DateTime createdAt;

  CalendarEvent copyWith({
    String? id,
    String? examId,
    String? title,
    String? eventType,
    DateTime? eventDate,
    String? eventTime,
    String? colorHex,
    String? notes,
    DateTime? createdAt,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      title: title ?? this.title,
      eventType: eventType ?? this.eventType,
      eventDate: eventDate ?? this.eventDate,
      eventTime: eventTime ?? this.eventTime,
      colorHex: colorHex ?? this.colorHex,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'title': title,
      'event_type': eventType,
      'event_date': eventDate.toIso8601String(),
      'event_time': eventTime,
      'color_hex': colorHex,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CalendarEvent.fromDbMap(Map<String, Object?> map) {
    return CalendarEvent(
      id: map['id'] as String,
      examId: map['exam_id'] as String?,
      title: map['title'] as String,
      eventType: map['event_type'] as String? ?? 'custom',
      eventDate: DateTime.tryParse(map['event_date'] as String? ?? '') ??
          DateTime.now(),
      eventTime: map['event_time'] as String? ?? '',
      colorHex: map['color_hex'] as String? ?? '#F472B6',
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory CalendarEvent.fromJson(Map<String, dynamic> json) =>
      CalendarEvent.fromDbMap(json.cast<String, Object?>());
}

class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.examId,
    this.stageId,
    required this.title,
    required this.category,
    required this.scheduledAt,
    this.offsetDays = 0,
    this.isEnabled = true,
    this.isTriggered = false,
    this.notes = '',
    required this.notificationId,
    required this.createdAt,
  });

  final String id;
  final String examId;
  final String? stageId;
  final String title;
  final String category;
  final DateTime scheduledAt;
  final int offsetDays;
  final bool isEnabled;
  final bool isTriggered;
  final String notes;
  final int notificationId;
  final DateTime createdAt;

  ReminderItem copyWith({
    String? id,
    String? examId,
    String? stageId,
    bool clearStageId = false,
    String? title,
    String? category,
    DateTime? scheduledAt,
    int? offsetDays,
    bool? isEnabled,
    bool? isTriggered,
    String? notes,
    int? notificationId,
    DateTime? createdAt,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      stageId: clearStageId ? null : (stageId ?? this.stageId),
      title: title ?? this.title,
      category: category ?? this.category,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      offsetDays: offsetDays ?? this.offsetDays,
      isEnabled: isEnabled ?? this.isEnabled,
      isTriggered: isTriggered ?? this.isTriggered,
      notes: notes ?? this.notes,
      notificationId: notificationId ?? this.notificationId,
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
      'scheduled_at': scheduledAt.toIso8601String(),
      'offset_days': offsetDays,
      'is_enabled': isEnabled ? 1 : 0,
      'is_triggered': isTriggered ? 1 : 0,
      'notes': notes,
      'notification_id': notificationId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ReminderItem.fromDbMap(Map<String, Object?> map) {
    return ReminderItem(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      stageId: map['stage_id'] as String?,
      title: map['title'] as String,
      category: map['category'] as String? ?? 'custom',
      scheduledAt: DateTime.tryParse(map['scheduled_at'] as String? ?? '') ??
          DateTime.now(),
      offsetDays: map['offset_days'] as int? ?? 0,
      isEnabled: (map['is_enabled'] as int? ?? 1) == 1,
      isTriggered: (map['is_triggered'] as int? ?? 0) == 1,
      notes: map['notes'] as String? ?? '',
      notificationId: map['notification_id'] as int? ?? 0,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory ReminderItem.fromJson(Map<String, dynamic> json) =>
      ReminderItem.fromDbMap(json.cast<String, Object?>());
}

class NotificationHistoryItem {
  const NotificationHistoryItem({
    required this.id,
    this.reminderId,
    this.examId,
    required this.title,
    required this.body,
    required this.triggeredAt,
    this.status = 'scheduled',
  });

  final String id;
  final String? reminderId;
  final String? examId;
  final String title;
  final String body;
  final DateTime triggeredAt;
  final String status;

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'reminder_id': reminderId,
      'exam_id': examId,
      'title': title,
      'body': body,
      'triggered_at': triggeredAt.toIso8601String(),
      'status': status,
    };
  }

  factory NotificationHistoryItem.fromDbMap(Map<String, Object?> map) {
    return NotificationHistoryItem(
      id: map['id'] as String,
      reminderId: map['reminder_id'] as String?,
      examId: map['exam_id'] as String?,
      title: map['title'] as String,
      body: map['body'] as String? ?? '',
      triggeredAt: DateTime.tryParse(map['triggered_at'] as String? ?? '') ??
          DateTime.now(),
      status: map['status'] as String? ?? 'delivered',
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory NotificationHistoryItem.fromJson(Map<String, dynamic> json) =>
      NotificationHistoryItem.fromDbMap(json.cast<String, Object?>());
}

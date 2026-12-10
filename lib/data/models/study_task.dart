class StudyTask {
  const StudyTask({
    required this.id,
    this.examId,
    this.stageId,
    required this.title,
    this.topic = '',
    this.taskType = 'daily_plan',
    this.dueDate,
    this.durationMinutes = 60,
    this.isCompleted = false,
    this.priority = 'medium',
    required this.createdAt,
  });

  final String id;
  final String? examId;
  final String? stageId;
  final String title;
  final String topic;
  /// 'daily_plan', 'goal', 'revision', 'todo'
  final String taskType;
  final DateTime? dueDate;
  final int durationMinutes;
  final bool isCompleted;
  final String priority;
  final DateTime createdAt;

  StudyTask copyWith({
    String? id,
    String? examId,
    bool clearExamId = false,
    String? stageId,
    String? title,
    String? topic,
    String? taskType,
    DateTime? dueDate,
    bool clearDueDate = false,
    int? durationMinutes,
    bool? isCompleted,
    String? priority,
    DateTime? createdAt,
  }) {
    return StudyTask(
      id: id ?? this.id,
      examId: clearExamId ? null : (examId ?? this.examId),
      stageId: stageId ?? this.stageId,
      title: title ?? this.title,
      topic: topic ?? this.topic,
      taskType: taskType ?? this.taskType,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'stage_id': stageId,
      'title': title,
      'topic': topic,
      'task_type': taskType,
      'due_date': dueDate?.toIso8601String(),
      'duration_minutes': durationMinutes,
      'is_completed': isCompleted ? 1 : 0,
      'priority': priority,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory StudyTask.fromDbMap(Map<String, Object?> map) {
    return StudyTask(
      id: map['id'] as String,
      examId: map['exam_id'] as String?,
      stageId: map['stage_id'] as String?,
      title: map['title'] as String,
      topic: map['topic'] as String? ?? '',
      taskType: map['task_type'] as String? ?? 'daily_plan',
      dueDate: map['due_date'] is String && (map['due_date'] as String).isNotEmpty
          ? DateTime.tryParse(map['due_date'] as String)
          : null,
      durationMinutes: map['duration_minutes'] as int? ?? 60,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      priority: map['priority'] as String? ?? 'medium',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory StudyTask.fromJson(Map<String, dynamic> json) =>
      StudyTask.fromDbMap(json.cast<String, Object?>());
}

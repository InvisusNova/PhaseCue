import 'dart:convert';

class NoteItem {
  const NoteItem({
    required this.id,
    this.examId,
    this.stageId,
    required this.title,
    this.content = '',
    this.tags = const [],
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? examId;
  final String? stageId;
  final String title;
  final String content;
  final List<String> tags;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteItem copyWith({
    String? id,
    String? examId,
    bool clearExamId = false,
    String? stageId,
    bool clearStageId = false,
    String? title,
    String? content,
    List<String>? tags,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteItem(
      id: id ?? this.id,
      examId: clearExamId ? null : (examId ?? this.examId),
      stageId: clearStageId ? null : (stageId ?? this.stageId),
      title: title ?? this.title,
      content: content ?? this.content,
      tags: tags ?? this.tags,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'stage_id': stageId,
      'title': title,
      'content': content,
      'tags_json': jsonEncode(tags),
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory NoteItem.fromDbMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['tags_json'] as String? ?? '[]');
    final tags = decoded is List
        ? decoded.map((e) => e.toString()).toList()
        : <String>[];
    return NoteItem(
      id: map['id'] as String,
      examId: map['exam_id'] as String?,
      stageId: map['stage_id'] as String?,
      title: map['title'] as String,
      content: map['content'] as String? ?? '',
      tags: tags,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory NoteItem.fromJson(Map<String, dynamic> json) =>
      NoteItem.fromDbMap(json.cast<String, Object?>());
}

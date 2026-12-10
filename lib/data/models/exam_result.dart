import 'dart:convert';

class SectionScore {
  const SectionScore({
    required this.name,
    required this.score,
    this.maxScore,
  });

  final String name;
  final double score;
  final double? maxScore;

  Map<String, dynamic> toJson() => {
        'name': name,
        'score': score,
        'maxScore': maxScore,
      };

  factory SectionScore.fromJson(Map<String, dynamic> json) => SectionScore(
        name: json['name'] as String? ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0.0,
        maxScore: (json['maxScore'] as num?)?.toDouble(),
      );
}

class ExamResult {
  const ExamResult({
    required this.id,
    required this.examId,
    this.stageId,
    required this.stageName,
    this.examDate,
    this.sectionScores = const [],
    required this.totalScore,
    this.maxScore,
    this.cutoffScore,
    this.rankText = '',
    this.qualificationStatus = 'awaited',
    this.meritStatus = '',
    this.notes = '',
    required this.createdAt,
  });

  final String id;
  final String examId;
  final String? stageId;
  final String stageName;
  final DateTime? examDate;
  final List<SectionScore> sectionScores;
  final double totalScore;
  final double? maxScore;
  final double? cutoffScore;
  final String rankText;
  /// 'qualified', 'notQualified', 'awaited'
  final String qualificationStatus;
  final String meritStatus;
  final String notes;
  final DateTime createdAt;

  ExamResult copyWith({
    String? id,
    String? examId,
    String? stageId,
    String? stageName,
    DateTime? examDate,
    List<SectionScore>? sectionScores,
    double? totalScore,
    double? maxScore,
    double? cutoffScore,
    String? rankText,
    String? qualificationStatus,
    String? meritStatus,
    String? notes,
    DateTime? createdAt,
  }) {
    return ExamResult(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      stageId: stageId ?? this.stageId,
      stageName: stageName ?? this.stageName,
      examDate: examDate ?? this.examDate,
      sectionScores: sectionScores ?? this.sectionScores,
      totalScore: totalScore ?? this.totalScore,
      maxScore: maxScore ?? this.maxScore,
      cutoffScore: cutoffScore ?? this.cutoffScore,
      rankText: rankText ?? this.rankText,
      qualificationStatus: qualificationStatus ?? this.qualificationStatus,
      meritStatus: meritStatus ?? this.meritStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'exam_id': examId,
      'stage_id': stageId,
      'stage_name': stageName,
      'exam_date': examDate?.toIso8601String(),
      'section_scores_json':
          jsonEncode(sectionScores.map((e) => e.toJson()).toList()),
      'total_score': totalScore,
      'max_score': maxScore,
      'cutoff_score': cutoffScore,
      'rank_text': rankText,
      'qualification_status': qualificationStatus,
      'merit_status': meritStatus,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ExamResult.fromDbMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['section_scores_json'] as String? ?? '[]');
    final sections = <SectionScore>[];
    if (decoded is List) {
      for (final item in decoded) {
        if (item is Map) {
          sections.add(SectionScore.fromJson(item.cast<String, dynamic>()));
        }
      }
    }
    return ExamResult(
      id: map['id'] as String,
      examId: map['exam_id'] as String,
      stageId: map['stage_id'] as String?,
      stageName: map['stage_name'] as String? ?? '',
      examDate: map['exam_date'] is String && (map['exam_date'] as String).isNotEmpty
          ? DateTime.tryParse(map['exam_date'] as String)
          : null,
      sectionScores: sections,
      totalScore: (map['total_score'] as num?)?.toDouble() ?? 0.0,
      maxScore: (map['max_score'] as num?)?.toDouble(),
      cutoffScore: (map['cutoff_score'] as num?)?.toDouble(),
      rankText: map['rank_text'] as String? ?? '',
      qualificationStatus: map['qualification_status'] as String? ?? 'awaited',
      meritStatus: map['merit_status'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory ExamResult.fromJson(Map<String, dynamic> json) =>
      ExamResult.fromDbMap(json.cast<String, Object?>());
}

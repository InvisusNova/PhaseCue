import 'dart:convert';

class Exam {
  const Exam({
    required this.id,
    required this.name,
    this.organization = '',
    this.department = '',
    this.category = 'Central Govt',
    this.examType = 'Written Examination',
    this.advtNumber = '',
    this.notificationNumber = '',
    this.description = '',
    this.officialWebsite = '',
    this.officialNotificationRef = '',
    this.appStartDate,
    this.appLastDate,
    this.examDate,
    this.reportingTime = '',
    this.examTime = '',
    this.venue = '',
    this.city = '',
    this.status = 'upcoming',
    this.priority = 'medium',
    this.personalNotes = '',
    this.customFields = const {},
    this.isOfficialDate = false,
    this.isFavorite = false,
    this.isArchived = false,
    this.excludeFromTop5 = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String organization;
  final String department;
  final String category;
  final String examType;
  final String advtNumber;
  final String notificationNumber;
  final String description;
  final String officialWebsite;
  final String officialNotificationRef;
  final DateTime? appStartDate;
  final DateTime? appLastDate;
  final DateTime? examDate;
  final String reportingTime;
  final String examTime;
  final String venue;
  final String city;
  final String status;
  final String priority;
  final String personalNotes;
  final Map<String, String> customFields;
  final bool isOfficialDate;
  final bool isFavorite;
  final bool isArchived;
  final bool excludeFromTop5;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isEligibleForTop5 =>
      !isArchived &&
      !excludeFromTop5 &&
      status != 'completed' &&
      status != 'cancelled' &&
      examDate != null;

  Exam copyWith({
    String? id,
    String? name,
    String? organization,
    String? department,
    String? category,
    String? examType,
    String? advtNumber,
    String? notificationNumber,
    String? description,
    String? officialWebsite,
    String? officialNotificationRef,
    DateTime? appStartDate,
    bool clearAppStartDate = false,
    DateTime? appLastDate,
    bool clearAppLastDate = false,
    DateTime? examDate,
    bool clearExamDate = false,
    String? reportingTime,
    String? examTime,
    String? venue,
    String? city,
    String? status,
    String? priority,
    String? personalNotes,
    Map<String, String>? customFields,
    bool? isOfficialDate,
    bool? isFavorite,
    bool? isArchived,
    bool? excludeFromTop5,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Exam(
      id: id ?? this.id,
      name: name ?? this.name,
      organization: organization ?? this.organization,
      department: department ?? this.department,
      category: category ?? this.category,
      examType: examType ?? this.examType,
      advtNumber: advtNumber ?? this.advtNumber,
      notificationNumber: notificationNumber ?? this.notificationNumber,
      description: description ?? this.description,
      officialWebsite: officialWebsite ?? this.officialWebsite,
      officialNotificationRef:
          officialNotificationRef ?? this.officialNotificationRef,
      appStartDate:
          clearAppStartDate ? null : (appStartDate ?? this.appStartDate),
      appLastDate: clearAppLastDate ? null : (appLastDate ?? this.appLastDate),
      examDate: clearExamDate ? null : (examDate ?? this.examDate),
      reportingTime: reportingTime ?? this.reportingTime,
      examTime: examTime ?? this.examTime,
      venue: venue ?? this.venue,
      city: city ?? this.city,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      personalNotes: personalNotes ?? this.personalNotes,
      customFields: customFields ?? this.customFields,
      isOfficialDate: isOfficialDate ?? this.isOfficialDate,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      excludeFromTop5: excludeFromTop5 ?? this.excludeFromTop5,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'name': name,
      'organization': organization,
      'department': department,
      'category': category,
      'exam_type': examType,
      'advt_number': advtNumber,
      'notification_number': notificationNumber,
      'description': description,
      'official_website': officialWebsite,
      'official_notification_ref': officialNotificationRef,
      'app_start_date': appStartDate?.toIso8601String(),
      'app_last_date': appLastDate?.toIso8601String(),
      'exam_date': examDate?.toIso8601String(),
      'reporting_time': reportingTime,
      'exam_time': examTime,
      'venue': venue,
      'city': city,
      'status': status,
      'priority': priority,
      'personal_notes': personalNotes,
      'custom_fields_json': jsonEncode(customFields),
      'is_official_date': isOfficialDate ? 1 : 0,
      'is_favorite': isFavorite ? 1 : 0,
      'is_archived': isArchived ? 1 : 0,
      'exclude_from_top5': excludeFromTop5 ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Exam.fromDbMap(Map<String, Object?> map) {
    final rawCustom = map['custom_fields_json'] as String? ?? '{}';
    final decoded = jsonDecode(rawCustom);
    final customMap = <String, String>{};
    if (decoded is Map) {
      decoded.forEach((k, v) {
        customMap[k.toString()] = v?.toString() ?? '';
      });
    }
    return Exam(
      id: map['id'] as String,
      name: map['name'] as String,
      organization: map['organization'] as String? ?? '',
      department: map['department'] as String? ?? '',
      category: map['category'] as String? ?? 'Central Govt',
      examType: map['exam_type'] as String? ?? 'Written Examination',
      advtNumber: map['advt_number'] as String? ?? '',
      notificationNumber: map['notification_number'] as String? ?? '',
      description: map['description'] as String? ?? '',
      officialWebsite: map['official_website'] as String? ?? '',
      officialNotificationRef:
          map['official_notification_ref'] as String? ?? '',
      appStartDate: _parseDate(map['app_start_date']),
      appLastDate: _parseDate(map['app_last_date']),
      examDate: _parseDate(map['exam_date']),
      reportingTime: map['reporting_time'] as String? ?? '',
      examTime: map['exam_time'] as String? ?? '',
      venue: map['venue'] as String? ?? '',
      city: map['city'] as String? ?? '',
      status: map['status'] as String? ?? 'upcoming',
      priority: map['priority'] as String? ?? 'medium',
      personalNotes: map['personal_notes'] as String? ?? '',
      customFields: customMap,
      isOfficialDate: (map['is_official_date'] as int? ?? 0) == 1,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      isArchived: (map['is_archived'] as int? ?? 0) == 1,
      excludeFromTop5: (map['exclude_from_top5'] as int? ?? 0) == 1,
      createdAt: _parseDate(map['created_at']) ?? DateTime.now(),
      updatedAt: _parseDate(map['updated_at']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory Exam.fromJson(Map<String, dynamic> json) =>
      Exam.fromDbMap(json.cast<String, Object?>());

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

import 'dart:convert';

class WidgetConfig {
  const WidgetConfig({
    required this.id,
    required this.widgetType,
    required this.title,
    this.size = 'medium',
    this.examIds = const [],
    this.themeMode = 'dark',
    this.accentColorHex = '#965CFF',
    this.countdownFormat = 'days',
    this.layoutStyle = 'card',
    this.showStatus = true,
    this.showDates = true,
    this.showRemainingDays = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String widgetType;
  final String title;
  final String size;
  final List<String> examIds;
  final String themeMode;
  final String accentColorHex;
  final String countdownFormat;
  final String layoutStyle;
  final bool showStatus;
  final bool showDates;
  final bool showRemainingDays;
  final DateTime createdAt;
  final DateTime updatedAt;

  WidgetConfig copyWith({
    String? id,
    String? widgetType,
    String? title,
    String? size,
    List<String>? examIds,
    String? themeMode,
    String? accentColorHex,
    String? countdownFormat,
    String? layoutStyle,
    bool? showStatus,
    bool? showDates,
    bool? showRemainingDays,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WidgetConfig(
      id: id ?? this.id,
      widgetType: widgetType ?? this.widgetType,
      title: title ?? this.title,
      size: size ?? this.size,
      examIds: examIds ?? this.examIds,
      themeMode: themeMode ?? this.themeMode,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      countdownFormat: countdownFormat ?? this.countdownFormat,
      layoutStyle: layoutStyle ?? this.layoutStyle,
      showStatus: showStatus ?? this.showStatus,
      showDates: showDates ?? this.showDates,
      showRemainingDays: showRemainingDays ?? this.showRemainingDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'widget_type': widgetType,
      'title': title,
      'size': size,
      'exam_ids_json': jsonEncode(examIds),
      'theme_mode': themeMode,
      'accent_color_hex': accentColorHex,
      'countdown_format': countdownFormat,
      'layout_style': layoutStyle,
      'show_status': showStatus ? 1 : 0,
      'show_dates': showDates ? 1 : 0,
      'show_remaining_days': showRemainingDays ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory WidgetConfig.fromDbMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['exam_ids_json'] as String? ?? '[]');
    final ids = decoded is List
        ? decoded.map((e) => e.toString()).toList()
        : <String>[];
    return WidgetConfig(
      id: map['id'] as String,
      widgetType: map['widget_type'] as String? ?? 'top5Upcoming',
      title: map['title'] as String? ?? 'PhaseCue Widget',
      size: map['size'] as String? ?? 'medium',
      examIds: ids,
      themeMode: map['theme_mode'] as String? ?? 'dark',
      accentColorHex: map['accent_color_hex'] as String? ?? '#965CFF',
      countdownFormat: map['countdown_format'] as String? ?? 'days',
      layoutStyle: map['layout_style'] as String? ?? 'card',
      showStatus: (map['show_status'] as int? ?? 1) == 1,
      showDates: (map['show_dates'] as int? ?? 1) == 1,
      showRemainingDays: (map['show_remaining_days'] as int? ?? 1) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toDbMap();

  factory WidgetConfig.fromJson(Map<String, dynamic> json) =>
      WidgetConfig.fromDbMap(json.cast<String, Object?>());
}

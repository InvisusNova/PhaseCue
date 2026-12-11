import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../constants/exam_constants.dart';
import 'strings_en.dart';
import 'strings_hi.dart';

/// Application localization handler supporting instant English <-> Hindi switching.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('hi'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  bool get isHindi => locale.languageCode == 'hi';

  String tr(String key) {
    final map = isHindi ? stringsHi : stringsEn;
    return map[key] ?? stringsEn[key] ?? key;
  }

  String statusLabel(String status) => tr('status_$status');

  String priorityLabel(String priority) => tr('priority_$priority');

  String stageTemplateLabel(String key) => tr('stage_$key');

  String resourceTypeLabel(String type) => tr('res_$type');

  String documentCategoryLabel(String cat) => tr('doc_$cat');

  String reminderCategoryLabel(String cat) => tr('rem_$cat');

  String availabilityLabel(String status) => tr('avail_$status');

  String widgetTypeLabel(String type) => tr('wt_$type');

  String widgetSizeLabel(String size) => tr('size_$size');

  String widgetLayoutLabel(String style) => tr('layout_$style');

  String eventTypeLabel(String type) => tr('event_$type');

  String taskTypeLabel(String type) => tr('taskType_$type');

  String examCategoryLabel(String category) {
    final key = ExamConstants.categoryKeys[category];
    return key != null ? tr(key) : category;
  }

  String examTypeLabel(String type) {
    final key = ExamConstants.examTypeKeys[type];
    return key != null ? tr(key) : type;
  }

  String countdownFormatLabel(String fmt) {
    switch (fmt) {
      case 'days':
        return tr('fmtDays');
      case 'daysHours':
        return tr('fmtDaysHours');
      case 'daysHoursMinutes':
        return tr('fmtDaysHoursMinutes');
      case 'daysHoursMinutesSeconds':
        return tr('fmtDaysHoursMinutesSeconds');
      case 'monthsDays':
        return tr('fmtMonthsDays');
      case 'nextStage':
        return tr('fmtNextStage');
      default:
        return tr('fmtDays');
    }
  }

  List<String> get weekdayShortNames => isHindi
      ? const ['रवि', 'सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि']
      : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  List<String> get monthNames => isHindi
      ? const [
          'जनवरी',
          'फ़रवरी',
          'मार्च',
          'अप्रैल',
          'मई',
          'जून',
          'जुलाई',
          'अगस्त',
          'सितंबर',
          'अक्टूबर',
          'नवंबर',
          'दिसंबर',
        ]
      : const [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ];

  List<String> get monthShortNames => isHindi
      ? const [
          'जन',
          'फ़र',
          'मार्च',
          'अप्रै',
          'मई',
          'जून',
          'जुल',
          'अग',
          'सित',
          'अक्टू',
          'नव',
          'दिस',
        ]
      : const [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'hi';

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

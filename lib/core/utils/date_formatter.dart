import '../l10n/app_localizations.dart';
import 'countdown_engine.dart';

/// Locale-aware date, time, and countdown formatting helpers (English & Hindi).
abstract final class DateFormatter {
  static String formatDate(DateTime? date, AppLocalizations l10n) {
    if (date == null) return l10n.tr('dateNotSet');
    final local = date.isUtc ? date.toLocal() : date;
    final day = local.day.toString().padLeft(2, '0');
    final mon = l10n.monthShortNames[local.month - 1];
    return '$day $mon ${local.year}';
  }

  static String formatMonthYear(DateTime date, AppLocalizations l10n) {
    final mon = l10n.monthNames[date.month - 1];
    return '$mon ${date.year}';
  }

  static String formatDateTime(DateTime date, AppLocalizations l10n) {
    final local = date.isUtc ? date.toLocal() : date;
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${formatDate(local, l10n)} • $hh:$mm';
  }

  static String formatCompactCountdown(
    DateTime? target,
    AppLocalizations l10n, {
    String format = 'days',
    DateTime? now,
  }) {
    if (target == null) return l10n.tr('dateNotSet');
    final c = CountdownBreakdown.compute(target, now: now);
    if (c.isToday) return l10n.tr('today');
    if (c.isPast) return l10n.tr('past');

    switch (format) {
      case 'daysHours':
        return '${c.days}d ${c.hours}h';
      case 'daysHoursMinutes':
        return '${c.days}d ${c.hours}h ${c.minutes}m';
      case 'daysHoursMinutesSeconds':
        final h = c.hours.toString().padLeft(2, '0');
        final m = c.minutes.toString().padLeft(2, '0');
        final s = c.seconds.toString().padLeft(2, '0');
        return '${c.days}d $h:$m:$s';
      case 'monthsDays':
        if (c.months > 0) {
          return '${c.months} ${l10n.tr('months')} ${c.daysAfterMonths} ${l10n.tr('days')}';
        }
        return formatDaysRemaining(c.calendarDaysRemaining, l10n);
      case 'days':
      default:
        return formatDaysRemaining(c.calendarDaysRemaining, l10n);
    }
  }

  static String formatDaysRemaining(int days, AppLocalizations l10n) {
    if (days == 0) return l10n.tr('today');
    if (days < 0) return l10n.tr('past');
    final unit = days == 1 ? l10n.tr('dayLeft') : l10n.tr('daysLeft');
    return '$days $unit';
  }
}

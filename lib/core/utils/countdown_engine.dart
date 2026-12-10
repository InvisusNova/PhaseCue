/// Accurate local-timezone countdown engine for PhaseCue examinations and stages.
class CountdownBreakdown {
  const CountdownBreakdown({
    required this.targetDate,
    required this.totalDuration,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.months,
    required this.daysAfterMonths,
    required this.calendarDaysRemaining,
    required this.isToday,
    required this.isPast,
  });

  final DateTime targetDate;
  final Duration totalDuration;
  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final int months;
  final int daysAfterMonths;
  final int calendarDaysRemaining;
  final bool isToday;
  final bool isPast;

  static CountdownBreakdown compute(DateTime target, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final localTarget = target.isUtc ? target.toLocal() : target;

    final todayDate = DateTime(current.year, current.month, current.day);
    final targetDayOnly = DateTime(localTarget.year, localTarget.month, localTarget.day);
    final calendarDays = targetDayOnly.difference(todayDate).inDays;

    final diff = localTarget.difference(current);
    final isPast = diff.isNegative && calendarDays < 0;
    final isToday = calendarDays == 0;

    final effectiveDiff = diff.isNegative ? Duration.zero : diff;
    final totalDays = effectiveDiff.inDays;
    final hours = effectiveDiff.inHours % 24;
    final minutes = effectiveDiff.inMinutes % 60;
    final seconds = effectiveDiff.inSeconds % 60;

    // Calendar months + remaining days calculation
    int months = 0;
    int daysAfterMonths = 0;
    if (!isPast && calendarDays > 0) {
      var cursor = todayDate;
      while (true) {
        final nextMonthYear = cursor.month == 12 ? cursor.year + 1 : cursor.year;
        final nextMonth = cursor.month == 12 ? 1 : cursor.month + 1;
        final lastDayOfNextMonth = DateTime(nextMonthYear, nextMonth + 1, 0).day;
        final nextCursor = DateTime(
          nextMonthYear,
          nextMonth,
          cursor.day > lastDayOfNextMonth ? lastDayOfNextMonth : cursor.day,
        );
        if (!nextCursor.isAfter(targetDayOnly)) {
          months++;
          cursor = nextCursor;
        } else {
          break;
        }
      }
      daysAfterMonths = targetDayOnly.difference(cursor).inDays;
    }

    return CountdownBreakdown(
      targetDate: localTarget,
      totalDuration: effectiveDiff,
      days: totalDays,
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      months: months,
      daysAfterMonths: daysAfterMonths,
      calendarDaysRemaining: calendarDays,
      isToday: isToday,
      isPast: isPast,
    );
  }
}

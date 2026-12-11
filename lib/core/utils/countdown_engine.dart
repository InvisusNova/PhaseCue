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

  bool get hasElapsed => totalDuration <= Duration.zero;

  static CountdownBreakdown compute(DateTime target, {DateTime? now}) {
    final rawNow = now ?? DateTime.now();
    final current = rawNow.isUtc ? rawNow.toLocal() : rawNow;
    final localTarget = target.isUtc ? target.toLocal() : target;

    final todayUtc = DateTime.utc(current.year, current.month, current.day);
    final targetUtc =
        DateTime.utc(localTarget.year, localTarget.month, localTarget.day);
    final calendarDays = targetUtc.difference(todayUtc).inDays;

    final diff = localTarget.difference(current);
    final isPast = diff.isNegative && calendarDays < 0;
    final isToday = calendarDays == 0;

    final effectiveDiff = diff.isNegative ? Duration.zero : diff;
    final totalDays = effectiveDiff.inDays;
    final hours = effectiveDiff.inHours % 24;
    final minutes = effectiveDiff.inMinutes % 60;
    final seconds = effectiveDiff.inSeconds % 60;

    // Calendar months + remaining days anchored on original day of month.
    int months = 0;
    int daysAfterMonths = 0;
    if (!isPast && calendarDays > 0) {
      var cursorUtc = todayUtc;
      final baseMonthIndex = current.year * 12 + (current.month - 1);
      while (true) {
        final nextMonthIndex = baseMonthIndex + months + 1;
        final nextYear = nextMonthIndex ~/ 12;
        final nextMonth = (nextMonthIndex % 12) + 1;
        final lastDayOfNextMonth = DateTime.utc(nextYear, nextMonth + 1, 0).day;
        final nextCursorUtc = DateTime.utc(
          nextYear,
          nextMonth,
          current.day > lastDayOfNextMonth ? lastDayOfNextMonth : current.day,
        );
        if (!nextCursorUtc.isAfter(targetUtc)) {
          months++;
          cursorUtc = nextCursorUtc;
        } else {
          break;
        }
      }
      daysAfterMonths = targetUtc.difference(cursorUtc).inDays;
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

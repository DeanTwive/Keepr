import 'package:intl/intl.dart';

import '../utils/cycle_calculator.dart';

/// Supported user income / payday schedules.
enum IncomeScheduleType {
  daily(storageKey: 'daily', label: 'Every day'),
  weekly(storageKey: 'weekly', label: 'Every week'),
  semiMonthly(storageKey: 'semi_monthly', label: 'Twice a month'),
  monthly(storageKey: 'monthly', label: 'Once a month');

  const IncomeScheduleType({required this.storageKey, required this.label});

  final String storageKey;
  final String label;

  static IncomeScheduleType fromStorageKey(String? key) {
    return switch (key) {
      'daily' => IncomeScheduleType.daily,
      'weekly' => IncomeScheduleType.weekly,
      'semi_monthly' => IncomeScheduleType.semiMonthly,
      _ => IncomeScheduleType.monthly,
    };
  }
}

/// Pure domain model describing when the user receives their income/payday.
class IncomeSchedule {
  const IncomeSchedule({
    required this.type,
    required this.days,
  });

  final IncomeScheduleType type;

  /// For [IncomeScheduleType.weekly]: 1 (Mon) .. 7 (Sun).
  /// For [IncomeScheduleType.monthly]: 1 element [dayOfMonth] (1..31).
  /// For [IncomeScheduleType.semiMonthly]: 2 sorted elements e.g. [15, 30].
  /// For [IncomeScheduleType.daily]: empty.
  final List<int> days;

  static const _weekdayNames = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  static final DateFormat _shortDate = DateFormat('MMM d');

  static IncomeSchedule fromStorage({
    required String? typeKey,
    required String? daysCsv,
    int fallbackDay = 1,
  }) {
    final type = IncomeScheduleType.fromStorageKey(typeKey);
    final parsed = (daysCsv ?? '')
        .split(',')
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .toList();

    switch (type) {
      case IncomeScheduleType.daily:
        return const IncomeSchedule(type: IncomeScheduleType.daily, days: []);
      case IncomeScheduleType.weekly:
        final wd = (parsed.isNotEmpty ? parsed.first : DateTime.friday).clamp(
          1,
          7,
        );
        return IncomeSchedule(type: IncomeScheduleType.weekly, days: [wd]);
      case IncomeScheduleType.semiMonthly:
        final d1 = (parsed.isNotEmpty ? parsed[0] : 15).clamp(1, 31);
        final d2 = (parsed.length > 1 ? parsed[1] : 30).clamp(1, 31);
        final sorted = [d1, d2]..sort();
        return IncomeSchedule(
          type: IncomeScheduleType.semiMonthly,
          days: sorted,
        );
      case IncomeScheduleType.monthly:
        final d = (parsed.isNotEmpty ? parsed.first : fallbackDay).clamp(1, 31);
        return IncomeSchedule(type: IncomeScheduleType.monthly, days: [d]);
    }
  }

  String toDaysCsv() => days.join(',');

  String describe() {
    return switch (type) {
      IncomeScheduleType.daily => 'Every day',
      IncomeScheduleType.weekly =>
        'Every ${_weekdayNames[(days.isNotEmpty ? days.first : 5).clamp(1, 7)]}',
      IncomeScheduleType.semiMonthly =>
        days.length >= 2
            ? 'Every ${_ordinal(days[0])} & ${_ordinal(days[1])}'
            : 'Every 15th & 30th',
      IncomeScheduleType.monthly =>
        'Every ${_ordinal((days.isNotEmpty ? days.first : 1).clamp(1, 31))}',
    };
  }

  /// Computes the next upcoming income date on or after [now] (date-only).
  DateTime nextDate(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    switch (type) {
      case IncomeScheduleType.daily:
        return today;

      case IncomeScheduleType.weekly:
        final targetWd = (days.isNotEmpty ? days.first : DateTime.friday).clamp(
          1,
          7,
        );
        final delta = (targetWd - today.weekday + 7) % 7;
        return today.add(Duration(days: delta));

      case IncomeScheduleType.monthly:
      case IncomeScheduleType.semiMonthly:
        final targetDays = days.isEmpty
            ? (type == IncomeScheduleType.semiMonthly ? [15, 30] : [1])
            : (List<int>.from(days)..sort());

        // Check candidates in this month first, then next month (clamped for Feb/30-day months).
        for (final d in targetDays) {
          final candidate = CycleCalculator.clampDayInMonth(
            today.year,
            today.month,
            d,
          );
          if (!candidate.isBefore(today)) {
            return candidate;
          }
        }
        final nextYear = today.month == 12 ? today.year + 1 : today.year;
        final nextMonth = today.month == 12 ? 1 : today.month + 1;
        return CycleCalculator.clampDayInMonth(
          nextYear,
          nextMonth,
          targetDays.first,
        );
    }
  }

  String nextPaydaySummary(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final next = nextDate(today);
    final diff = next.difference(today).inDays;
    if (type == IncomeScheduleType.daily) return 'Every day';
    if (diff == 0) return 'Payday is today (${_shortDate.format(next)})';
    if (diff == 1) return 'Next payday tomorrow (${_shortDate.format(next)})';
    return 'Next payday ${_shortDate.format(next)} (in $diff days)';
  }

  static String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }
}

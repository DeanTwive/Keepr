import 'package:intl/intl.dart';

import 'budget_cycle.dart';
import '../utils/cycle_calculator.dart';

/// Supported user income / budget replenishment schedules.
enum IncomeScheduleType {
  daily(storageKey: 'daily', label: 'Every day'),
  weekly(storageKey: 'weekly', label: 'Weekly / custom days'),
  semiMonthly(storageKey: 'semi_monthly', label: 'Custom dates'),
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

/// Pure domain model describing when the user's budget/income replenishes.
///
/// Supports everyday real-world scenarios:
/// - Daily (`daily`)
/// - Single weekday (`weekly`, e.g. `[5]` = every Friday)
/// - Multi-weekday allowance (`weekly`, e.g. `[1, 2, 5]` = every Mon, Tue & Fri)
/// - Twice a month (`semiMonthly`, e.g. `[15, 30]` = every 15th & 30th)
/// - Once a month (`monthly`, e.g. `[1]` or `[30]`, clamped safely for Feb/30-day months)
class IncomeSchedule {
  const IncomeSchedule({
    required this.type,
    required this.days,
  });

  final IncomeScheduleType type;

  /// For [IncomeScheduleType.weekly]: 1..7 sorted distinct weekdays (1 = Mon .. 7 = Sun).
  /// For [IncomeScheduleType.monthly]: 1 element [dayOfMonth] (1..31).
  /// For [IncomeScheduleType.semiMonthly]: 2 sorted distinct elements e.g. [15, 30].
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

  static const _weekdayShort = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };

  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _fullDay = DateFormat('EEE, MMM d');

  /// Matching [BudgetCycle] bucket for Home dashboard compatibility.
  BudgetCycle get linkedBudgetCycle => switch (type) {
    IncomeScheduleType.daily => BudgetCycle.daily,
    IncomeScheduleType.weekly => BudgetCycle.weekly,
    IncomeScheduleType.semiMonthly => BudgetCycle.monthly,
    IncomeScheduleType.monthly => BudgetCycle.monthly,
  };

  /// True when the schedule defines custom replenishment dates beyond a plain
  /// calendar month/week (e.g., 2x/month or multi-weekday student allowance).
  bool get hasCustomDates => switch (type) {
    IncomeScheduleType.semiMonthly => true,
    IncomeScheduleType.weekly => days.length > 1,
    IncomeScheduleType.monthly => days.isNotEmpty && days.first != 1,
    IncomeScheduleType.daily => false,
  };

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
        final uniqueWeekdays = parsed
            .map((d) => d.clamp(1, 7))
            .toSet()
            .toList()
          ..sort();
        if (uniqueWeekdays.isEmpty) {
          uniqueWeekdays.add(DateTime.monday);
        }
        return IncomeSchedule(
          type: IncomeScheduleType.weekly,
          days: uniqueWeekdays,
        );
      case IncomeScheduleType.semiMonthly:
        final uniqueDays = parsed.map((d) => d.clamp(1, 31)).toSet().toList()
          ..sort();
        if (uniqueDays.isEmpty) {
          uniqueDays.addAll(const [15, 30]);
        }
        return IncomeSchedule(
          type: IncomeScheduleType.semiMonthly,
          days: uniqueDays,
        );
      case IncomeScheduleType.monthly:
        final d = (parsed.isNotEmpty ? parsed.first : fallbackDay).clamp(1, 31);
        return IncomeSchedule(type: IncomeScheduleType.monthly, days: [d]);
    }
  }

  String toDaysCsv() => days.join(',');

  String describe() {
    switch (type) {
      case IncomeScheduleType.daily:
        return 'Every day';
      case IncomeScheduleType.weekly:
        final unique = days.map((d) => d.clamp(1, 7)).toSet().toList()..sort();
        if (unique.isEmpty) return 'Every Monday';
        if (unique.length == 7) return 'Every day';
        if (unique.length == 1) {
          return 'Every ${_weekdayNames[unique.first]}';
        }
        final labels = unique.map((d) => _weekdayShort[d]!).toList();
        if (labels.length == 2) {
          return 'Every ${labels[0]} & ${labels[1]}';
        }
        return 'Every ${labels.sublist(0, labels.length - 1).join(', ')} & ${labels.last}';
      case IncomeScheduleType.semiMonthly:
        final unique = days.map((d) => d.clamp(1, 31)).toSet().toList()..sort();
        if (unique.isEmpty) return 'Every 15th & 30th';
        if (unique.length == 1) return 'Every ${_ordinal(unique.first)}';
        final labels = unique.map(_ordinal).toList();
        if (labels.length == 2) return 'Every ${labels[0]} & ${labels[1]}';
        return 'Every ${labels.sublist(0, labels.length - 1).join(', ')} & ${labels.last}';
      case IncomeScheduleType.monthly:
        return 'Every ${_ordinal((days.isNotEmpty ? days.first : 1).clamp(1, 31))}';
    }
  }

  /// Computes the next upcoming scheduled date on or after [now] (date-only).
  DateTime nextDate(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    switch (type) {
      case IncomeScheduleType.daily:
        return today;

      case IncomeScheduleType.weekly:
        final targetDays = _normalizedWeekdays();
        for (var offset = 0; offset < 7; offset++) {
          final candidate = today.add(Duration(days: offset));
          if (targetDays.contains(candidate.weekday)) {
            return candidate;
          }
        }
        return today;

      case IncomeScheduleType.monthly:
      case IncomeScheduleType.semiMonthly:
        final targetDays = _normalizedMonthDays();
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

  /// Computes the most recent scheduled date on or before [now] (date-only).
  DateTime previousOrTodayDate(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    switch (type) {
      case IncomeScheduleType.daily:
        return today;

      case IncomeScheduleType.weekly:
        final targetDays = _normalizedWeekdays();
        for (var offset = 0; offset < 7; offset++) {
          final candidate = today.subtract(Duration(days: offset));
          if (targetDays.contains(candidate.weekday)) {
            return candidate;
          }
        }
        return today;

      case IncomeScheduleType.monthly:
      case IncomeScheduleType.semiMonthly:
        final targetDays = _normalizedMonthDays();
        // Check this month in descending order so we get the latest date <= today.
        for (var i = targetDays.length - 1; i >= 0; i--) {
          final candidate = CycleCalculator.clampDayInMonth(
            today.year,
            today.month,
            targetDays[i],
          );
          if (!candidate.isAfter(today)) {
            return candidate;
          }
        }
        final prevYear = today.month == 1 ? today.year - 1 : today.year;
        final prevMonth = today.month == 1 ? 12 : today.month - 1;
        return CycleCalculator.clampDayInMonth(
          prevYear,
          prevMonth,
          targetDays.last,
        );
    }
  }

  /// Computes the next scheduled date strictly after [now] (date-only).
  DateTime nextDateAfter(DateTime now) {
    final tomorrow = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 1),
    );
    return nextDate(tomorrow);
  }

  /// Computes the active budget period `[start, endExclusive)` containing [now]
  /// based on this exact schedule (daily, single/multi-weekday, 2x/month, or monthly).
  CyclePeriod currentBudgetPeriod(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = previousOrTodayDate(today);
    final endExclusive = nextDateAfter(today);
    final totalDays = endExclusive.difference(start).inDays.clamp(1, 366);
    final daysRemaining = endExclusive
        .difference(today)
        .inDays
        .clamp(1, totalDays);

    final inclusiveEnd = endExclusive.subtract(const Duration(days: 1));
    final String label;
    if (type == IncomeScheduleType.daily || totalDays == 1) {
      label = _fullDay.format(start);
    } else if (type == IncomeScheduleType.monthly &&
        days.isNotEmpty &&
        days.first == 1 &&
        start.day == 1) {
      label = _monthYear.format(start);
    } else {
      label = '${_shortDate.format(start)} – ${_shortDate.format(inclusiveEnd)}';
    }

    return CyclePeriod(
      cycle: linkedBudgetCycle,
      start: start,
      endExclusive: endExclusive,
      totalDays: totalDays,
      daysRemainingInclusive: daysRemaining,
      label: label,
    );
  }

  String nextPaydaySummary(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final next = nextDate(today);
    final diff = next.difference(today).inDays;
    if (type == IncomeScheduleType.daily ||
        (type == IncomeScheduleType.weekly &&
            _normalizedWeekdays().length == 7)) {
      return 'Every day';
    }
    if (diff == 0) return 'Next budget day is today (${_shortDate.format(next)})';
    if (diff == 1) {
      return 'Next budget day tomorrow (${_shortDate.format(next)})';
    }
    return 'Next budget day ${_shortDate.format(next)} (in $diff days)';
  }

  List<int> _normalizedWeekdays() {
    final unique = days.map((d) => d.clamp(1, 7)).toSet().toList()..sort();
    return unique.isEmpty ? const [DateTime.monday] : unique;
  }

  List<int> _normalizedMonthDays() {
    if (days.isEmpty) {
      return type == IncomeScheduleType.semiMonthly ? const [15, 30] : const [1];
    }
    final unique = days.map((d) => d.clamp(1, 31)).toSet().toList()..sort();
    return unique;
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

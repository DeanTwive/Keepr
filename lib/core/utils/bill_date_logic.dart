import 'package:intl/intl.dart';

import '../models/budget_cycle.dart';
import 'cycle_calculator.dart';

/// Pure, deterministic date arithmetic for recurring bills and scheduled plans.
///
/// Prevents day-of-month collisions (e.g. picking Jan 5 on Dec 30) from
/// retroactively leaking into the current month's budget or expense list.
abstract final class BillDateLogic {
  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');

  /// Strips time components to a local midnight calendar date.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Resolves a day-of-month preference (1..31) to the next upcoming calendar
  /// date on or after [now].
  ///
  /// Example: on Dec 30, 2026, selecting day `5` returns `Jan 5, 2027`
  /// (never retroactively `Dec 5, 2026`). Selecting day `31` on Dec 30 returns
  /// `Dec 31, 2026`.
  static DateTime nextUpcomingDateForDay({
    required int dayOfMonth,
    required DateTime now,
  }) {
    final today = dateOnly(now);
    final safeDay = dayOfMonth.clamp(1, 31);
    final thisMonthCandidate = CycleCalculator.clampDayInMonth(
      today.year,
      today.month,
      safeDay,
    );
    if (!thisMonthCandidate.isBefore(today)) {
      return thisMonthCandidate;
    }
    final nextYear = today.month == 12 ? today.year + 1 : today.year;
    final nextMonth = today.month == 12 ? 1 : today.month + 1;
    return CycleCalculator.clampDayInMonth(nextYear, nextMonth, safeDay);
  }

  /// Returns `true` if a bill starting on [startDate] with upcoming
  /// [nextDueDate] should be reserved in [period].
  ///
  /// Key invariant:
  /// - Any bill whose [startDate] is on or after `period.endExclusive`
  ///   (e.g. starts Jan 5, 2027 while [period] is Dec 2026) returns `false`,
  ///   so it never deducts from or pollutes the current month's budget.
  /// - Any bill whose [nextDueDate] has already moved into a future period
  ///   (e.g. after marking this cycle's bill paid) also returns `false`.
  static bool isBillActiveInPeriod({
    required DateTime? startDate,
    required DateTime? nextDueDate,
    required DateTime? oneTimeDueDate,
    required BudgetCycle billCycle,
    required CyclePeriod period,
  }) {
    if (startDate != null) {
      final startDay = dateOnly(startDate);
      if (!startDay.isBefore(period.endExclusive)) {
        return false;
      }
    }

    if (billCycle == BudgetCycle.once) {
      final effectiveDue = nextDueDate ?? oneTimeDueDate ?? startDate;
      // If a one-time bill was marked paid (nextDueDate cleared) and had a
      // startDate tracked, once nextDueDate is null and oneTimeDueDate is null
      // it is completed.
      if (effectiveDue == null) return false;
      final dueDay = dateOnly(effectiveDue);
      return !dueDay.isBefore(period.start) &&
          dueDay.isBefore(period.endExclusive);
    }

    if (nextDueDate != null) {
      final nextDay = dateOnly(nextDueDate);
      if (!nextDay.isBefore(period.endExclusive)) {
        return false;
      }
    }

    return true;
  }

  /// Returns `true` when a bill's scheduled due/start date falls in a future
  /// cycle after [period] (used to label Upcoming bills as "Next cycle").
  static bool isScheduledForFuturePeriod({
    required DateTime? startDate,
    required DateTime? nextDueDate,
    required CyclePeriod period,
  }) {
    final anchor = nextDueDate ?? startDate;
    if (anchor == null) return false;
    return !dateOnly(anchor).isBefore(period.endExclusive);
  }

  /// Advances a bill's [currentDueDate] by one billing cycle after the user
  /// marks it paid, clamping month-end days safely across 28/29/30/31-day months.
  ///
  /// Returns `null` for [BudgetCycle.once] bills (signaling completion).
  static DateTime? advanceDueDate({
    required DateTime currentDueDate,
    required BudgetCycle cycle,
    required int anchorDay,
  }) {
    final base = dateOnly(currentDueDate);
    switch (cycle) {
      case BudgetCycle.once:
        return null;
      case BudgetCycle.daily:
        return base.add(const Duration(days: 1));
      case BudgetCycle.weekly:
        return base.add(const Duration(days: 7));
      case BudgetCycle.monthly:
        final nextYear = base.month == 12 ? base.year + 1 : base.year;
        final nextMonth = base.month == 12 ? 1 : base.month + 1;
        return CycleCalculator.clampDayInMonth(
          nextYear,
          nextMonth,
          anchorDay.clamp(1, 31),
        );
    }
  }

  /// Calm, human-friendly due date description relative to [now].
  static String friendlyDueLabel({
    required DateTime dueDate,
    required DateTime now,
  }) {
    final today = dateOnly(now);
    final due = dateOnly(dueDate);
    final diff = due.difference(today).inDays;

    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    if (diff > 1 && diff <= 7) return 'Due in $diff days';
    if (diff < 0) return 'Due ${_shortDate.format(due)}';
    return 'Due ${_shortDate.format(due)}';
  }
}

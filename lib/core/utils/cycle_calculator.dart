import 'package:intl/intl.dart';

import '../models/budget_cycle.dart';
import 'bill_date_logic.dart';

/// Represents a calendar-bounded budget period [start, endExclusive).
class CyclePeriod {
  const CyclePeriod({
    required this.cycle,
    required this.start,
    required this.endExclusive,
    required this.totalDays,
    required this.daysRemainingInclusive,
    required this.label,
  });

  final BudgetCycle cycle;
  final DateTime start;
  final DateTime endExclusive;
  final int totalDays;
  final int daysRemainingInclusive;
  final String label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CyclePeriod &&
          cycle == other.cycle &&
          start == other.start &&
          endExclusive == other.endExclusive &&
          totalDays == other.totalDays &&
          daysRemainingInclusive == other.daysRemainingInclusive &&
          label == other.label;

  @override
  int get hashCode => Object.hash(
    cycle,
    start,
    endExclusive,
    totalDays,
    daysRemainingInclusive,
    label,
  );
}

/// Snapshot of Safe-to-Spend ("Keep Room") math in integer minor units.
class SafeToSpendSummary {
  const SafeToSpendSummary({
    required this.totalBudgetCents,
    required this.totalIncomeCents,
    required this.plannedCategoryLimitsCents,
    required this.recurringBillsBudgetCents,
    required this.upcomingRecurringReserveCents,
    required this.jarBudgetReserveCents,
    required this.totalSpentCents,
    required this.safeToSpendCents,
    required this.dailyRoomCents,
    required this.daysRemaining,
    required this.hasBudgetConfigured,
    required this.hasExplicitOverallBudget,
  });

  final int totalBudgetCents;
  final int totalIncomeCents;
  final int plannedCategoryLimitsCents;
  final int recurringBillsBudgetCents;
  final int upcomingRecurringReserveCents;
  final int jarBudgetReserveCents;
  final int totalSpentCents;
  final int safeToSpendCents;
  final int dailyRoomCents;
  final int daysRemaining;
  final bool hasBudgetConfigured;
  final bool hasExplicitOverallBudget;

  int get totalAvailablePoolCents => totalBudgetCents + totalIncomeCents;

  int get totalReservedCents =>
      upcomingRecurringReserveCents + jarBudgetReserveCents;

  bool get isOverBudget => hasBudgetConfigured && safeToSpendCents < 0;
  int get overBudgetByCents => isOverBudget ? -safeToSpendCents : 0;

  /// True when the user's recurring bills/category/jar limits exceed their
  /// explicit overall budget + logged income (even before spending).
  bool get isPlannedOverBudget =>
      hasExplicitOverallBudget &&
      (plannedCategoryLimitsCents + jarBudgetReserveCents) >
          totalAvailablePoolCents;

  int get plannedOverByCents => isPlannedOverBudget
      ? (plannedCategoryLimitsCents + jarBudgetReserveCents) -
            totalAvailablePoolCents
      : 0;

  bool get isRecurringOverBudget =>
      hasExplicitOverallBudget &&
      (recurringBillsBudgetCents + jarBudgetReserveCents) >
          totalAvailablePoolCents;

  /// Fraction of usable budget spent or reserved (0.0 to 1.0).
  double get progressRatio {
    if (!hasBudgetConfigured || totalAvailablePoolCents <= 0) return 0;
    final consumed = totalSpentCents + totalReservedCents;
    if (consumed <= 0) return 0;
    return (consumed / totalAvailablePoolCents).clamp(0.0, 1.0);
  }
}

/// Verdict tiers for the "Check a buy" affordability evaluator.
enum PurchaseVerdict { noBudget, comfortable, tight, overBudget }

/// Result of checking whether a planned purchase fits the current budget.
class PurchaseCheckResult {
  const PurchaseCheckResult({
    required this.verdict,
    required this.amountCents,
    required this.remainingAfterCents,
    required this.dailyRoomAfterCents,
    required this.overBudgetByCents,
    required this.exceedsCategoryLimit,
    required this.categoryOverByCents,
    required this.daysRemaining,
  });

  final PurchaseVerdict verdict;
  final int amountCents;
  final int remainingAfterCents;
  final int dailyRoomAfterCents;
  final int overBudgetByCents;
  final bool exceedsCategoryLimit;
  final int categoryOverByCents;
  final int daysRemaining;
}

/// Pure, integer-cent domain calculator for budget cycles and Safe-to-Spend math.
abstract final class CycleCalculator {
  static final DateFormat _dayLabel = DateFormat('EEE, MMM d');
  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _monthLabel = DateFormat('MMMM yyyy');

  /// Returns the number of calendar days in [year]/[month] (handles leap years).
  static int daysInMonth(int year, int month) {
    final firstOfNextMonth = month == 12
        ? DateTime(year + 1, 1, 1)
        : DateTime(year, month + 1, 1);
    return firstOfNextMonth.subtract(const Duration(days: 1)).day;
  }

  /// Clamps a preferred day-of-month (e.g. 31) safely to the given month's length.
  static DateTime clampDayInMonth(int year, int month, int preferredDay) {
    final clamped = preferredDay.clamp(1, daysInMonth(year, month));
    return DateTime(year, month, clamped);
  }

  /// Computes the active [CyclePeriod] containing [now].
  static CyclePeriod currentPeriod({
    required BudgetCycle cycle,
    required DateTime now,
    int weekStartDay = DateTime.monday,
    int paydayDayOfMonth = 1,
  }) {
    final today = DateTime(now.year, now.month, now.day);

    switch (cycle) {
      case BudgetCycle.daily:
        final end = today.add(const Duration(days: 1));
        return CyclePeriod(
          cycle: cycle,
          start: today,
          endExclusive: end,
          totalDays: 1,
          daysRemainingInclusive: 1,
          label: _dayLabel.format(today),
        );

      case BudgetCycle.weekly:
        final normalizedWeekStart = weekStartDay.clamp(1, 7);
        final diff = (today.weekday - normalizedWeekStart + 7) % 7;
        final start = today.subtract(Duration(days: diff));
        final end = start.add(const Duration(days: 7));
        final remaining = end.difference(today).inDays.clamp(1, 7);
        final lastDayInclusive = end.subtract(const Duration(days: 1));
        return CyclePeriod(
          cycle: cycle,
          start: start,
          endExclusive: end,
          totalDays: 7,
          daysRemainingInclusive: remaining,
          label:
              '${_shortDate.format(start)} – ${_shortDate.format(lastDayInclusive)}',
        );

      case BudgetCycle.monthly:
      case BudgetCycle.once:
        final normalizedPayday = paydayDayOfMonth.clamp(1, 31);
        DateTime start;
        DateTime end;

        if (normalizedPayday == 1) {
          start = DateTime(today.year, today.month, 1);
          end = today.month == 12
              ? DateTime(today.year + 1, 1, 1)
              : DateTime(today.year, today.month + 1, 1);
          final totalDays = end.difference(start).inDays;
          final remaining = end.difference(today).inDays.clamp(1, totalDays);
          return CyclePeriod(
            cycle: cycle,
            start: start,
            endExclusive: end,
            totalDays: totalDays,
            daysRemainingInclusive: remaining,
            label: _monthLabel.format(start),
          );
        }

        final thisMonthPayday = clampDayInMonth(
          today.year,
          today.month,
          normalizedPayday,
        );
        if (!today.isBefore(thisMonthPayday)) {
          start = thisMonthPayday;
          final nextMonthYear = today.month == 12 ? today.year + 1 : today.year;
          final nextMonth = today.month == 12 ? 1 : today.month + 1;
          end = clampDayInMonth(nextMonthYear, nextMonth, normalizedPayday);
        } else {
          final prevMonthYear = today.month == 1 ? today.year - 1 : today.year;
          final prevMonth = today.month == 1 ? 12 : today.month - 1;
          start = clampDayInMonth(prevMonthYear, prevMonth, normalizedPayday);
          end = thisMonthPayday;
        }

        final totalDays = end.difference(start).inDays.clamp(1, 32);
        final remaining = end.difference(today).inDays.clamp(1, totalDays);
        final lastDayInclusive = end.subtract(const Duration(days: 1));
        return CyclePeriod(
          cycle: cycle,
          start: start,
          endExclusive: end,
          totalDays: totalDays,
          daysRemainingInclusive: remaining,
          label:
              '${_shortDate.format(start)} – ${_shortDate.format(lastDayInclusive)}',
        );
    }
  }

  /// Scales an integer-cent limit from one cycle to another using integer math.
  static int convertLimitToCycle({
    required int limitCents,
    required BudgetCycle fromCycle,
    required BudgetCycle toCycle,
    required int daysInReferenceMonth,
  }) {
    if (limitCents <= 0 ||
        fromCycle == toCycle ||
        fromCycle == BudgetCycle.once) {
      return limitCents;
    }
    final monthDays = daysInReferenceMonth.clamp(28, 31);

    return switch ((fromCycle, toCycle)) {
      (BudgetCycle.daily, BudgetCycle.weekly) => limitCents * 7,
      (BudgetCycle.daily, BudgetCycle.monthly) => limitCents * monthDays,
      (BudgetCycle.weekly, BudgetCycle.daily) => (limitCents + 3) ~/ 7,
      (BudgetCycle.weekly, BudgetCycle.monthly) =>
        (limitCents * monthDays + 3) ~/ 7,
      (BudgetCycle.monthly, BudgetCycle.daily) =>
        (limitCents + (monthDays ~/ 2)) ~/ monthDays,
      (BudgetCycle.monthly, BudgetCycle.weekly) =>
        (limitCents * 7 + (monthDays ~/ 2)) ~/ monthDays,
      _ => limitCents,
    };
  }

  /// Computes the "Keep Room" (Safe-to-Spend) summary for a cycle.
  ///
  /// For recurring bill categories, any unpaid portion of their cycle budget is
  /// automatically reserved before calculating Safe-to-Spend so upcoming bills
  /// are protected before their due date.
  static SafeToSpendSummary computeSafeToSpend({
    required CyclePeriod period,
    required int profileBaseBudgetCents,
    required BudgetCycle profileBaseCycle,
    required List<CategoryBudgetInput> categories,
    required Map<int, int> spentByCategoryId,
    required int totalSpentInCycleCents,
    int totalIncomeInCycleCents = 0,
    List<JarBudgetInput> jarBudgets = const [],
  }) {
    final monthDays = daysInMonth(period.start.year, period.start.month);

    var sumCategoryLimitsCents = 0;
    var recurringBillsBudgetCents = 0;
    var upcomingRecurringReserveCents = 0;

    for (final cat in categories) {
      if (cat.budgetLimitCents <= 0) continue;

      // Recurring and one-time bills only apply to cycles on/after their
      // startDate and matching their nextDueDate — future-month bills (e.g.
      // starting Jan 5 while today is Dec 30) never deduct from this cycle.
      if (cat.isRecurring || cat.budgetCycle == BudgetCycle.once) {
        final activeInPeriod = BillDateLogic.isBillActiveInPeriod(
          startDate: cat.startDate,
          nextDueDate: cat.nextDueDate,
          oneTimeDueDate: cat.oneTimeDueDate,
          billCycle: cat.budgetCycle,
          period: period,
        );
        if (!activeInPeriod) continue;
      }

      final scaledLimit = convertLimitToCycle(
        limitCents: cat.budgetLimitCents,
        fromCycle: cat.budgetCycle,
        toCycle: period.cycle,
        daysInReferenceMonth: monthDays,
      );

      sumCategoryLimitsCents += scaledLimit;

      if (cat.isRecurring) {
        recurringBillsBudgetCents += scaledLimit;
        final spentForBill = spentByCategoryId[cat.id] ?? 0;
        final unpaidPortion = scaledLimit - spentForBill;
        if (unpaidPortion > 0) {
          upcomingRecurringReserveCents += unpaidPortion;
        }
      }
    }

    var jarBudgetReserveCents = 0;
    for (final jar in jarBudgets) {
      if (jar.budgetLimitCents <= 0) continue;
      jarBudgetReserveCents += convertLimitToCycle(
        limitCents: jar.budgetLimitCents,
        fromCycle: jar.budgetCycle,
        toCycle: period.cycle,
        daysInReferenceMonth: monthDays,
      );
    }

    final scaledProfileBudget = convertLimitToCycle(
      limitCents: profileBaseBudgetCents,
      fromCycle: profileBaseCycle,
      toCycle: period.cycle,
      daysInReferenceMonth: monthDays,
    );

    // If the user set an explicit overall budget, treat it as the authoritative
    // ceiling so oversized recurring bills or jar/category limits clearly
    // trigger an over-budget warning instead of silently inflating the budget.
    final hasExplicitOverallBudget = scaledProfileBudget > 0;
    final effectiveBudgetCents = hasExplicitOverallBudget
        ? scaledProfileBudget
        : (sumCategoryLimitsCents + jarBudgetReserveCents);

    final totalPoolCents = effectiveBudgetCents + totalIncomeInCycleCents;
    final hasBudgetConfigured = totalPoolCents > 0;

    final safeToSpendCents = hasBudgetConfigured
        ? totalPoolCents -
              totalSpentInCycleCents -
              upcomingRecurringReserveCents -
              jarBudgetReserveCents
        : 0;

    final dailyRoomCents =
        hasBudgetConfigured &&
            safeToSpendCents > 0 &&
            period.daysRemainingInclusive > 0
        ? safeToSpendCents ~/ period.daysRemainingInclusive
        : 0;

    return SafeToSpendSummary(
      totalBudgetCents: effectiveBudgetCents,
      totalIncomeCents: totalIncomeInCycleCents,
      plannedCategoryLimitsCents: sumCategoryLimitsCents,
      recurringBillsBudgetCents: recurringBillsBudgetCents,
      upcomingRecurringReserveCents: upcomingRecurringReserveCents,
      jarBudgetReserveCents: jarBudgetReserveCents,
      totalSpentCents: totalSpentInCycleCents,
      safeToSpendCents: safeToSpendCents,
      dailyRoomCents: dailyRoomCents,
      daysRemaining: period.daysRemainingInclusive,
      hasBudgetConfigured: hasBudgetConfigured,
      hasExplicitOverallBudget: hasExplicitOverallBudget,
    );
  }

  /// Evaluates whether a planned purchase fits inside the user's current
  /// Safe-to-Spend room (and optional selected category limit).
  static PurchaseCheckResult evaluatePurchase({
    required SafeToSpendSummary summary,
    required int amountCents,
    int? categoryLimitCents,
    int? categorySpentCents,
    bool isCategoryRecurring = false,
  }) {
    if (!summary.hasBudgetConfigured) {
      return PurchaseCheckResult(
        verdict: PurchaseVerdict.noBudget,
        amountCents: amountCents,
        remainingAfterCents: 0,
        dailyRoomAfterCents: 0,
        overBudgetByCents: 0,
        exceedsCategoryLimit: false,
        categoryOverByCents: 0,
        daysRemaining: summary.daysRemaining,
      );
    }

    // If this purchase is paying off an already-reserved recurring bill,
    // only the portion exceeding the unpaid reservation reduces Safe-to-Spend.
    var effectiveImpactCents = amountCents;
    if (isCategoryRecurring &&
        categoryLimitCents != null &&
        categoryLimitCents > 0) {
      final alreadySpent = categorySpentCents ?? 0;
      final unpaidReserve = (categoryLimitCents - alreadySpent).clamp(
        0,
        categoryLimitCents,
      );
      effectiveImpactCents = amountCents > unpaidReserve
          ? amountCents - unpaidReserve
          : 0;
    }

    final remainingAfter = summary.safeToSpendCents - effectiveImpactCents;
    final overBy = remainingAfter < 0 ? -remainingAfter : 0;
    final dailyAfter = remainingAfter > 0 && summary.daysRemaining > 0
        ? remainingAfter ~/ summary.daysRemaining
        : 0;

    var exceedsCategory = false;
    var catOverBy = 0;
    if (categoryLimitCents != null && categoryLimitCents > 0) {
      final projectedCatSpent = (categorySpentCents ?? 0) + amountCents;
      if (projectedCatSpent > categoryLimitCents) {
        exceedsCategory = true;
        catOverBy = projectedCatSpent - categoryLimitCents;
      }
    }

    final PurchaseVerdict verdict;
    if (remainingAfter < 0) {
      verdict = PurchaseVerdict.overBudget;
    } else if (exceedsCategory ||
        (summary.safeToSpendCents > 0 &&
            remainingAfter * 4 < summary.safeToSpendCents)) {
      // Less than 25% of remaining room left after buying, or over category limit.
      verdict = PurchaseVerdict.tight;
    } else {
      verdict = PurchaseVerdict.comfortable;
    }

    return PurchaseCheckResult(
      verdict: verdict,
      amountCents: amountCents,
      remainingAfterCents: remainingAfter,
      dailyRoomAfterCents: dailyAfter,
      overBudgetByCents: overBy,
      exceedsCategoryLimit: exceedsCategory,
      categoryOverByCents: catOverBy,
      daysRemaining: summary.daysRemaining,
    );
  }

  /// Calculates the daily savings helper ("Keep ₱X/day") for a Keep Jar.
  static int calculateJarDailyHelperCents({
    required int targetCents,
    required int savedCents,
    required DateTime? targetDate,
    required DateTime now,
  }) {
    final remaining = targetCents - savedCents;
    if (remaining <= 0 || targetDate == null) return 0;

    final today = DateTime(now.year, now.month, now.day);
    final goalDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final daysLeft = goalDay.difference(today).inDays;
    if (daysLeft <= 0) return remaining;

    // Ceiling integer division so hitting the daily amount guarantees reaching target.
    return (remaining + daysLeft - 1) ~/ daysLeft;
  }
}

/// Lightweight domain input for Safe-to-Spend math (decoupled from Drift rows).
class CategoryBudgetInput {
  const CategoryBudgetInput({
    required this.id,
    required this.budgetLimitCents,
    required this.budgetCycle,
    required this.isRecurring,
    this.startDate,
    this.nextDueDate,
    this.oneTimeDueDate,
  });

  final int id;
  final int budgetLimitCents;
  final BudgetCycle budgetCycle;
  final bool isRecurring;
  final DateTime? startDate;
  final DateTime? nextDueDate;
  final DateTime? oneTimeDueDate;
}

/// Lightweight domain input for per-jar savings budgets.
class JarBudgetInput {
  const JarBudgetInput({
    required this.id,
    required this.budgetLimitCents,
    required this.budgetCycle,
  });

  final int id;
  final int budgetLimitCents;
  final BudgetCycle budgetCycle;
}

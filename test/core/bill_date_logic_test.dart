import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/utils/bill_date_logic.dart';
import 'package:keepr/core/utils/cycle_calculator.dart';

void main() {
  group('BillDateLogic (Dec 30 -> Jan 5 recurring bill bug regression)', () {
    test('resolves day 5 on Dec 30, 2026 to Jan 5, 2027 (never Dec 5, 2026)', () {
      final dec30 = DateTime(2026, 12, 30, 23, 21);
      final resolved = BillDateLogic.nextUpcomingDateForDay(
        dayOfMonth: 5,
        now: dec30,
      );
      expect(resolved, DateTime(2027, 1, 5));

      // Day 31 on Dec 30 stays in December (Dec 31, 2026).
      expect(
        BillDateLogic.nextUpcomingDateForDay(dayOfMonth: 31, now: dec30),
        DateTime(2026, 12, 31),
      );

      // Day 30 on Jan 31 clamps cleanly into Feb 28 in a non-leap year.
      expect(
        BillDateLogic.nextUpcomingDateForDay(
          dayOfMonth: 30,
          now: DateTime(2025, 1, 31),
        ),
        DateTime(2025, 2, 28),
      );
    });

    test('future-month bill (Jan 5, 2027) does NOT deduct from Dec 2026 budget', () {
      final decPeriod = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 30),
      );
      final janPeriod = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2027, 1, 2),
      );

      final janRentBill = CategoryBudgetInput(
        id: 42,
        budgetLimitCents: 800000, // ₱8,000
        budgetCycle: BudgetCycle.monthly,
        isRecurring: true,
        startDate: DateTime(2027, 1, 5),
        nextDueDate: DateTime(2027, 1, 5),
      );

      // December 2026: Jan 5 bill must be completely excluded!
      final decSummary = CycleCalculator.computeSafeToSpend(
        period: decPeriod,
        profileBaseBudgetCents: 2000000, // ₱20,000
        profileBaseCycle: BudgetCycle.monthly,
        categories: [janRentBill],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
      );
      expect(decSummary.recurringBillsBudgetCents, 0);
      expect(decSummary.upcomingRecurringReserveCents, 0);
      expect(decSummary.totalSpentCents, 0);
      expect(decSummary.safeToSpendCents, 2000000);

      // January 2027: Now the Jan 5 bill IS active and reserved.
      final janSummary = CycleCalculator.computeSafeToSpend(
        period: janPeriod,
        profileBaseBudgetCents: 2000000,
        profileBaseCycle: BudgetCycle.monthly,
        categories: [janRentBill],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
      );
      expect(janSummary.recurringBillsBudgetCents, 800000);
      expect(janSummary.upcomingRecurringReserveCents, 800000);
      expect(janSummary.safeToSpendCents, 1200000);
    });

    test('advances due dates safely across leap years and clears Once bills', () {
      // Jan 31 -> Feb 29 (2024 leap) -> Mar 31
      final febLeap = BillDateLogic.advanceDueDate(
        currentDueDate: DateTime(2024, 1, 31),
        cycle: BudgetCycle.monthly,
        anchorDay: 31,
      );
      expect(febLeap, DateTime(2024, 2, 29));
      final marLeap = BillDateLogic.advanceDueDate(
        currentDueDate: febLeap!,
        cycle: BudgetCycle.monthly,
        anchorDay: 31,
      );
      expect(marLeap, DateTime(2024, 3, 31));

      // Non-leap Feb 28
      final febNonLeap = BillDateLogic.advanceDueDate(
        currentDueDate: DateTime(2025, 1, 31),
        cycle: BudgetCycle.monthly,
        anchorDay: 31,
      );
      expect(febNonLeap, DateTime(2025, 2, 28));

      // Weekly (+7d) and Once (null -> completed)
      expect(
        BillDateLogic.advanceDueDate(
          currentDueDate: DateTime(2027, 1, 5),
          cycle: BudgetCycle.weekly,
          anchorDay: 5,
        ),
        DateTime(2027, 1, 12),
      );
      expect(
        BillDateLogic.advanceDueDate(
          currentDueDate: DateTime(2027, 1, 5),
          cycle: BudgetCycle.once,
          anchorDay: 5,
        ),
        isNull,
      );
    });
  });
}

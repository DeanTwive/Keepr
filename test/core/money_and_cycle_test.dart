import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/models/currency_info.dart';
import 'package:keepr/core/models/income_schedule.dart';
import 'package:keepr/core/utils/cycle_calculator.dart';

void main() {
  group('MoneyFormatter (integer-cent safety)', () {
    final php = CurrencyCatalog.byCode('PHP');
    final jpy = CurrencyCatalog.byCode('JPY');

    test('parses and formats 2-decimal currencies without float drift', () {
      expect(MoneyFormatter.parseToMinorUnits('19.99', php), 1999);
      expect(MoneyFormatter.parseToMinorUnits('0.1', php), 10);
      expect(MoneyFormatter.parseToMinorUnits('12,500.50', php), 1250050);
      expect(MoneyFormatter.format(1999, php), '₱19.99');
      expect(MoneyFormatter.format(50000, php), '₱500');
      expect(MoneyFormatter.format(-2550, php), '−₱25.50');
      expect(MoneyFormatter.formatCompact(200000, php), '2k');
      expect(MoneyFormatter.formatCompact(150000, php), '1.5k');
      expect(MoneyFormatter.formatCompact(45000, php), '450');
      expect(MoneyFormatter.formatCompact(-200000, php), '-2k');
      expect(MoneyFormatter.formatCompact(-150000, php), '-1.5k');
      expect(MoneyFormatter.formatCompact(-45000, php), '-450');
      expect(MoneyFormatter.formatCompact(-50, php), '-0.5');
      expect(MoneyFormatter.formatCompact(-45, php), '-0.45');
      expect(MoneyFormatter.formatCompact(-99999, php), '-1k');
      expect(MoneyFormatter.formatCompact(-99995000, php), '-1M');
      expect(MoneyFormatter.formatCompact(-1250000, php), '-13k');
      expect(
        MoneyFormatter.formatCompact(500000, php, showPlusSign: true),
        '+5k',
      );
      expect(MoneyFormatter.formatCompact(0, php), '0');
      expect(
        MoneyFormatter.formatCompact(-200000, php, hideBalance: true),
        '••',
      );
      expect(
        MoneyFormatter.formatCompact(
          200000,
          php,
          hideBalance: true,
          showPlusSign: true,
        ),
        '••',
      );
      expect(MoneyFormatter.formatCompact(-2000, jpy), '-2k');
    });

    test('formats live numeric typing with thousands commas', () {
      final fmt = ThousandsAmountInputFormatter(allowDecimal: true);
      final fmtNoDec = ThousandsAmountInputFormatter(allowDecimal: false);

      TextEditingValue apply(ThousandsAmountInputFormatter f, String input) {
        return f.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: input,
            selection: TextSelection.collapsed(offset: input.length),
          ),
        );
      }

      expect(apply(fmt, '1000').text, '1,000');
      expect(apply(fmt, '20000').text, '20,000');
      expect(apply(fmt, '12500.5').text, '12,500.5');
      expect(apply(fmt, '12500.567').text, '12,500.56');
      expect(apply(fmtNoDec, '20000.99').text, '2,000,099');
    });

    test('handles zero-decimal currencies cleanly', () {
      expect(jpy.supportsDecimals, isFalse);
      expect(MoneyFormatter.parseToMinorUnits('1500', jpy), 1500);
      expect(MoneyFormatter.format(1500, jpy), '¥1,500');
      expect(MoneyFormatter.format(1500, jpy, hideBalance: true), '¥••••');
    });
  });

  group('CycleCalculator (calendar edge cases & Safe-to-Spend)', () {
    test('handles Feb 29 leap year and day-31 payday clamping safely', () {
      expect(CycleCalculator.daysInMonth(2024, 2), 29);
      expect(CycleCalculator.daysInMonth(2025, 2), 28);

      final clampedLeap = CycleCalculator.clampDayInMonth(2024, 2, 31);
      expect(clampedLeap, DateTime(2024, 2, 29));

      final clampedNonLeap = CycleCalculator.clampDayInMonth(2025, 2, 31);
      expect(clampedNonLeap, DateTime(2025, 2, 28));
    });

    test('respects weekly start day (Monday vs Sunday)', () {
      // 2026-12-28 is a Monday.
      final monday = DateTime(2026, 12, 28);
      final weekMon = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.weekly,
        now: monday,
        weekStartDay: DateTime.monday,
      );
      expect(weekMon.start, DateTime(2026, 12, 28));
      expect(weekMon.endExclusive, DateTime(2027, 1, 4));
      expect(weekMon.daysRemainingInclusive, 7);

      final weekSun = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.weekly,
        now: monday,
        weekStartDay: DateTime.sunday,
      );
      expect(weekSun.start, DateTime(2026, 12, 27));
      expect(weekSun.daysRemainingInclusive, 6);
    });

    test('reserves unpaid recurring bills inside Safe-to-Spend', () {
      final period = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 16), // 16 days remaining in Dec (16..31)
      );

      final summary = CycleCalculator.computeSafeToSpend(
        period: period,
        profileBaseBudgetCents: 2000000, // ₱20,000
        profileBaseCycle: BudgetCycle.monthly,
        categories: const [
          CategoryBudgetInput(
            id: 1,
            budgetLimitCents: 800000, // ₱8,000 rent recurring
            budgetCycle: BudgetCycle.monthly,
            isRecurring: true,
          ),
          CategoryBudgetInput(
            id: 2,
            budgetLimitCents: 500000, // ₱5,000 food
            budgetCycle: BudgetCycle.monthly,
            isRecurring: false,
          ),
        ],
        spentByCategoryId: const {2: 200000}, // ₱2,000 spent on food
        totalSpentInCycleCents: 200000,
      );

      // Budget = ₱20,000; Spent = ₱2,000; Unpaid rent reserve = ₱8,000
      // Safe to Spend = ₱10,000
      expect(summary.totalBudgetCents, 2000000);
      expect(summary.upcomingRecurringReserveCents, 800000);
      expect(summary.safeToSpendCents, 1000000);
      expect(summary.isOverBudget, isFalse);
      expect(summary.daysRemaining, 16);
      expect(summary.dailyRoomCents, 1000000 ~/ 16);
    });

    test('reserves per-jar savings budgets inside Safe-to-Spend', () {
      final period = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 20),
      );

      final summary = CycleCalculator.computeSafeToSpend(
        period: period,
        profileBaseBudgetCents: 200000, // ₱2,000
        profileBaseCycle: BudgetCycle.monthly,
        categories: const [],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
        jarBudgets: const [
          JarBudgetInput(
            id: 1,
            budgetLimitCents: 50000, // ₱500 / monthly for a jar
            budgetCycle: BudgetCycle.monthly,
          ),
        ],
      );

      expect(summary.jarBudgetReserveCents, 50000);
      expect(summary.safeToSpendCents, 150000); // ₱1,500 left
      expect(summary.isOverBudget, isFalse);
    });

    test('handles Once bills only in their due cycle and includes income', () {
      final decPeriod = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 20),
      );
      final janPeriod = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2027, 1, 10),
      );

      final onceBill = CategoryBudgetInput(
        id: 9,
        budgetLimitCents: 310000, // ₱3,100 one-time bill
        budgetCycle: BudgetCycle.once,
        isRecurring: true,
        oneTimeDueDate: DateTime(2026, 12, 28),
      );

      final decSummary = CycleCalculator.computeSafeToSpend(
        period: decPeriod,
        profileBaseBudgetCents: 1000000, // ₱10,000
        profileBaseCycle: BudgetCycle.monthly,
        categories: [onceBill],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
        totalIncomeInCycleCents: 200000, // +₱2,000 income
      );
      // Pool = ₱12,000; Once bill reserved in Dec = ₱3,100 -> ₱8,900 left
      expect(decSummary.upcomingRecurringReserveCents, 310000);
      expect(decSummary.totalIncomeCents, 200000);
      expect(decSummary.safeToSpendCents, 890000);

      final janSummary = CycleCalculator.computeSafeToSpend(
        period: janPeriod,
        profileBaseBudgetCents: 1000000,
        profileBaseCycle: BudgetCycle.monthly,
        categories: [onceBill],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
      );
      // In January, Dec's Once bill is no longer reserved!
      expect(janSummary.upcomingRecurringReserveCents, 0);
      expect(janSummary.safeToSpendCents, 1000000);
    });

    test('flags over-budget when recurring bills exceed overall budget', () {
      final period = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 28),
      );

      final summary = CycleCalculator.computeSafeToSpend(
        period: period,
        profileBaseBudgetCents: 220000, // ₱2,200 overall monthly budget
        profileBaseCycle: BudgetCycle.monthly,
        categories: const [
          CategoryBudgetInput(
            id: 1,
            budgetLimitCents: 400000, // ₱4,000 fixed rent bill
            budgetCycle: BudgetCycle.monthly,
            isRecurring: true,
          ),
        ],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
      );

      expect(summary.totalBudgetCents, 220000);
      expect(summary.safeToSpendCents, -180000);
      expect(summary.isOverBudget, isTrue);
      expect(summary.overBudgetByCents, 180000);
      expect(summary.isRecurringOverBudget, isTrue);
    });

    test('evaluates planned purchases as comfortable, tight, or overBudget', () {
      final period = CycleCalculator.currentPeriod(
        cycle: BudgetCycle.monthly,
        now: DateTime(2026, 12, 22), // 10 days left
      );

      final summary = CycleCalculator.computeSafeToSpend(
        period: period,
        profileBaseBudgetCents: 1000000, // ₱10,000
        profileBaseCycle: BudgetCycle.monthly,
        categories: const [],
        spentByCategoryId: const {},
        totalSpentInCycleCents: 0,
      );

      final comfortable = CycleCalculator.evaluatePurchase(
        summary: summary,
        amountCents: 200000, // ₱2,000 -> ₱8,000 left (80%)
      );
      expect(comfortable.verdict, PurchaseVerdict.comfortable);
      expect(comfortable.remainingAfterCents, 800000);

      final tight = CycleCalculator.evaluatePurchase(
        summary: summary,
        amountCents: 900000, // ₱9,000 -> ₱1,000 left (10%)
      );
      expect(tight.verdict, PurchaseVerdict.tight);
      expect(tight.remainingAfterCents, 100000);

      final over = CycleCalculator.evaluatePurchase(
        summary: summary,
        amountCents: 1200000, // ₱12,000 -> -₱2,000
      );
      expect(over.verdict, PurchaseVerdict.overBudget);
      expect(over.overBudgetByCents, 200000);
    });

    test('computes Keep Jar daily helper using ceiling integer math', () {
      final daily = CycleCalculator.calculateJarDailyHelperCents(
        targetCents: 100000, // ₱1,000
        savedCents: 25000, // ₱250 saved -> ₱750 remaining
        targetDate: DateTime(2026, 12, 31),
        now: DateTime(2026, 12, 21), // 10 days left
      );
      expect(daily, 7500); // ₱75/day
    });
  });

  group('IncomeSchedule (payday dates)', () {
    test('supports Every 15 & 30, Every 30 clamped in Feb, Weekly, and Daily', () {
      final semi = IncomeSchedule.fromStorage(
        typeKey: 'semi_monthly',
        daysCsv: '15,30',
      );
      expect(semi.describe(), 'Every 15th & 30th');
      expect(semi.nextDate(DateTime(2026, 12, 16)), DateTime(2026, 12, 30));
      expect(semi.nextDate(DateTime(2026, 12, 31)), DateTime(2027, 1, 15));

      final febClamp = IncomeSchedule.fromStorage(
        typeKey: 'monthly',
        daysCsv: '30',
      );
      expect(febClamp.nextDate(DateTime(2025, 2, 10)), DateTime(2025, 2, 28));

      final weekly = IncomeSchedule.fromStorage(
        typeKey: 'weekly',
        daysCsv: '5', // Friday
      );
      expect(weekly.describe(), 'Every Friday');
      // 2026-12-28 is Monday -> next Friday is 2027-01-01
      expect(weekly.nextDate(DateTime(2026, 12, 28)), DateTime(2027, 1, 1));

      final daily = IncomeSchedule.fromStorage(
        typeKey: 'daily',
        daysCsv: '',
      );
      expect(daily.describe(), 'Every day');
      expect(daily.nextDate(DateTime(2026, 12, 28)), DateTime(2026, 12, 28));
    });

    test(
      'computes exact budget periods for multi-weekday student allowances and 2x/month paydays',
      () {
        // Student getting allowance on Mon (1), Tue (2), and Fri (5).
        final student = IncomeSchedule.fromStorage(
          typeKey: 'weekly',
          daysCsv: '1,2,5',
        );
        expect(student.describe(), 'Every Mon, Tue & Fri');
        expect(student.hasCustomDates, isTrue);

        // Saturday Jan 2, 2027 sits in [Fri Jan 1, Mon Jan 4) -> 3 days.
        final weekendWindow = student.currentBudgetPeriod(DateTime(2027, 1, 2));
        expect(weekendWindow.start, DateTime(2027, 1, 1));
        expect(weekendWindow.endExclusive, DateTime(2027, 1, 4));
        expect(weekendWindow.totalDays, 3);

        // Monday Jan 4, 2027 sits in [Mon Jan 4, Tue Jan 5) -> 1 day.
        final monWindow = student.currentBudgetPeriod(DateTime(2027, 1, 4));
        expect(monWindow.start, DateTime(2027, 1, 4));
        expect(monWindow.endExclusive, DateTime(2027, 1, 5));
        expect(monWindow.totalDays, 1);

        // Tuesday Jan 5, 2027 sits in [Tue Jan 5, Fri Jan 8) -> 3 days.
        final tueWindow = student.currentBudgetPeriod(DateTime(2027, 1, 5));
        expect(tueWindow.start, DateTime(2027, 1, 5));
        expect(tueWindow.endExclusive, DateTime(2027, 1, 8));
        expect(tueWindow.totalDays, 3);

        // Twice a month (15 & 30): Jan 2, 2027 sits in [Dec 30, 2026, Jan 15, 2027) -> 16 days.
        final semi = IncomeSchedule.fromStorage(
          typeKey: 'semi_monthly',
          daysCsv: '15,30',
        );
        final janStartWindow = semi.currentBudgetPeriod(DateTime(2027, 1, 2));
        expect(janStartWindow.start, DateTime(2026, 12, 30));
        expect(janStartWindow.endExclusive, DateTime(2027, 1, 15));
        expect(janStartWindow.totalDays, 16);

        // Feb 28, 2027 (non-leap year, day 30 clamped to Feb 28) -> [Feb 28, Mar 15) = 15 days.
        final febEndWindow = semi.currentBudgetPeriod(DateTime(2027, 2, 28));
        expect(febEndWindow.start, DateTime(2027, 2, 28));
        expect(febEndWindow.endExclusive, DateTime(2027, 3, 15));
        expect(febEndWindow.totalDays, 15);

        // 3 custom dates in a month (5, 15 & 25).
        final threeDates = IncomeSchedule.fromStorage(
          typeKey: 'semi_monthly',
          daysCsv: '5,15,25',
        );
        expect(threeDates.describe(), 'Every 5th, 15th & 25th');
        final midJan = threeDates.currentBudgetPeriod(DateTime(2027, 1, 16));
        expect(midJan.start, DateTime(2027, 1, 15));
        expect(midJan.endExclusive, DateTime(2027, 1, 25));
        expect(midJan.totalDays, 10);
      },
    );
  });
}

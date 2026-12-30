import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/bill_date_logic.dart';
import '../../../core/utils/cycle_calculator.dart';

/// Per-category spending progress scaled to the active Home cycle.
class CategoryProgressItem {
  const CategoryProgressItem({
    required this.category,
    required this.scaledLimitCents,
    required this.spentCents,
  });

  final Category category;
  final int scaledLimitCents;
  final int spentCents;

  bool get hasLimit => scaledLimitCents > 0;
  int get remainingCents => scaledLimitCents - spentCents;
  bool get isOverBudget => hasLimit && spentCents > scaledLimitCents;
  int get overageCents => isOverBudget ? spentCents - scaledLimitCents : 0;

  double get progressRatio {
    if (!hasLimit) return 0;
    return (spentCents / scaledLimitCents).clamp(0.0, 1.0);
  }
}

/// Complete reactive snapshot rendered by the Home "Keep Room" dashboard.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.period,
    required this.summary,
    required this.allCategoryProgress,
    required this.watchlist,
    required this.transactions,
  });

  final CyclePeriod period;
  final SafeToSpendSummary summary;
  final List<CategoryProgressItem> allCategoryProgress;
  final List<CategoryProgressItem> watchlist;
  final List<TransactionWithCategory> transactions;
}

final dashboardSnapshotProvider = Provider<AsyncValue<DashboardSnapshot>>((
  ref,
) {
  final profileAsync = ref.watch(profileStreamProvider);
  final categoriesAsync = ref.watch(activeCategoriesProvider);
  final txsAsync = ref.watch(cycleTransactionsProvider);
  final jarsAsync = ref.watch(jarsStreamProvider);
  final period = ref.watch(activeCyclePeriodProvider);

  if (profileAsync.isLoading ||
      categoriesAsync.isLoading ||
      txsAsync.isLoading) {
    return const AsyncLoading();
  }

  if (profileAsync.hasError) {
    return AsyncError(profileAsync.error!, profileAsync.stackTrace!);
  }
  if (categoriesAsync.hasError) {
    return AsyncError(categoriesAsync.error!, categoriesAsync.stackTrace!);
  }
  if (txsAsync.hasError) {
    return AsyncError(txsAsync.error!, txsAsync.stackTrace!);
  }

  final profile = profileAsync.value;
  final categories = categoriesAsync.value ?? const <Category>[];
  final txs = txsAsync.value ?? const <TransactionWithCategory>[];
  final jars = jarsAsync.value ?? const <KeepJar>[];

  final spentByCategory = <int, int>{};
  var totalSpentCents = 0;
  var totalIncomeCents = 0;
  for (final item in txs) {
    final amount = item.transaction.amountCents;
    final type = TransactionType.fromStorageKey(item.transaction.entryType);
    if (type == TransactionType.income) {
      totalIncomeCents += amount;
    } else {
      totalSpentCents += amount;
      spentByCategory.update(
        item.transaction.categoryId,
        (v) => v + amount,
        ifAbsent: () => amount,
      );
    }
  }

  final monthDays = CycleCalculator.daysInMonth(
    period.start.year,
    period.start.month,
  );

  final budgetInputs = categories
      .map(
        (c) => CategoryBudgetInput(
          id: c.id,
          budgetLimitCents: c.budgetLimitCents,
          budgetCycle: BudgetCycle.fromStorageKey(c.budgetCycle),
          isRecurring: c.isRecurring,
          startDate: c.startDate,
          nextDueDate: c.nextDueDate,
          oneTimeDueDate: c.oneTimeDueDate,
        ),
      )
      .toList(growable: false);

  final jarBudgetInputs = jars
      .map(
        (j) => JarBudgetInput(
          id: j.id,
          budgetLimitCents: j.budgetLimitCents,
          budgetCycle: BudgetCycle.fromStorageKey(j.budgetCycle),
        ),
      )
      .toList(growable: false);

  final summary = CycleCalculator.computeSafeToSpend(
    period: period,
    profileBaseBudgetCents: profile?.cycleBudgetCents ?? 0,
    profileBaseCycle: BudgetCycle.fromStorageKey(profile?.defaultCycle),
    categories: budgetInputs,
    spentByCategoryId: spentByCategory,
    totalSpentInCycleCents: totalSpentCents,
    totalIncomeInCycleCents: totalIncomeCents,
    jarBudgets: jarBudgetInputs,
  );

  final progressList = categories
      .map(
        (cat) {
          final catCycle = BudgetCycle.fromStorageKey(cat.budgetCycle);
          var scaled = CycleCalculator.convertLimitToCycle(
            limitCents: cat.budgetLimitCents,
            fromCycle: catCycle,
            toCycle: period.cycle,
            daysInReferenceMonth: monthDays,
          );
          if (cat.isRecurring || catCycle == BudgetCycle.once) {
            final activeInPeriod = BillDateLogic.isBillActiveInPeriod(
              startDate: cat.startDate,
              nextDueDate: cat.nextDueDate,
              oneTimeDueDate: cat.oneTimeDueDate,
              billCycle: catCycle,
              period: period,
            );
            if (!activeInPeriod) scaled = 0;
          }
          return CategoryProgressItem(
            category: cat,
            scaledLimitCents: scaled,
            spentCents: spentByCategory[cat.id] ?? 0,
          );
        },
      )
      .toList(growable: false);

  final pinned = progressList
      .where((item) => item.category.isWatchlisted)
      .toList(growable: false);

  final watchlist = pinned.isNotEmpty
      ? pinned
      : progressList
          .where((item) => item.hasLimit || item.spentCents > 0)
          .take(3)
          .toList(growable: false);

  return AsyncData(
    DashboardSnapshot(
      period: period,
      summary: summary,
      allCategoryProgress: progressList,
      watchlist: watchlist,
      transactions: txs,
    ),
  );
});

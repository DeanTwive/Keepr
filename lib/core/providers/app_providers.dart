import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../models/budget_cycle.dart';
import '../models/currency_info.dart';
import '../models/income_schedule.dart';
import '../theme/keepr_theme.dart';
import '../utils/cycle_calculator.dart';

/// Authoritative on-device Drift database provider.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Reactive stream of the local user profile.
final profileStreamProvider = StreamProvider<UserProfile?>((ref) {
  return ref.watch(databaseProvider).watchProfile();
});

/// Active currency resolved from the local user profile.
final currencyProvider = Provider<CurrencyInfo>((ref) {
  final code = ref.watch(profileStreamProvider).value?.currencyCode ?? 'PHP';
  return CurrencyCatalog.byCode(code);
});

/// Discreet "Hide Balances" toggle resolved from local profile.
final hideBalancesProvider = Provider<bool>((ref) {
  return ref.watch(profileStreamProvider).value?.hideBalances ?? false;
});

/// Active (non-archived) categories stream.
final activeCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchActiveCategories();
});

/// All categories stream (including archived for historical reporting).
final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchAllCategories();
});

/// Local Keep Jars stream.
final jarsStreamProvider = StreamProvider<List<KeepJar>>((ref) {
  return ref.watch(databaseProvider).watchJars();
});

/// Reactive history entries stream for a specific Keep Jar.
final jarEntriesProvider = StreamProvider.family<List<JarEntry>, int>((
  ref,
  jarId,
) {
  return ref.watch(databaseProvider).watchJarEntries(jarId);
});

/// Active recurring subscriptions and installment plans stream.
final activePlansProvider = StreamProvider<List<RecurringPlanWithCategory>>((
  ref,
) {
  return ref.watch(databaseProvider).watchActivePlansWithCategory();
});

/// Theme mode controller (System / Light / Dark), synced with local profile.
class ThemeModeNotifier extends Notifier<ThemeMode?> {
  @override
  ThemeMode? build() => null;

  void setThemeMode(ThemeMode mode) => state = mode;
}

final themeModeOverrideProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode?>(
  ThemeModeNotifier.new,
);

final themeModeProvider = Provider<ThemeMode>((ref) {
  final override = ref.watch(themeModeOverrideProvider);
  if (override != null) return override;
  final persisted = ref.watch(profileStreamProvider).value?.themeModeName;
  return switch (persisted) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

/// Custom app theme seed color persisted in local SQLite (defaults to green).
final themeSeedColorProvider = Provider<Color>((ref) {
  final value = ref.watch(profileStreamProvider).value?.themeColorValue;
  return KeeprTheme.sanitizeSeedColor(value);
});

/// Selected month displayed on the Home spending calendar.
class CalendarMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }

  void setMonth(DateTime date) {
    state = DateTime(date.year, date.month, 1);
  }
}

final calendarMonthProvider =
    NotifierProvider<CalendarMonthNotifier, DateTime>(
  CalendarMonthNotifier.new,
);

/// Reactive transactions stream for the currently viewed calendar month.
final calendarMonthTransactionsProvider =
    StreamProvider<List<TransactionWithCategory>>((ref) {
  final monthStart = ref.watch(calendarMonthProvider);
  final nextMonth = DateTime(monthStart.year, monthStart.month + 1, 1);
  return ref.watch(databaseProvider).watchTransactionsInRange(
        start: monthStart,
        endExclusive: nextMonth,
      );
});

/// Currently active cycle override on the Home Dashboard.
///
/// Defaults to the user's preferred cycle from their local profile until
/// explicitly toggled by the user.
class SelectedCycleNotifier extends Notifier<BudgetCycle?> {
  @override
  BudgetCycle? build() => null;

  void select(BudgetCycle cycle) => state = cycle;
  void resetToProfileDefault() => state = null;
}

final selectedCycleOverrideProvider =
    NotifierProvider<SelectedCycleNotifier, BudgetCycle?>(
  SelectedCycleNotifier.new,
);

final activeCycleProvider = Provider<BudgetCycle>((ref) {
  final override = ref.watch(selectedCycleOverrideProvider);
  if (override != null) return override;
  final raw = ref.watch(profileStreamProvider).value?.defaultCycle;
  return BudgetCycle.fromStorageKey(raw);
});

/// Current calendar period for the active Home cycle.
///
/// When the user is viewing their default rhythm (no manual cycle override) and
/// configured custom replenishment dates (e.g. 2x/month on 15 & 30 or student
/// allowance on Mon, Tue & Fri), honors that exact [IncomeSchedule] window.
final activeCyclePeriodProvider = Provider<CyclePeriod>((ref) {
  final override = ref.watch(selectedCycleOverrideProvider);
  final cycle = ref.watch(activeCycleProvider);
  final profile = ref.watch(profileStreamProvider).value;
  final now = DateTime.now();

  if (override == null && profile != null) {
    final schedule = IncomeSchedule.fromStorage(
      typeKey: profile.incomeScheduleType,
      daysCsv: profile.incomeScheduleDays,
      fallbackDay: profile.paydayDayOfMonth,
    );
    if (schedule.linkedBudgetCycle == cycle) {
      return schedule.currentBudgetPeriod(now);
    }
  }

  return CycleCalculator.currentPeriod(
    cycle: cycle,
    now: now,
    weekStartDay: profile?.weekStartDay ?? DateTime.monday,
    paydayDayOfMonth: profile?.paydayDayOfMonth ?? 1,
  );
});

/// Reactive transactions stream for the active cycle period.
final cycleTransactionsProvider =
    StreamProvider<List<TransactionWithCategory>>((ref) {
  final period = ref.watch(activeCyclePeriodProvider);
  return ref.watch(databaseProvider).watchTransactionsInRange(
        start: period.start,
        endExclusive: period.endExclusive,
      );
});

/// Recent transactions stream (across all dates) for Home & History.
final recentTransactionsProvider =
    StreamProvider<List<TransactionWithCategory>>((ref) {
  return ref.watch(databaseProvider).watchRecentTransactions(limit: 40);
});

import 'dart:convert';

import 'package:drift/drift.dart';

import '../config/app_version.dart';
import '../models/budget_cycle.dart';
import '../utils/bill_date_logic.dart';
import '../utils/installment_calculator.dart';
import '../utils/jar_milestone_detector.dart';
import 'db_executor_native.dart'
    if (dart.library.js_interop) 'db_executor_web.dart';

part 'app_database.g.dart';

/// Single local on-device user profile (100% offline, no sign-in required).
class UserProfiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get currencyCode => text().withDefault(const Constant('PHP'))();
  TextColumn get defaultCycle =>
      text().withDefault(const Constant('monthly'))();

  /// Optional overall cycle budget in integer minor units (e.g. centavos).
  IntColumn get cycleBudgetCents => integer().withDefault(const Constant(0))();

  /// 1 = Monday .. 7 = Sunday.
  IntColumn get weekStartDay => integer().withDefault(const Constant(1))();

  /// 1..31 preferred monthly cycle start / payday.
  IntColumn get paydayDayOfMonth => integer().withDefault(const Constant(1))();

  /// Income / payday cadence: 'daily' | 'weekly' | 'semi_monthly' | 'monthly'.
  TextColumn get incomeScheduleType =>
      text().withDefault(const Constant('monthly'))();

  /// Comma-separated schedule days (e.g. '15,30', '30', '1', or weekday '5').
  TextColumn get incomeScheduleDays =>
      text().withDefault(const Constant('1'))();

  BoolColumn get hideBalances => boolean().withDefault(const Constant(false))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  /// ARGB int for custom theme accent color (defaults to keepr sage green).
  IntColumn get themeColorValue =>
      integer().withDefault(const Constant(0xFF2D6A4F))();

  /// Persisted theme mode: 'system' | 'light' | 'dark'.
  TextColumn get themeModeName =>
      text().withDefault(const Constant('system'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Budget categories & fixed recurring bills stored in SQLite.
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get iconKey => text().withDefault(const Constant('category'))();
  TextColumn get colorKey => text().withDefault(const Constant('sage'))();

  /// Optional preset/custom `#RRGGBB` hex swatch selected by the user.
  TextColumn get colorHex => text().nullable()();

  /// Budget limit in integer minor units (0 = no explicit limit).
  IntColumn get budgetLimitCents => integer().withDefault(const Constant(0))();
  TextColumn get budgetCycle => text().withDefault(const Constant('monthly'))();

  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  IntColumn get dueDayOfMonth => integer().nullable()();

  /// Full calendar date when a recurring or one-time bill starts / is first due.
  DateTimeColumn get startDate => dateTime().nullable()();

  /// Next scheduled unpaid occurrence of this bill (advances when marked paid).
  DateTimeColumn get nextDueDate => dateTime().nullable()();

  /// Legacy specific due date when a bill's frequency is 'once'.
  DateTimeColumn get oneTimeDueDate => dateTime().nullable()();

  BoolColumn get isWatchlisted =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get rolloverEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Recurring subscription and installment/loan plans stored locally in SQLite.
class RecurringPlans extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'subscription' or 'installment'.
  TextColumn get planKind => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Per-cycle subscription amount or base monthly installment share.
  IntColumn get amountCents => integer()();

  /// Full principal total for installments (0 for open-ended subscriptions).
  IntColumn get totalAmountCents => integer().withDefault(const Constant(0))();

  /// 'weekly' | 'monthly' | 'yearly'.
  TextColumn get cadence => text().withDefault(const Constant('monthly'))();

  /// Total number of months for installments (null for open-ended subscriptions).
  IntColumn get totalInstallments => integer().nullable()();

  /// Original 1..31 day-of-month anchor for month-end clamping.
  IntColumn get anchorDay => integer().withDefault(const Constant(1))();

  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get nextDueDate => dateTime().nullable()();
  DateTimeColumn get lastGeneratedAt => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Local spending transactions stored strictly in integer minor units.
@TableIndex(name: 'idx_transactions_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'idx_transactions_category_id', columns: {#categoryId})
@TableIndex(name: 'idx_transactions_plan_id', columns: {#planId})
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Always positive integer minor units (never floating-point double).
  IntColumn get amountCents => integer()();

  /// 'expense' or 'income'.
  TextColumn get entryType =>
      text().withDefault(const Constant('expense'))();

  /// 'once' | 'subscription' | 'installment'.
  TextColumn get recurrenceKind =>
      text().withDefault(const Constant('once'))();

  IntColumn get planId => integer()
      .nullable()
      .references(RecurringPlans, #id, onDelete: KeyAction.setNull)();

  IntColumn get installmentIndex => integer().nullable()();
  IntColumn get installmentTotal => integer().nullable()();

  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Named savings goals ("Keep Jars") stored locally on device.
class KeepJars extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get iconKey => text().withDefault(const Constant('savings'))();
  TextColumn get colorKey => text().withDefault(const Constant('sage'))();

  /// Optional relative local file path (e.g. `jar_photos/jar_123.jpg`).
  TextColumn get photoPath => text().nullable()();

  /// Optional goal target in integer minor units (0 = open-ended jar).
  IntColumn get targetCents => integer().withDefault(const Constant(0))();
  IntColumn get savedCents => integer().withDefault(const Constant(0))();

  /// Highest celebrated milestone percentage (0, 25, 50, 75, or 100).
  IntColumn get highestMilestoneCelebrated =>
      integer().withDefault(const Constant(0))();

  /// Optional cycle budget allocated to this jar (auto-reserved from budget).
  IntColumn get budgetLimitCents => integer().withDefault(const Constant(0))();
  TextColumn get budgetCycle => text().withDefault(const Constant('monthly'))();

  DateTimeColumn get targetDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// History log of every deposit (+) and reduction (− with reason) for a Keep Jar.
@TableIndex(name: 'idx_jar_entries_jar_id', columns: {#jarId})
@TableIndex(name: 'idx_jar_entries_occurred_at', columns: {#occurredAt})
class JarEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get jarId =>
      integer().references(KeepJars, #id, onDelete: KeyAction.cascade)();

  /// Positive for money added, negative for money reduced/withdrawn.
  IntColumn get deltaCents => integer()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime().withDefault(currentDateAndTime)();
}

/// Joined view model for displaying a transaction alongside its category.
class TransactionWithCategory {
  const TransactionWithCategory({
    required this.transaction,
    required this.category,
  });

  final Transaction transaction;
  final Category category;
}

/// Joined view model for displaying an active recurring subscription or
/// installment plan alongside its category metadata.
class RecurringPlanWithCategory {
  const RecurringPlanWithCategory({
    required this.plan,
    required this.category,
  });

  final RecurringPlan plan;
  final Category category;
}

/// Offline smart-recall suggestion derived from SQLite transaction history.
class NoteRecallSuggestion {
  const NoteRecallSuggestion({
    required this.note,
    required this.categoryId,
  });

  final String note;
  final int categoryId;
}

/// Result returned from [AppDatabase.addToJar] so callers can trigger subtle
/// milestone celebrations without re-firing on reload.
class JarDepositResult {
  const JarDepositResult({
    required this.jar,
    required this.oldSavedCents,
    required this.newSavedCents,
    required this.actualDeltaCents,
    this.newlyCelebratedMilestone,
  });

  final KeepJar jar;
  final int oldSavedCents;
  final int newSavedCents;
  final int actualDeltaCents;
  final int? newlyCelebratedMilestone;
}

@DriftDatabase(
  tables: [
    UserProfiles,
    Categories,
    RecurringPlans,
    Transactions,
    KeepJars,
    JarEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? createDefaultExecutor());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final entity in allSchemaEntities) {
        if (entity is Index) {
          await _createIndexIfNotExists(entity);
        } else if (entity is TableInfo) {
          await m.createTable(entity);
        } else {
          await m.create(entity);
        }
      }
      await seedDefaultCategoriesIfEmpty();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(keepJars, keepJars.budgetLimitCents);
        await m.addColumn(keepJars, keepJars.budgetCycle);
      }
      if (from < 3) {
        await m.addColumn(userProfiles, userProfiles.themeColorValue);
        await m.addColumn(userProfiles, userProfiles.themeModeName);
        await m.addColumn(categories, categories.oneTimeDueDate);
        await m.addColumn(transactions, transactions.entryType);
      }
      if (from < 4) {
        await m.addColumn(userProfiles, userProfiles.incomeScheduleType);
        await m.addColumn(userProfiles, userProfiles.incomeScheduleDays);
        await m.createTable(jarEntries);
      }
      if (from < 5) {
        await m.addColumn(categories, categories.colorHex);
        await m.addColumn(keepJars, keepJars.photoPath);
        await m.addColumn(keepJars, keepJars.highestMilestoneCelebrated);
        await m.createTable(recurringPlans);
        await m.addColumn(transactions, transactions.recurrenceKind);
        await m.addColumn(transactions, transactions.planId);
        await m.addColumn(transactions, transactions.installmentIndex);
        await m.addColumn(transactions, transactions.installmentTotal);
        await _createIndexIfNotExists(idxTransactionsPlanId);

        // Backfill highestMilestoneCelebrated for pre-existing jars so they
        // never spuriously re-celebrate already-passed milestones.
        final existingJars = await select(keepJars).get();
        for (final jar in existingJars) {
          final reached = JarMilestoneDetector.highestReached(
            savedCents: jar.savedCents,
            targetCents: jar.targetCents,
          );
          if (reached > 0) {
            await (update(keepJars)..where((j) => j.id.equals(jar.id))).write(
              KeepJarsCompanion(
                highestMilestoneCelebrated: Value(reached),
              ),
            );
          }
        }
      }
      if (from < 6) {
        await m.addColumn(categories, categories.startDate);
        await m.addColumn(categories, categories.nextDueDate);
        // When upgrading from < 5, `m.createTable(recurringPlans)` above
        // already creates `recurring_plans` with the v6 `next_due_date` column.
        if (from >= 5) {
          await m.addColumn(recurringPlans, recurringPlans.nextDueDate);
        }

        final now = DateTime.now();
        final existingCats = await (select(categories)
              ..where((c) => c.isRecurring.equals(true)))
            .get();
        for (final cat in existingCats) {
          final cycle = BudgetCycle.fromStorageKey(cat.budgetCycle);
          if (cycle == BudgetCycle.once && cat.oneTimeDueDate != null) {
            final due = BillDateLogic.dateOnly(cat.oneTimeDueDate!);
            await (update(categories)..where((c) => c.id.equals(cat.id))).write(
              CategoriesCompanion(
                startDate: Value(due),
                nextDueDate: Value(due),
              ),
            );
          } else if (cat.dueDayOfMonth != null) {
            final nextDue = BillDateLogic.nextUpcomingDateForDay(
              dayOfMonth: cat.dueDayOfMonth!,
              now: now,
            );
            await (update(categories)..where((c) => c.id.equals(cat.id))).write(
              CategoriesCompanion(nextDueDate: Value(nextDue)),
            );
          }
        }

        final existingPlans = await select(recurringPlans).get();
        for (final plan in existingPlans) {
          if (plan.planKind == 'subscription') {
            final cadence = SubscriptionCadence.fromStorageKey(plan.cadence);
            final nextDue = plan.lastGeneratedAt != null
                ? InstallmentCalculator.nextOccurrence(
                    previous: plan.lastGeneratedAt!,
                    cadence: cadence,
                    anchorDay: plan.anchorDay,
                  )
                : plan.startDate;
            await (update(recurringPlans)..where((p) => p.id.equals(plan.id)))
                .write(RecurringPlansCompanion(nextDueDate: Value(nextDue)));
          }
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Executes `CREATE [UNIQUE] INDEX IF NOT EXISTS` so an interrupted
  /// first-launch (e.g. web IndexedDB restart or OS kill before `user_version`
  /// is persisted) recovers cleanly instead of failing with `index already exists`.
  Future<void> _createIndexIfNotExists(Index index) async {
    final rawSql = index.createStatementsByDialect[SqlDialect.sqlite];
    if (rawSql == null || rawSql.isEmpty) return;
    final sql = rawSql.replaceFirstMapped(
      RegExp(
        r'^CREATE\s+(UNIQUE\s+)?INDEX\s+(?:IF\s+NOT\s+EXISTS\s+)?',
        caseSensitive: false,
      ),
      (m) => 'CREATE ${m.group(1) ?? ''}INDEX IF NOT EXISTS ',
    );
    await customStatement(sql);
  }

  // ---------------------------------------------------------------------------
  // Default Seeding (100% Offline)
  // ---------------------------------------------------------------------------

  Future<void> seedDefaultCategoriesIfEmpty() async {
    final existing = await select(categories).get();
    if (existing.isNotEmpty) return;

    await batch((b) {
      b.insertAll(categories, [
        CategoriesCompanion.insert(
          name: 'Food & Dining',
          iconKey: const Value('restaurant'),
          colorKey: const Value('sage'),
          isWatchlisted: const Value(true),
          sortOrder: const Value(0),
        ),
        CategoriesCompanion.insert(
          name: 'Coffee & Treats',
          iconKey: const Value('coffee'),
          colorKey: const Value('terracotta'),
          isWatchlisted: const Value(true),
          sortOrder: const Value(1),
        ),
        CategoriesCompanion.insert(
          name: 'Groceries',
          iconKey: const Value('groceries'),
          colorKey: const Value('teal'),
          sortOrder: const Value(2),
        ),
        CategoriesCompanion.insert(
          name: 'Transport',
          iconKey: const Value('transport'),
          colorKey: const Value('slate'),
          sortOrder: const Value(3),
        ),
        CategoriesCompanion.insert(
          name: 'Rent & Bills',
          iconKey: const Value('receipt'),
          colorKey: const Value('amber'),
          isRecurring: const Value(true),
          dueDayOfMonth: const Value(1),
          sortOrder: const Value(4),
        ),
        CategoriesCompanion.insert(
          name: 'Subscriptions',
          iconKey: const Value('subscriptions'),
          colorKey: const Value('plum'),
          isRecurring: const Value(true),
          dueDayOfMonth: const Value(15),
          sortOrder: const Value(5),
        ),
        CategoriesCompanion.insert(
          name: 'Health & Care',
          iconKey: const Value('health'),
          colorKey: const Value('coral'),
          sortOrder: const Value(6),
        ),
        CategoriesCompanion.insert(
          name: 'Other',
          iconKey: const Value('category'),
          colorKey: const Value('stone'),
          sortOrder: const Value(7),
        ),
      ]);
    });
  }

  // ---------------------------------------------------------------------------
  // User Profile (Local On-Device)
  // ---------------------------------------------------------------------------

  Stream<UserProfile?> watchProfile() {
    return (select(userProfiles)..where((t) => t.id.equals(1)))
        .watchSingleOrNull();
  }

  Future<UserProfile?> getProfile() {
    return (select(userProfiles)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
  }

  Future<void> completeOnboarding({
    required String name,
    required String currencyCode,
    required BudgetCycle defaultCycle,
    int cycleBudgetCents = 0,
    String? incomeScheduleType,
    String? incomeScheduleDays,
    int? paydayDayOfMonth,
    int? weekStartDay,
  }) async {
    await seedDefaultCategoriesIfEmpty();
    final existing = await getProfile();
    final now = DateTime.now();
    await into(userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        name: Value(name.trim()),
        currencyCode: Value(currencyCode),
        defaultCycle: Value(defaultCycle.storageKey),
        cycleBudgetCents: Value(cycleBudgetCents < 0 ? 0 : cycleBudgetCents),
        weekStartDay: Value(
          (weekStartDay ?? existing?.weekStartDay ?? 1).clamp(1, 7),
        ),
        paydayDayOfMonth: Value(
          (paydayDayOfMonth ?? existing?.paydayDayOfMonth ?? 1).clamp(1, 31),
        ),
        incomeScheduleType: Value(
          incomeScheduleType ?? existing?.incomeScheduleType ?? 'monthly',
        ),
        incomeScheduleDays: Value(
          incomeScheduleDays ?? existing?.incomeScheduleDays ?? '1',
        ),
        hideBalances: Value(existing?.hideBalances ?? false),
        themeColorValue: Value(
          existing?.themeColorValue ?? 0xFF2D6A4F,
        ),
        themeModeName: Value(existing?.themeModeName ?? 'system'),
        onboardingCompleted: const Value(true),
        updatedAt: Value(now),
      ),
    );
  }

  /// Ensures default categories and a draft local profile exist before entering
  /// the live Home spotlight tour (keeps `onboardingCompleted = false` until
  /// the user finishes or skips setup).
  Future<void> prepareOnboardingProfile() async {
    await seedDefaultCategoriesIfEmpty();
    final existing = await getProfile();
    if (existing != null) return;
    final now = DateTime.now();
    await into(userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        onboardingCompleted: const Value(false),
        updatedAt: Value(now),
      ),
    );
  }

  /// Marks onboarding incomplete so the user can replay the 4-stage onboarding
  /// flow from Settings without losing any existing transactions or jars.
  Future<void> resetOnboardingForReplay() async {
    final existing = await getProfile();
    final now = DateTime.now();
    await into(userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        name: Value(existing?.name ?? ''),
        currencyCode: Value(existing?.currencyCode ?? 'PHP'),
        defaultCycle: Value(existing?.defaultCycle ?? 'monthly'),
        cycleBudgetCents: Value(existing?.cycleBudgetCents ?? 0),
        weekStartDay: Value(existing?.weekStartDay ?? 1),
        paydayDayOfMonth: Value(existing?.paydayDayOfMonth ?? 1),
        incomeScheduleType: Value(existing?.incomeScheduleType ?? 'monthly'),
        incomeScheduleDays: Value(existing?.incomeScheduleDays ?? '1'),
        hideBalances: Value(existing?.hideBalances ?? false),
        themeColorValue: Value(
          existing?.themeColorValue ?? 0xFF2D6A4F,
        ),
        themeModeName: Value(existing?.themeModeName ?? 'system'),
        onboardingCompleted: const Value(false),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateProfile({
    String? name,
    String? currencyCode,
    BudgetCycle? defaultCycle,
    int? cycleBudgetCents,
    int? weekStartDay,
    int? paydayDayOfMonth,
    String? incomeScheduleType,
    String? incomeScheduleDays,
    bool? hideBalances,
    int? themeColorValue,
    String? themeModeName,
  }) async {
    final existing = await getProfile();
    final now = DateTime.now();

    await into(userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        name: Value(name?.trim() ?? existing?.name ?? ''),
        currencyCode: Value(currencyCode ?? existing?.currencyCode ?? 'PHP'),
        defaultCycle: Value(
          defaultCycle?.storageKey ?? existing?.defaultCycle ?? 'monthly',
        ),
        cycleBudgetCents: Value(
          cycleBudgetCents ?? existing?.cycleBudgetCents ?? 0,
        ),
        weekStartDay: Value(
          (weekStartDay ?? existing?.weekStartDay ?? 1).clamp(1, 7),
        ),
        paydayDayOfMonth: Value(
          (paydayDayOfMonth ?? existing?.paydayDayOfMonth ?? 1).clamp(1, 31),
        ),
        incomeScheduleType: Value(
          incomeScheduleType ?? existing?.incomeScheduleType ?? 'monthly',
        ),
        incomeScheduleDays: Value(
          incomeScheduleDays ?? existing?.incomeScheduleDays ?? '1',
        ),
        hideBalances: Value(hideBalances ?? existing?.hideBalances ?? false),
        onboardingCompleted: Value(existing?.onboardingCompleted ?? true),
        themeColorValue: Value(
          themeColorValue ?? existing?.themeColorValue ?? 0xFF2D6A4F,
        ),
        themeModeName: Value(
          themeModeName ?? existing?.themeModeName ?? 'system',
        ),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> toggleHideBalances() async {
    final existing = await getProfile();
    final current = existing?.hideBalances ?? false;
    await updateProfile(hideBalances: !current);
  }

  // ---------------------------------------------------------------------------
  // Categories & Calm Rebalancing
  // ---------------------------------------------------------------------------

  Stream<List<Category>> watchActiveCategories() {
    return (select(categories)
          ..where((c) => c.isArchived.equals(false))
          ..orderBy([
            (c) => OrderingTerm.asc(c.sortOrder),
            (c) => OrderingTerm.asc(c.id),
          ]))
        .watch();
  }

  Stream<List<Category>> watchAllCategories() {
    return (select(categories)
          ..orderBy([
            (c) => OrderingTerm.asc(c.isArchived),
            (c) => OrderingTerm.asc(c.sortOrder),
            (c) => OrderingTerm.asc(c.id),
          ]))
        .watch();
  }

  Future<int> createCategory({
    required String name,
    required String iconKey,
    required String colorKey,
    String? colorHex,
    int budgetLimitCents = 0,
    BudgetCycle budgetCycle = BudgetCycle.monthly,
    bool isRecurring = false,
    int? dueDayOfMonth,
    DateTime? startDate,
    DateTime? nextDueDate,
    DateTime? oneTimeDueDate,
    bool isWatchlisted = false,
    bool rolloverEnabled = false,
  }) async {
    final countRow = await select(categories).get();
    final isOnceBill = isRecurring && budgetCycle == BudgetCycle.once;
    final resolvedStart = isRecurring
        ? (startDate != null
              ? BillDateLogic.dateOnly(startDate)
              : (isOnceBill && oneTimeDueDate != null
                    ? BillDateLogic.dateOnly(oneTimeDueDate)
                    : null))
        : null;
    final resolvedNextDue = isRecurring
        ? (nextDueDate != null
              ? BillDateLogic.dateOnly(nextDueDate)
              : resolvedStart)
        : null;
    final resolvedDueDay = isRecurring && !isOnceBill
        ? (dueDayOfMonth ?? resolvedStart?.day ?? 1).clamp(1, 31)
        : null;

    return into(categories).insert(
      CategoriesCompanion.insert(
        name: name.trim(),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        colorHex: Value(colorHex),
        budgetLimitCents: Value(budgetLimitCents < 0 ? 0 : budgetLimitCents),
        budgetCycle: Value(budgetCycle.storageKey),
        isRecurring: Value(isRecurring),
        dueDayOfMonth: Value(resolvedDueDay),
        startDate: Value(resolvedStart),
        nextDueDate: Value(resolvedNextDue),
        oneTimeDueDate: Value(
          isOnceBill
              ? (resolvedNextDue ?? resolvedStart ?? oneTimeDueDate ?? DateTime.now())
              : null,
        ),
        isWatchlisted: Value(isWatchlisted),
        rolloverEnabled: Value(rolloverEnabled),
        sortOrder: Value(countRow.length),
      ),
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required String iconKey,
    required String colorKey,
    String? colorHex,
    required int budgetLimitCents,
    required BudgetCycle budgetCycle,
    required bool isRecurring,
    required int? dueDayOfMonth,
    DateTime? startDate,
    DateTime? nextDueDate,
    bool updateScheduleDates = false,
    DateTime? oneTimeDueDate,
    required bool isWatchlisted,
    required bool rolloverEnabled,
  }) async {
    final isOnceBill = isRecurring && budgetCycle == BudgetCycle.once;
    final resolvedStart = isRecurring
        ? (startDate != null
              ? BillDateLogic.dateOnly(startDate)
              : (isOnceBill && oneTimeDueDate != null
                    ? BillDateLogic.dateOnly(oneTimeDueDate)
                    : null))
        : null;
    final resolvedNextDue = isRecurring
        ? (nextDueDate != null
              ? BillDateLogic.dateOnly(nextDueDate)
              : resolvedStart)
        : null;
    final resolvedDueDay = isRecurring && !isOnceBill
        ? (dueDayOfMonth ?? resolvedStart?.day ?? 1).clamp(1, 31)
        : null;

    await (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        colorHex: Value(colorHex),
        budgetLimitCents: Value(budgetLimitCents < 0 ? 0 : budgetLimitCents),
        budgetCycle: Value(budgetCycle.storageKey),
        isRecurring: Value(isRecurring),
        dueDayOfMonth: Value(resolvedDueDay),
        startDate: updateScheduleDates || !isRecurring || startDate != null
            ? Value(resolvedStart)
            : const Value.absent(),
        nextDueDate: updateScheduleDates || !isRecurring || nextDueDate != null || startDate != null
            ? Value(resolvedNextDue)
            : const Value.absent(),
        oneTimeDueDate: Value(
          isOnceBill
              ? (resolvedNextDue ?? resolvedStart ?? oneTimeDueDate ?? DateTime.now())
              : null,
        ),
        isWatchlisted: Value(isWatchlisted),
        rolloverEnabled: Value(rolloverEnabled),
      ),
    );
  }

  /// Marks an upcoming/scheduled bill as paid: atomically inserts the real
  /// expense transaction and advances [Categories.nextDueDate] to the next
  /// cycle (or clears it for one-time bills).
  Future<bool> markBillAsPaid({
    required int categoryId,
    DateTime? paidAt,
    int? overrideAmountCents,
  }) {
    return transaction(() async {
      final cat = await (select(categories)
            ..where((c) => c.id.equals(categoryId)))
          .getSingleOrNull();
      if (cat == null) return false;

      final amount = overrideAmountCents ?? cat.budgetLimitCents;
      if (amount <= 0) return false;

      final now = paidAt ?? DateTime.now();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          categoryId: cat.id,
          amountCents: amount,
          entryType: const Value('expense'),
          note: Value(cat.name),
          occurredAt: now,
        ),
      );

      final cycle = BudgetCycle.fromStorageKey(cat.budgetCycle);
      final anchorDay =
          cat.dueDayOfMonth ?? cat.startDate?.day ?? cat.nextDueDate?.day ?? now.day;
      final baseDue =
          cat.nextDueDate ?? cat.startDate ?? cat.oneTimeDueDate ?? BillDateLogic.dateOnly(now);
      final advanced = BillDateLogic.advanceDueDate(
        currentDueDate: baseDue,
        cycle: cycle,
        anchorDay: anchorDay,
      );

      await (update(categories)..where((c) => c.id.equals(cat.id))).write(
        CategoriesCompanion(
          nextDueDate: Value(advanced),
          oneTimeDueDate: cycle == BudgetCycle.once
              ? const Value(null)
              : const Value.absent(),
        ),
      );
      return true;
    });
  }

  /// Non-destructive archive so historical transactions remain intact.
  Future<void> archiveCategory(int id) async {
    await (update(categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(
        isArchived: Value(true),
        isWatchlisted: Value(false),
      ),
    );
  }

  /// Calm 1-tap rebalancing: moves integer-cent budget limit from one category
  /// to another atomically inside a SQLite transaction.
  Future<bool> rebalanceCategoryBudget({
    required int fromCategoryId,
    required int toCategoryId,
    required int amountCents,
  }) async {
    if (fromCategoryId == toCategoryId || amountCents <= 0) return false;

    return transaction(() async {
      final fromCat = await (select(categories)
            ..where((c) => c.id.equals(fromCategoryId)))
          .getSingleOrNull();
      final toCat = await (select(categories)
            ..where((c) => c.id.equals(toCategoryId)))
          .getSingleOrNull();

      if (fromCat == null || toCat == null) return false;
      if (fromCat.budgetLimitCents < amountCents) return false;

      await (update(categories)..where((c) => c.id.equals(fromCategoryId)))
          .write(
        CategoriesCompanion(
          budgetLimitCents: Value(fromCat.budgetLimitCents - amountCents),
        ),
      );
      await (update(categories)..where((c) => c.id.equals(toCategoryId)))
          .write(
        CategoriesCompanion(
          budgetLimitCents: Value(toCat.budgetLimitCents + amountCents),
        ),
      );
      return true;
    });
  }

  // ---------------------------------------------------------------------------
  // Transactions & Offline Smart Recall
  // ---------------------------------------------------------------------------

  Stream<List<TransactionWithCategory>> watchTransactionsInRange({
    required DateTime start,
    required DateTime endExclusive,
  }) {
    final query = select(transactions).join([
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(
        transactions.occurredAt.isBiggerOrEqualValue(start) &
            transactions.occurredAt.isSmallerThanValue(endExclusive),
      )
      ..orderBy([
        OrderingTerm.desc(transactions.occurredAt),
        OrderingTerm.desc(transactions.id),
      ]);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => TransactionWithCategory(
              transaction: row.readTable(transactions),
              category: row.readTable(categories),
            ),
          )
          .toList(growable: false),
    );
  }

  Stream<List<TransactionWithCategory>> watchRecentTransactions({
    int limit = 30,
  }) {
    final query = select(transactions).join([
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..orderBy([
        OrderingTerm.desc(transactions.occurredAt),
        OrderingTerm.desc(transactions.id),
      ])
      ..limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => TransactionWithCategory(
              transaction: row.readTable(transactions),
              category: row.readTable(categories),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<int> addTransaction({
    required int categoryId,
    required int amountCents,
    required DateTime occurredAt,
    String note = '',
    TransactionType entryType = TransactionType.expense,
  }) {
    assert(amountCents > 0, 'Transaction amount must be positive.');
    return into(transactions).insert(
      TransactionsCompanion.insert(
        categoryId: categoryId,
        amountCents: amountCents,
        entryType: Value(entryType.storageKey),
        note: Value(note.trim()),
        occurredAt: occurredAt,
      ),
    );
  }

  Future<void> updateTransaction({
    required int id,
    required int categoryId,
    required int amountCents,
    required DateTime occurredAt,
    required String note,
    TransactionType entryType = TransactionType.expense,
  }) async {
    assert(amountCents > 0, 'Transaction amount must be positive.');
    await (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        categoryId: Value(categoryId),
        amountCents: Value(amountCents),
        entryType: Value(entryType.storageKey),
        occurredAt: Value(occurredAt),
        note: Value(note.trim()),
      ),
    );
  }

  Future<void> deleteTransaction(int id) async {
    await (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  /// Offline smart recall: looks up the most recent matching note in SQLite
  /// and returns its previously chosen categoryId.
  Future<int?> recallCategoryForNote(String queryText) async {
    final trimmed = queryText.trim();
    if (trimmed.length < 2) return null;

    final matched = await (select(transactions)
          ..where((t) => t.note.lower().like('%${trimmed.toLowerCase()}%'))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(1))
        .getSingleOrNull();

    return matched?.categoryId;
  }

  /// Returns distinct recent non-empty notes for 1-tap Quick Add recall chips.
  Future<List<NoteRecallSuggestion>> getRecentNoteSuggestions({
    int limit = 6,
  }) async {
    final recent = await (select(transactions)
          ..where((t) => t.note.length.isBiggerThanValue(0))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(40))
        .get();

    final seen = <String>{};
    final result = <NoteRecallSuggestion>[];
    for (final tx in recent) {
      final normalized = tx.note.trim().toLowerCase();
      if (normalized.isEmpty || !seen.add(normalized)) continue;
      result.add(
        NoteRecallSuggestion(note: tx.note.trim(), categoryId: tx.categoryId),
      );
      if (result.length >= limit) break;
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Subscriptions & Installments (Offline Recurring Plans)
  // ---------------------------------------------------------------------------

  Stream<List<RecurringPlan>> watchActivePlans() {
    return (select(recurringPlans)
          ..where((p) => p.isActive.equals(true))
          ..orderBy([(p) => OrderingTerm.desc(p.createdAt)]))
        .watch();
  }

  Stream<List<RecurringPlanWithCategory>> watchActivePlansWithCategory() {
    final query = select(recurringPlans).join([
      innerJoin(categories, categories.id.equalsExp(recurringPlans.categoryId)),
    ])
      ..where(recurringPlans.isActive.equals(true))
      ..orderBy([
        OrderingTerm.asc(recurringPlans.nextDueDate),
        OrderingTerm.desc(recurringPlans.createdAt),
      ]);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => RecurringPlanWithCategory(
              plan: row.readTable(recurringPlans),
              category: row.readTable(categories),
            ),
          )
          .toList(growable: false),
    );
  }

  /// Creates an open-ended subscription plan.
  ///
  /// If [startDate] is in the future (after [now]), the plan stays scheduled
  /// in Upcoming with [RecurringPlans.nextDueDate] = [startDate] and NO
  /// premature transaction is inserted into Expenses or the Calendar.
  Future<int> addSubscriptionExpense({
    required int categoryId,
    required int amountCents,
    required DateTime startDate,
    required SubscriptionCadence cadence,
    String note = '',
    DateTime? now,
  }) {
    assert(amountCents > 0, 'Subscription amount must be positive.');
    final today = BillDateLogic.dateOnly(now ?? DateTime.now());
    final isFutureStart = BillDateLogic.dateOnly(startDate).isAfter(today);
    final anchorDay = startDate.day.clamp(1, 31);

    return transaction(() async {
      final nextDue = isFutureStart
          ? startDate
          : InstallmentCalculator.nextOccurrence(
              previous: startDate,
              cadence: cadence,
              anchorDay: anchorDay,
            );
      final planId = await into(recurringPlans).insert(
        RecurringPlansCompanion.insert(
          planKind: 'subscription',
          categoryId: categoryId,
          amountCents: amountCents,
          cadence: Value(cadence.storageKey),
          anchorDay: Value(anchorDay),
          note: Value(note.trim()),
          startDate: startDate,
          nextDueDate: Value(nextDue),
          lastGeneratedAt: Value(isFutureStart ? null : startDate),
        ),
      );
      if (!isFutureStart) {
        await into(transactions).insert(
          TransactionsCompanion.insert(
            categoryId: categoryId,
            amountCents: amountCents,
            entryType: const Value('expense'),
            recurrenceKind: const Value('subscription'),
            planId: Value(planId),
            note: Value(note.trim()),
            occurredAt: startDate,
          ),
        );
      }
      return planId;
    });
  }

  /// Marks an upcoming subscription plan as paid now, logging the real expense
  /// transaction and advancing [RecurringPlans.nextDueDate].
  Future<bool> markSubscriptionPlanPaid({
    required int planId,
    DateTime? paidAt,
  }) {
    return transaction(() async {
      final plan = await (select(recurringPlans)
            ..where((p) => p.id.equals(planId)))
          .getSingleOrNull();
      if (plan == null || !plan.isActive) return false;

      final now = paidAt ?? DateTime.now();
      final cadence = SubscriptionCadence.fromStorageKey(plan.cadence);
      final currentDue = plan.nextDueDate ?? plan.startDate;
      final nextDue = InstallmentCalculator.nextOccurrence(
        previous: currentDue,
        cadence: cadence,
        anchorDay: plan.anchorDay,
      );

      await into(transactions).insert(
        TransactionsCompanion.insert(
          categoryId: plan.categoryId,
          amountCents: plan.amountCents,
          entryType: const Value('expense'),
          recurrenceKind: const Value('subscription'),
          planId: Value(plan.id),
          note: Value(plan.note),
          occurredAt: now,
        ),
      );

      await (update(recurringPlans)..where((p) => p.id.equals(plan.id))).write(
        RecurringPlansCompanion(
          lastGeneratedAt: Value(currentDue),
          nextDueDate: Value(nextDue),
        ),
      );
      return true;
    });
  }

  /// Splits [totalAmountCents] across [months] exact integer-cent installments
  /// and atomically inserts the plan plus all N scheduled monthly transactions.
  Future<int> addInstallmentExpense({
    required int categoryId,
    required int totalAmountCents,
    required int months,
    required DateTime startDate,
    String note = '',
  }) {
    assert(totalAmountCents > 0, 'Installment total must be positive.');
    assert(months >= 1, 'Installment months must be >= 1.');
    final slices = InstallmentCalculator.buildSchedule(
      totalCents: totalAmountCents,
      months: months,
      startDate: startDate,
    );
    if (slices.isEmpty) {
      throw ArgumentError('Invalid installment parameters.');
    }

    return transaction(() async {
      final baseMonthly = totalAmountCents ~/ months;
      final planId = await into(recurringPlans).insert(
        RecurringPlansCompanion.insert(
          planKind: 'installment',
          categoryId: categoryId,
          amountCents: baseMonthly,
          totalAmountCents: Value(totalAmountCents),
          cadence: const Value('monthly'),
          totalInstallments: Value(months),
          anchorDay: Value(startDate.day.clamp(1, 31)),
          note: Value(note.trim()),
          startDate: startDate,
          lastGeneratedAt: Value(slices.last.occurredAt),
        ),
      );
      for (final slice in slices) {
        await into(transactions).insert(
          TransactionsCompanion.insert(
            categoryId: categoryId,
            amountCents: slice.amountCents,
            entryType: const Value('expense'),
            recurrenceKind: const Value('installment'),
            planId: Value(planId),
            installmentIndex: Value(slice.index),
            installmentTotal: Value(slice.totalCount),
            note: Value(note.trim()),
            occurredAt: slice.occurredAt,
          ),
        );
      }
      return planId;
    });
  }

  /// Idempotently materializes any due occurrences for active subscriptions
  /// up to [now] (safe to call on app startup).
  Future<int> materializeDueSubscriptions(DateTime now) async {
    final activeSubs = await (select(recurringPlans)
          ..where(
            (p) => p.isActive.equals(true) & p.planKind.equals('subscription'),
          ))
        .get();
    if (activeSubs.isEmpty) return 0;

    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    var generatedCount = 0;

    await transaction(() async {
      for (final plan in activeSubs) {
        final cadence = SubscriptionCadence.fromStorageKey(plan.cadence);
        DateTime nextDate;
        if (plan.nextDueDate != null) {
          nextDate = plan.nextDueDate!;
        } else if (plan.lastGeneratedAt != null) {
          nextDate = InstallmentCalculator.nextOccurrence(
            previous: plan.lastGeneratedAt!,
            cadence: cadence,
            anchorDay: plan.anchorDay,
          );
        } else {
          nextDate = plan.startDate;
        }

        DateTime? lastGenerated = plan.lastGeneratedAt;
        // Guard against runaway catch-up if device clock jumps far ahead.
        var safetyIterations = 0;
        while (!nextDate.isAfter(todayEnd) && safetyIterations < 36) {
          await into(transactions).insert(
            TransactionsCompanion.insert(
              categoryId: plan.categoryId,
              amountCents: plan.amountCents,
              entryType: const Value('expense'),
              recurrenceKind: const Value('subscription'),
              planId: Value(plan.id),
              note: Value(plan.note),
              occurredAt: nextDate,
            ),
          );
          lastGenerated = nextDate;
          generatedCount++;
          safetyIterations++;
          nextDate = InstallmentCalculator.nextOccurrence(
            previous: nextDate,
            cadence: cadence,
            anchorDay: plan.anchorDay,
          );
        }

        if (safetyIterations > 0) {
          await (update(recurringPlans)..where((p) => p.id.equals(plan.id)))
              .write(
            RecurringPlansCompanion(
              lastGeneratedAt: Value(lastGenerated),
              nextDueDate: Value(nextDate),
            ),
          );
        }
      }
    });

    return generatedCount;
  }

  Future<void> stopRecurringPlan(int planId) async {
    await (update(recurringPlans)..where((p) => p.id.equals(planId))).write(
      const RecurringPlansCompanion(isActive: Value(false)),
    );
  }

  // ---------------------------------------------------------------------------
  // Keep Jars (Offline Savings Goals)
  // ---------------------------------------------------------------------------

  Stream<List<KeepJar>> watchJars() {
    return (select(keepJars)
          ..orderBy([(j) => OrderingTerm.desc(j.createdAt)]))
        .watch();
  }

  Stream<List<JarEntry>> watchJarEntries(int jarId) {
    return (select(jarEntries)
          ..where((e) => e.jarId.equals(jarId))
          ..orderBy([
            (e) => OrderingTerm.desc(e.occurredAt),
            (e) => OrderingTerm.desc(e.id),
          ]))
        .watch();
  }

  Future<int> createJar({
    required String name,
    int targetCents = 0,
    int savedCents = 0,
    String iconKey = 'savings',
    String colorKey = 'sage',
    String? photoPath,
    DateTime? targetDate,
  }) {
    final safeTarget = targetCents < 0 ? 0 : targetCents;
    final safeSaved = savedCents < 0 ? 0 : savedCents;
    final initialCelebrated = JarMilestoneDetector.highestReached(
      savedCents: safeSaved,
      targetCents: safeTarget,
    );
    return transaction(() async {
      final jarId = await into(keepJars).insert(
        KeepJarsCompanion.insert(
          name: name.trim(),
          targetCents: Value(safeTarget),
          savedCents: Value(safeSaved),
          highestMilestoneCelebrated: Value(initialCelebrated),
          iconKey: Value(iconKey),
          colorKey: Value(colorKey),
          photoPath: Value(photoPath),
          targetDate: Value(targetDate),
        ),
      );
      if (safeSaved > 0) {
        await into(jarEntries).insert(
          JarEntriesCompanion.insert(
            jarId: jarId,
            deltaCents: safeSaved,
            reason: const Value('Starting balance'),
          ),
        );
      }
      return jarId;
    });
  }

  Future<JarDepositResult?> addToJar({
    required int jarId,
    required int deltaCents,
    String reason = '',
  }) async {
    if (deltaCents == 0) return null;
    return transaction(() async {
      final jar = await (select(keepJars)..where((j) => j.id.equals(jarId)))
          .getSingleOrNull();
      if (jar == null) return null;
      final oldSaved = jar.savedCents;
      final updated = (oldSaved + deltaCents).clamp(0, 999999999999);
      final actualDelta = updated - oldSaved;
      if (actualDelta == 0) return null;

      final newlyCelebrated = JarMilestoneDetector.detectNewlyCelebrated(
        oldSavedCents: oldSaved,
        newSavedCents: updated,
        targetCents: jar.targetCents,
        highestAlreadyCelebrated: jar.highestMilestoneCelebrated,
      );
      final nextHighest = newlyCelebrated != null &&
              newlyCelebrated > jar.highestMilestoneCelebrated
          ? newlyCelebrated
          : jar.highestMilestoneCelebrated;

      await (update(keepJars)..where((j) => j.id.equals(jarId))).write(
        KeepJarsCompanion(
          savedCents: Value(updated),
          highestMilestoneCelebrated: Value(nextHighest),
        ),
      );
      await into(jarEntries).insert(
        JarEntriesCompanion.insert(
          jarId: jarId,
          deltaCents: actualDelta,
          reason: Value(reason.trim()),
        ),
      );

      final updatedJar = await (select(keepJars)
            ..where((j) => j.id.equals(jarId)))
          .getSingle();

      return JarDepositResult(
        jar: updatedJar,
        oldSavedCents: oldSaved,
        newSavedCents: updated,
        actualDeltaCents: actualDelta,
        newlyCelebratedMilestone: newlyCelebrated,
      );
    });
  }

  Future<void> updateJar({
    required int id,
    required String name,
    required int targetCents,
    required int savedCents,
    required String iconKey,
    required String colorKey,
    String? photoPath,
    bool updatePhotoPath = false,
    required DateTime? targetDate,
  }) async {
    final safeTarget = targetCents < 0 ? 0 : targetCents;
    final safeSaved = savedCents < 0 ? 0 : savedCents;
    await (update(keepJars)..where((j) => j.id.equals(id))).write(
      KeepJarsCompanion(
        name: Value(name.trim()),
        targetCents: Value(safeTarget),
        savedCents: Value(safeSaved),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        photoPath: updatePhotoPath ? Value(photoPath) : const Value.absent(),
        targetDate: Value(targetDate),
      ),
    );
  }

  Future<void> updateJarBudget({
    required int jarId,
    required int budgetLimitCents,
    required BudgetCycle budgetCycle,
  }) async {
    await (update(keepJars)..where((j) => j.id.equals(jarId))).write(
      KeepJarsCompanion(
        budgetLimitCents: Value(budgetLimitCents < 0 ? 0 : budgetLimitCents),
        budgetCycle: Value(budgetCycle.storageKey),
      ),
    );
  }

  Future<void> deleteJar(int id) async {
    await (delete(keepJars)..where((j) => j.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Offline JSON Backup & Local Reset
  // ---------------------------------------------------------------------------

  Future<String> exportBackupJson() async {
    final profile = await getProfile();
    final cats = await select(categories).get();
    final txs = await select(transactions).get();
    final jars = await select(keepJars).get();

    final payload = <String, dynamic>{
      'appVersion': AppVersion.fullVersion,
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile == null
          ? null
          : {
              'name': profile.name,
              'currencyCode': profile.currencyCode,
              'defaultCycle': profile.defaultCycle,
              'cycleBudgetCents': profile.cycleBudgetCents,
              'weekStartDay': profile.weekStartDay,
              'paydayDayOfMonth': profile.paydayDayOfMonth,
              'incomeScheduleType': profile.incomeScheduleType,
              'incomeScheduleDays': profile.incomeScheduleDays,
              'hideBalances': profile.hideBalances,
              'onboardingCompleted': profile.onboardingCompleted,
              'themeColorValue': profile.themeColorValue,
              'themeModeName': profile.themeModeName,
            },
      'categories': cats
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'iconKey': c.iconKey,
              'colorKey': c.colorKey,
              'colorHex': c.colorHex,
              'budgetLimitCents': c.budgetLimitCents,
              'budgetCycle': c.budgetCycle,
              'isRecurring': c.isRecurring,
              'dueDayOfMonth': c.dueDayOfMonth,
              'startDate': c.startDate?.toIso8601String(),
              'nextDueDate': c.nextDueDate?.toIso8601String(),
              'oneTimeDueDate': c.oneTimeDueDate?.toIso8601String(),
              'isWatchlisted': c.isWatchlisted,
              'rolloverEnabled': c.rolloverEnabled,
              'isArchived': c.isArchived,
              'sortOrder': c.sortOrder,
            },
          )
          .toList(),
      'recurringPlans': (await select(recurringPlans).get())
          .map(
            (p) => {
              'id': p.id,
              'planKind': p.planKind,
              'categoryId': p.categoryId,
              'amountCents': p.amountCents,
              'totalAmountCents': p.totalAmountCents,
              'cadence': p.cadence,
              'totalInstallments': p.totalInstallments,
              'anchorDay': p.anchorDay,
              'note': p.note,
              'startDate': p.startDate.toIso8601String(),
              'nextDueDate': p.nextDueDate?.toIso8601String(),
              'lastGeneratedAt': p.lastGeneratedAt?.toIso8601String(),
              'isActive': p.isActive,
            },
          )
          .toList(),
      'transactions': txs
          .map(
            (t) => {
              'categoryId': t.categoryId,
              'amountCents': t.amountCents,
              'entryType': t.entryType,
              'recurrenceKind': t.recurrenceKind,
              'planId': t.planId,
              'installmentIndex': t.installmentIndex,
              'installmentTotal': t.installmentTotal,
              'note': t.note,
              'occurredAt': t.occurredAt.toIso8601String(),
            },
          )
          .toList(),
      'jars': jars
          .map(
            (j) => {
              'id': j.id,
              'name': j.name,
              'iconKey': j.iconKey,
              'colorKey': j.colorKey,
              'photoPath': j.photoPath,
              'targetCents': j.targetCents,
              'savedCents': j.savedCents,
              'highestMilestoneCelebrated': j.highestMilestoneCelebrated,
              'budgetLimitCents': j.budgetLimitCents,
              'budgetCycle': j.budgetCycle,
              'targetDate': j.targetDate?.toIso8601String(),
            },
          )
          .toList(),
      'jarEntries': (await select(jarEntries).get())
          .map(
            (e) => {
              'jarId': e.jarId,
              'deltaCents': e.deltaCents,
              'reason': e.reason,
              'occurredAt': e.occurredAt.toIso8601String(),
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must be a JSON object.');
    }

    await transaction(() async {
      await delete(transactions).go();
      await delete(recurringPlans).go();
      await delete(jarEntries).go();
      await delete(keepJars).go();
      await delete(categories).go();
      await delete(userProfiles).go();

      final profileMap = decoded['profile'];
      if (profileMap is Map<String, dynamic>) {
        await into(userProfiles).insert(
          UserProfilesCompanion.insert(
            id: const Value(1),
            name: Value((profileMap['name'] as String?) ?? ''),
            currencyCode: Value(
              (profileMap['currencyCode'] as String?) ?? 'PHP',
            ),
            defaultCycle: Value(
              (profileMap['defaultCycle'] as String?) ?? 'monthly',
            ),
            cycleBudgetCents: Value(
              (profileMap['cycleBudgetCents'] as int?) ?? 0,
            ),
            weekStartDay: Value((profileMap['weekStartDay'] as int?) ?? 1),
            paydayDayOfMonth: Value(
              (profileMap['paydayDayOfMonth'] as int?) ?? 1,
            ),
            incomeScheduleType: Value(
              (profileMap['incomeScheduleType'] as String?) ?? 'monthly',
            ),
            incomeScheduleDays: Value(
              (profileMap['incomeScheduleDays'] as String?) ?? '1',
            ),
            hideBalances: Value(
              (profileMap['hideBalances'] as bool?) ?? false,
            ),
            onboardingCompleted: Value(
              (profileMap['onboardingCompleted'] as bool?) ?? true,
            ),
            themeColorValue: Value(
              (profileMap['themeColorValue'] as int?) ?? 0xFF2D6A4F,
            ),
            themeModeName: Value(
              (profileMap['themeModeName'] as String?) ?? 'system',
            ),
          ),
        );
      }

      final idMap = <int, int>{};
      final rawCats = decoded['categories'];
      if (rawCats is List) {
        for (final item in rawCats) {
          if (item is! Map<String, dynamic>) continue;
          final oneTimeStr = item['oneTimeDueDate'];
          final startStr = item['startDate'];
          final nextDueStr = item['nextDueDate'];
          final rawHex = item['colorHex'];
          final sanitizedHex = rawHex is String &&
                  RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(rawHex.trim())
              ? rawHex.trim().toUpperCase()
              : null;
          final newId = await into(categories).insert(
            CategoriesCompanion.insert(
              name: (item['name'] as String?) ?? 'Category',
              iconKey: Value((item['iconKey'] as String?) ?? 'category'),
              colorKey: Value((item['colorKey'] as String?) ?? 'sage'),
              colorHex: Value(sanitizedHex),
              budgetLimitCents: Value((item['budgetLimitCents'] as int?) ?? 0),
              budgetCycle: Value(
                (item['budgetCycle'] as String?) ?? 'monthly',
              ),
              isRecurring: Value((item['isRecurring'] as bool?) ?? false),
              dueDayOfMonth: Value(item['dueDayOfMonth'] as int?),
              startDate: Value(
                startStr is String ? DateTime.tryParse(startStr) : null,
              ),
              nextDueDate: Value(
                nextDueStr is String ? DateTime.tryParse(nextDueStr) : null,
              ),
              oneTimeDueDate: Value(
                oneTimeStr is String ? DateTime.tryParse(oneTimeStr) : null,
              ),
              isWatchlisted: Value((item['isWatchlisted'] as bool?) ?? false),
              rolloverEnabled: Value(
                (item['rolloverEnabled'] as bool?) ?? false,
              ),
              isArchived: Value((item['isArchived'] as bool?) ?? false),
              sortOrder: Value((item['sortOrder'] as int?) ?? 0),
            ),
          );
          final oldId = item['id'];
          if (oldId is int) {
            idMap[oldId] = newId;
          }
        }
      }

      if (idMap.isEmpty) {
        await seedDefaultCategoriesIfEmpty();
      }

      final planIdMap = <int, int>{};
      final rawPlans = decoded['recurringPlans'];
      if (rawPlans is List) {
        for (final item in rawPlans) {
          if (item is! Map<String, dynamic>) continue;
          final mappedCatId = idMap[item['categoryId']];
          final amount = item['amountCents'];
          final startStr = item['startDate'];
          if (mappedCatId == null || amount is! int || amount <= 0) continue;
          final start = startStr is String
              ? DateTime.tryParse(startStr) ?? DateTime.now()
              : DateTime.now();
          final lastGenStr = item['lastGeneratedAt'];
          final nextDueStr = item['nextDueDate'];
          final newPlanId = await into(recurringPlans).insert(
            RecurringPlansCompanion.insert(
              planKind: (item['planKind'] as String?) ?? 'subscription',
              categoryId: mappedCatId,
              amountCents: amount,
              totalAmountCents: Value((item['totalAmountCents'] as int?) ?? 0),
              cadence: Value((item['cadence'] as String?) ?? 'monthly'),
              totalInstallments: Value(item['totalInstallments'] as int?),
              anchorDay: Value(((item['anchorDay'] as int?) ?? start.day).clamp(1, 31)),
              note: Value((item['note'] as String?) ?? ''),
              startDate: start,
              nextDueDate: Value(
                nextDueStr is String ? DateTime.tryParse(nextDueStr) : null,
              ),
              lastGeneratedAt: Value(
                lastGenStr is String ? DateTime.tryParse(lastGenStr) : null,
              ),
              isActive: Value((item['isActive'] as bool?) ?? true),
            ),
          );
          final oldPlanId = item['id'];
          if (oldPlanId is int) {
            planIdMap[oldPlanId] = newPlanId;
          }
        }
      }

      final rawTxs = decoded['transactions'];
      if (rawTxs is List) {
        for (final item in rawTxs) {
          if (item is! Map<String, dynamic>) continue;
          final mappedCatId = idMap[item['categoryId']];
          final amount = item['amountCents'];
          final occurredStr = item['occurredAt'];
          if (mappedCatId == null || amount is! int || amount <= 0) continue;
          final occurred = occurredStr is String
              ? DateTime.tryParse(occurredStr) ?? DateTime.now()
              : DateTime.now();
          final rawPlanId = item['planId'];
          final mappedPlanId = rawPlanId is int ? planIdMap[rawPlanId] : null;
          await into(transactions).insert(
            TransactionsCompanion.insert(
              categoryId: mappedCatId,
              amountCents: amount,
              entryType: Value((item['entryType'] as String?) ?? 'expense'),
              recurrenceKind: Value(
                (item['recurrenceKind'] as String?) ?? 'once',
              ),
              planId: Value(mappedPlanId),
              installmentIndex: Value(item['installmentIndex'] as int?),
              installmentTotal: Value(item['installmentTotal'] as int?),
              note: Value((item['note'] as String?) ?? ''),
              occurredAt: occurred,
            ),
          );
        }
      }

      final jarIdMap = <int, int>{};
      final rawJars = decoded['jars'];
      if (rawJars is List) {
        for (final item in rawJars) {
          if (item is! Map<String, dynamic>) continue;
          final target = (item['targetCents'] as int?) ?? 0;
          if (target < 0) continue;
          final saved = (item['savedCents'] as int?) ?? 0;
          final targetDateStr = item['targetDate'];
          final highestCelebrated =
              (item['highestMilestoneCelebrated'] as int?) ??
              JarMilestoneDetector.highestReached(
                savedCents: saved,
                targetCents: target,
              );
          final newJarId = await into(keepJars).insert(
            KeepJarsCompanion.insert(
              name: (item['name'] as String?) ?? 'Keep Jar',
              iconKey: Value((item['iconKey'] as String?) ?? 'savings'),
              colorKey: Value((item['colorKey'] as String?) ?? 'sage'),
              photoPath: Value(item['photoPath'] as String?),
              targetCents: Value(target),
              savedCents: Value(saved),
              highestMilestoneCelebrated: Value(highestCelebrated),
              budgetLimitCents: Value((item['budgetLimitCents'] as int?) ?? 0),
              budgetCycle: Value(
                (item['budgetCycle'] as String?) ?? 'monthly',
              ),
              targetDate: Value(
                targetDateStr is String
                    ? DateTime.tryParse(targetDateStr)
                    : null,
              ),
            ),
          );
          final oldJarId = item['id'];
          if (oldJarId is int) {
            jarIdMap[oldJarId] = newJarId;
          }
        }
      }

      final rawJarEntries = decoded['jarEntries'];
      if (rawJarEntries is List) {
        for (final item in rawJarEntries) {
          if (item is! Map<String, dynamic>) continue;
          final mappedJarId = jarIdMap[item['jarId']];
          final delta = item['deltaCents'];
          if (mappedJarId == null || delta is! int || delta == 0) continue;
          final occurredStr = item['occurredAt'];
          await into(jarEntries).insert(
            JarEntriesCompanion.insert(
              jarId: mappedJarId,
              deltaCents: delta,
              reason: Value((item['reason'] as String?) ?? ''),
              occurredAt: Value(
                occurredStr is String
                    ? DateTime.tryParse(occurredStr) ?? DateTime.now()
                    : DateTime.now(),
              ),
            ),
          );
        }
      }
    });
  }

  Future<void> resetAllLocalData() async {
    await transaction(() async {
      await delete(transactions).go();
      await delete(recurringPlans).go();
      await delete(jarEntries).go();
      await delete(keepJars).go();
      await delete(categories).go();
      await delete(userProfiles).go();
      await seedDefaultCategoriesIfEmpty();
    });
  }
}

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/budget_cycle.dart';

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

  /// Budget limit in integer minor units (0 = no explicit limit).
  IntColumn get budgetLimitCents => integer().withDefault(const Constant(0))();
  TextColumn get budgetCycle => text().withDefault(const Constant('monthly'))();

  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  IntColumn get dueDayOfMonth => integer().nullable()();

  /// Specific due date when a bill's frequency is 'once'.
  DateTimeColumn get oneTimeDueDate => dateTime().nullable()();

  BoolColumn get isWatchlisted =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get rolloverEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Local spending transactions stored strictly in integer minor units.
@TableIndex(name: 'idx_transactions_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'idx_transactions_category_id', columns: {#categoryId})
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Always positive integer minor units (never floating-point double).
  IntColumn get amountCents => integer()();

  /// 'expense' or 'income'.
  TextColumn get entryType =>
      text().withDefault(const Constant('expense'))();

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

  /// Optional goal target in integer minor units (0 = open-ended jar).
  IntColumn get targetCents => integer().withDefault(const Constant(0))();
  IntColumn get savedCents => integer().withDefault(const Constant(0))();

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

/// Offline smart-recall suggestion derived from SQLite transaction history.
class NoteRecallSuggestion {
  const NoteRecallSuggestion({
    required this.note,
    required this.categoryId,
  });

  final String note;
  final int categoryId;
}

@DriftDatabase(
  tables: [UserProfiles, Categories, Transactions, KeepJars, JarEntries],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'keepr_local_db',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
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
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
  }) async {
    await seedDefaultCategoriesIfEmpty();
    final now = DateTime.now();
    await into(userProfiles).insertOnConflictUpdate(
      UserProfilesCompanion(
        id: const Value(1),
        name: Value(name.trim()),
        currencyCode: Value(currencyCode),
        defaultCycle: Value(defaultCycle.storageKey),
        cycleBudgetCents: Value(cycleBudgetCents < 0 ? 0 : cycleBudgetCents),
        onboardingCompleted: const Value(true),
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
    int budgetLimitCents = 0,
    BudgetCycle budgetCycle = BudgetCycle.monthly,
    bool isRecurring = false,
    int? dueDayOfMonth,
    DateTime? oneTimeDueDate,
    bool isWatchlisted = false,
    bool rolloverEnabled = false,
  }) async {
    final countRow = await select(categories).get();
    final isOnceBill = isRecurring && budgetCycle == BudgetCycle.once;
    return into(categories).insert(
      CategoriesCompanion.insert(
        name: name.trim(),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        budgetLimitCents: Value(budgetLimitCents < 0 ? 0 : budgetLimitCents),
        budgetCycle: Value(budgetCycle.storageKey),
        isRecurring: Value(isRecurring),
        dueDayOfMonth: Value(
          isRecurring && !isOnceBill ? (dueDayOfMonth ?? 1).clamp(1, 31) : null,
        ),
        oneTimeDueDate: Value(isOnceBill ? (oneTimeDueDate ?? DateTime.now()) : null),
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
    required int budgetLimitCents,
    required BudgetCycle budgetCycle,
    required bool isRecurring,
    required int? dueDayOfMonth,
    DateTime? oneTimeDueDate,
    required bool isWatchlisted,
    required bool rolloverEnabled,
  }) async {
    final isOnceBill = isRecurring && budgetCycle == BudgetCycle.once;
    await (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        budgetLimitCents: Value(budgetLimitCents < 0 ? 0 : budgetLimitCents),
        budgetCycle: Value(budgetCycle.storageKey),
        isRecurring: Value(isRecurring),
        dueDayOfMonth: Value(
          isRecurring && !isOnceBill ? (dueDayOfMonth ?? 1).clamp(1, 31) : null,
        ),
        oneTimeDueDate: Value(isOnceBill ? (oneTimeDueDate ?? DateTime.now()) : null),
        isWatchlisted: Value(isWatchlisted),
        rolloverEnabled: Value(rolloverEnabled),
      ),
    );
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
    DateTime? targetDate,
  }) {
    final safeTarget = targetCents < 0 ? 0 : targetCents;
    final safeSaved = savedCents < 0 ? 0 : savedCents;
    return transaction(() async {
      final jarId = await into(keepJars).insert(
        KeepJarsCompanion.insert(
          name: name.trim(),
          targetCents: Value(safeTarget),
          savedCents: Value(safeSaved),
          iconKey: Value(iconKey),
          colorKey: Value(colorKey),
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

  Future<void> addToJar({
    required int jarId,
    required int deltaCents,
    String reason = '',
  }) async {
    if (deltaCents == 0) return;
    await transaction(() async {
      final jar = await (select(keepJars)..where((j) => j.id.equals(jarId)))
          .getSingleOrNull();
      if (jar == null) return;
      final updated = (jar.savedCents + deltaCents).clamp(0, 999999999999);
      final actualDelta = updated - jar.savedCents;
      if (actualDelta == 0) return;
      await (update(keepJars)..where((j) => j.id.equals(jarId))).write(
        KeepJarsCompanion(savedCents: Value(updated)),
      );
      await into(jarEntries).insert(
        JarEntriesCompanion.insert(
          jarId: jarId,
          deltaCents: actualDelta,
          reason: Value(reason.trim()),
        ),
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
    required DateTime? targetDate,
  }) async {
    await (update(keepJars)..where((j) => j.id.equals(id))).write(
      KeepJarsCompanion(
        name: Value(name.trim()),
        targetCents: Value(targetCents),
        savedCents: Value(savedCents < 0 ? 0 : savedCents),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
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
              'budgetLimitCents': c.budgetLimitCents,
              'budgetCycle': c.budgetCycle,
              'isRecurring': c.isRecurring,
              'dueDayOfMonth': c.dueDayOfMonth,
              'oneTimeDueDate': c.oneTimeDueDate?.toIso8601String(),
              'isWatchlisted': c.isWatchlisted,
              'rolloverEnabled': c.rolloverEnabled,
              'isArchived': c.isArchived,
              'sortOrder': c.sortOrder,
            },
          )
          .toList(),
      'transactions': txs
          .map(
            (t) => {
              'categoryId': t.categoryId,
              'amountCents': t.amountCents,
              'entryType': t.entryType,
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
              'targetCents': j.targetCents,
              'savedCents': j.savedCents,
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
          final newId = await into(categories).insert(
            CategoriesCompanion.insert(
              name: (item['name'] as String?) ?? 'Category',
              iconKey: Value((item['iconKey'] as String?) ?? 'category'),
              colorKey: Value((item['colorKey'] as String?) ?? 'sage'),
              budgetLimitCents: Value((item['budgetLimitCents'] as int?) ?? 0),
              budgetCycle: Value(
                (item['budgetCycle'] as String?) ?? 'monthly',
              ),
              isRecurring: Value((item['isRecurring'] as bool?) ?? false),
              dueDayOfMonth: Value(item['dueDayOfMonth'] as int?),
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
          await into(transactions).insert(
            TransactionsCompanion.insert(
              categoryId: mappedCatId,
              amountCents: amount,
              entryType: Value((item['entryType'] as String?) ?? 'expense'),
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
          final targetDateStr = item['targetDate'];
          final newJarId = await into(keepJars).insert(
            KeepJarsCompanion.insert(
              name: (item['name'] as String?) ?? 'Keep Jar',
              iconKey: Value((item['iconKey'] as String?) ?? 'savings'),
              colorKey: Value((item['colorKey'] as String?) ?? 'sage'),
              targetCents: Value(target),
              savedCents: Value((item['savedCents'] as int?) ?? 0),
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
      await delete(jarEntries).go();
      await delete(keepJars).go();
      await delete(categories).go();
      await delete(userProfiles).go();
      await seedDefaultCategoriesIfEmpty();
    });
  }
}

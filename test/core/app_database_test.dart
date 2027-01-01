import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/utils/installment_calculator.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default offline categories and completes onboarding', () async {
    await db.completeOnboarding(
      name: 'Sam',
      currencyCode: 'PHP',
      defaultCycle: BudgetCycle.weekly,
      cycleBudgetCents: 350000,
    );

    final profile = await db.getProfile();
    expect(profile, isNotNull);
    expect(profile!.name, 'Sam');
    expect(profile.onboardingCompleted, isTrue);
    expect(profile.cycleBudgetCents, 350000);

    final cats = await db.watchActiveCategories().first;
    expect(cats.length, greaterThanOrEqualTo(6));
  });

  test('offline smart note recall selects previous category', () async {
    await db.seedDefaultCategoriesIfEmpty();
    final cats = await db.watchActiveCategories().first;
    final coffeeCat = cats.firstWhere((c) => c.name.contains('Coffee'));

    await db.addTransaction(
      categoryId: coffeeCat.id,
      amountCents: 16500,
      occurredAt: DateTime(2026, 12, 28, 9, 30),
      note: '7-Eleven Iced Coffee',
    );

    final recalled = await db.recallCategoryForNote('7-eleven');
    expect(recalled, coffeeCat.id);
  });

  test('archiving category preserves historical transactions', () async {
    await db.seedDefaultCategoriesIfEmpty();
    final cats = await db.watchActiveCategories().first;
    final targetCat = cats.first;

    await db.addTransaction(
      categoryId: targetCat.id,
      amountCents: 5000,
      occurredAt: DateTime(2026, 12, 28),
      note: 'Lunch',
    );

    await db.archiveCategory(targetCat.id);

    final activeAfter = await db.watchActiveCategories().first;
    expect(activeAfter.any((c) => c.id == targetCat.id), isFalse);

    final recentTxs = await db.watchRecentTransactions().first;
    expect(recentTxs.length, 1);
    expect(recentTxs.first.transaction.amountCents, 5000);
    expect(recentTxs.first.category.id, targetCat.id);
  });

  test('calm rebalance transfers integer-cent limit atomically', () async {
    final fromId = await db.createCategory(
      name: 'Dining',
      iconKey: 'restaurant',
      colorKey: 'sage',
      budgetLimitCents: 50000,
    );
    final toId = await db.createCategory(
      name: 'Coffee',
      iconKey: 'coffee',
      colorKey: 'terracotta',
      budgetLimitCents: 10000,
    );

    final ok = await db.rebalanceCategoryBudget(
      fromCategoryId: fromId,
      toCategoryId: toId,
      amountCents: 15000,
    );
    expect(ok, isTrue);

    final cats = await db.watchActiveCategories().first;
    final fromCat = cats.firstWhere((c) => c.id == fromId);
    final toCat = cats.firstWhere((c) => c.id == toId);
    expect(fromCat.budgetLimitCents, 35000);
    expect(toCat.budgetLimitCents, 25000);
  });

  test('offline JSON export and import roundtrip preserves data', () async {
    await db.completeOnboarding(
      name: 'Alex',
      currencyCode: 'USD',
      defaultCycle: BudgetCycle.monthly,
      cycleBudgetCents: 150000,
    );
    final cats = await db.watchActiveCategories().first;
    await db.addTransaction(
      categoryId: cats.first.id,
      amountCents: 1250,
      occurredAt: DateTime(2026, 12, 28),
      note: 'Sandwich',
    );
    await db.createJar(
      name: 'Emergency',
      targetCents: 500000,
      savedCents: 125000,
    );

    final backupJson = await db.exportBackupJson();
    await db.resetAllLocalData();

    expect(await db.getProfile(), isNull);

    await db.importBackupJson(backupJson);

    final restoredProfile = await db.getProfile();
    expect(restoredProfile?.name, 'Alex');
    expect(restoredProfile?.currencyCode, 'USD');

    final restoredTxs = await db.watchRecentTransactions().first;
    expect(restoredTxs.length, 1);
    expect(restoredTxs.first.transaction.amountCents, 1250);

    final restoredJars = await db.watchJars().first;
    expect(restoredJars.length, 1);
    expect(restoredJars.first.savedCents, 125000);
  });

  test('upgrades schema v1 SQLite database to v2 without losing jars', () async {
    final migratedDb = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE user_profiles (
              id INTEGER NOT NULL DEFAULT 1 PRIMARY KEY,
              name TEXT NOT NULL DEFAULT '',
              currency_code TEXT NOT NULL DEFAULT 'PHP',
              default_cycle TEXT NOT NULL DEFAULT 'monthly',
              cycle_budget_cents INTEGER NOT NULL DEFAULT 0,
              week_start_day INTEGER NOT NULL DEFAULT 1,
              payday_day_of_month INTEGER NOT NULL DEFAULT 1,
              hide_balances INTEGER NOT NULL DEFAULT 0 CHECK (hide_balances IN (0, 1)),
              onboarding_completed INTEGER NOT NULL DEFAULT 0 CHECK (onboarding_completed IN (0, 1)),
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
              updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE categories (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL DEFAULT 'category',
              color_key TEXT NOT NULL DEFAULT 'sage',
              budget_limit_cents INTEGER NOT NULL DEFAULT 0,
              budget_cycle TEXT NOT NULL DEFAULT 'monthly',
              is_recurring INTEGER NOT NULL DEFAULT 0 CHECK (is_recurring IN (0, 1)),
              due_day_of_month INTEGER NULL,
              is_watchlisted INTEGER NOT NULL DEFAULT 0 CHECK (is_watchlisted IN (0, 1)),
              rollover_enabled INTEGER NOT NULL DEFAULT 0 CHECK (rollover_enabled IN (0, 1)),
              is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
              sort_order INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE transactions (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              category_id INTEGER NOT NULL REFERENCES categories (id),
              amount_cents INTEGER NOT NULL,
              note TEXT NOT NULL DEFAULT '',
              occurred_at INTEGER NOT NULL,
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE keep_jars (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL DEFAULT 'savings',
              color_key TEXT NOT NULL DEFAULT 'sage',
              target_cents INTEGER NOT NULL,
              saved_cents INTEGER NOT NULL DEFAULT 0,
              target_date INTEGER NULL,
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            INSERT INTO user_profiles (id, name, onboarding_completed) VALUES (1, 'Warren', 1);
            INSERT INTO keep_jars (name, target_cents, saved_cents) VALUES ('For London', 200000, 50000);
            PRAGMA user_version = 1;
          ''');
        },
      ),
    );
    try {
      final profile = await migratedDb.getProfile();
      expect(profile?.name, 'Warren');
      expect(profile?.onboardingCompleted, isTrue);
      expect(profile?.themeColorValue, 0xFF2D6A4F);
      expect(profile?.themeModeName, 'system');

      final jars = await migratedDb.watchJars().first;
      expect(jars.length, 1);
      expect(jars.first.name, 'For London');
      expect(jars.first.savedCents, 50000);
      expect(jars.first.budgetLimitCents, 0);
      expect(jars.first.budgetCycle, 'monthly');
      // v5 migration backfills highestMilestoneCelebrated (50k / 200k = 25%).
      expect(jars.first.highestMilestoneCelebrated, 25);

      await migratedDb.updateJarBudget(
        jarId: jars.first.id,
        budgetLimitCents: 30000,
        budgetCycle: BudgetCycle.monthly,
      );
      final updated = await migratedDb.watchJars().first;
      expect(updated.first.budgetLimitCents, 30000);

      // Verify v4 jar history table works after upgrading from v1.
      await migratedDb.addToJar(
        jarId: jars.first.id,
        deltaCents: -10000,
        reason: 'Emergency',
      );
      final entries = await migratedDb.watchJarEntries(jars.first.id).first;
      expect(entries.length, 1);
      expect(entries.first.deltaCents, -10000);
      expect(entries.first.reason, 'Emergency');
    } finally {
      await migratedDb.close();
    }
  });

  test('supports open-ended jar (no target/date) and logs add/reduce history', () async {
    final jarId = await db.createJar(name: 'Rainy Day');
    await db.addToJar(jarId: jarId, deltaCents: 50000, reason: 'Payday');
    await db.addToJar(jarId: jarId, deltaCents: -15000, reason: 'Emergency');

    final jars = await db.watchJars().first;
    expect(jars.first.targetCents, 0);
    expect(jars.first.targetDate, isNull);
    expect(jars.first.savedCents, 35000);

    final history = await db.watchJarEntries(jarId).first;
    expect(history.length, 2);
    expect(history.first.deltaCents, -15000);
    expect(history.first.reason, 'Emergency');
    expect(history.last.deltaCents, 50000);
  });

  test('persists category colorHex and allows updating or clearing it', () async {
    final catId = await db.createCategory(
      name: 'Books',
      iconKey: 'education',
      colorKey: 'indigo',
      colorHex: '#4F46E5',
    );
    var cats = await db.watchActiveCategories().first;
    expect(cats.singleWhere((c) => c.id == catId).colorHex, '#4F46E5');

    await db.updateCategory(
      id: catId,
      name: 'Books',
      iconKey: 'education',
      colorKey: 'rose',
      colorHex: '#BE4B6A',
      budgetLimitCents: 0,
      budgetCycle: BudgetCycle.monthly,
      isRecurring: false,
      dueDayOfMonth: null,
      isWatchlisted: false,
      rolloverEnabled: false,
    );
    cats = await db.watchActiveCategories().first;
    expect(cats.singleWhere((c) => c.id == catId).colorHex, '#BE4B6A');
  });

  test('creates subscription plans and materializes due occurrences idempotently', () async {
    await db.seedDefaultCategoriesIfEmpty();
    final cats = await db.watchActiveCategories().first;

    final planId = await db.addSubscriptionExpense(
      categoryId: cats.first.id,
      amountCents: 49900,
      startDate: DateTime(2026, 1, 15),
      cadence: SubscriptionCadence.monthly,
      note: 'Music Streaming',
    );

    final createdCount = await db.materializeDueSubscriptions(
      DateTime(2026, 3, 20),
    );
    expect(createdCount, 2); // Feb 15 + Mar 15

    // Running again on the same day must be idempotent (0 duplicates).
    final duplicateCount = await db.materializeDueSubscriptions(
      DateTime(2026, 3, 20),
    );
    expect(duplicateCount, 0);

    final txs = await db.watchRecentTransactions(limit: 20).first;
    expect(txs.length, 3);
    expect(txs.every((t) => t.transaction.planId == planId), isTrue);
    expect(txs.every((t) => t.transaction.recurrenceKind == 'subscription'), isTrue);
  });

  test('creates exact integer-cent installment schedule atomically', () async {
    await db.seedDefaultCategoriesIfEmpty();
    final cats = await db.watchActiveCategories().first;

    final planId = await db.addInstallmentExpense(
      categoryId: cats.first.id,
      totalAmountCents: 100000,
      months: 3,
      startDate: DateTime(2026, 1, 31),
      note: 'Headphones',
    );

    final txs = await db.watchRecentTransactions(limit: 20).first;
    expect(txs.length, 3);
    final sum = txs.fold<int>(0, (acc, t) => acc + t.transaction.amountCents);
    expect(sum, 100000);
    expect(txs.every((t) => t.transaction.planId == planId), isTrue);
    expect(txs.map((t) => t.transaction.installmentIndex).toSet(), {1, 2, 3});
  });

  test('tracks jar milestone celebrations once and never re-fires after reduce', () async {
    final jarId = await db.createJar(
      name: 'Trip',
      targetCents: 100000,
      savedCents: 0,
      photoPath: 'jar_photos/trip.jpg',
    );

    final firstDeposit = await db.addToJar(jarId: jarId, deltaCents: 55000);
    expect(firstDeposit?.newlyCelebratedMilestone, 50);

    // Reduce below 50%, then cross 50% again -> must NOT re-celebrate 50%.
    await db.addToJar(jarId: jarId, deltaCents: -20000, reason: 'Emergency');
    final reAdd = await db.addToJar(jarId: jarId, deltaCents: 20000);
    expect(reAdd?.newlyCelebratedMilestone, isNull);

    // Crossing 75% fires 75.
    final nextTier = await db.addToJar(jarId: jarId, deltaCents: 25000);
    expect(nextTier?.newlyCelebratedMilestone, 75);

    // Backup roundtrip preserves v5 fields.
    final json = await db.exportBackupJson();
    await db.resetAllLocalData();
    await db.importBackupJson(json);

    final restoredJars = await db.watchJars().first;
    expect(restoredJars.single.photoPath, 'jar_photos/trip.jpg');
    expect(restoredJars.single.highestMilestoneCelebrated, 75);
  });

  test('future-dated bill (Jan 5 on Dec 30) stays Upcoming until Mark as Paid', () async {
    final billId = await db.createCategory(
      name: 'January Rent',
      iconKey: 'receipt',
      colorKey: 'amber',
      budgetLimitCents: 800000,
      budgetCycle: BudgetCycle.monthly,
      isRecurring: true,
      startDate: DateTime(2027, 1, 5),
      nextDueDate: DateTime(2027, 1, 5),
    );

    // Zero transactions exist before user taps Mark as Paid.
    final txsBefore = await db.watchRecentTransactions(limit: 20).first;
    expect(txsBefore, isEmpty);

    final catsBefore = await db.watchActiveCategories().first;
    final billBefore = catsBefore.singleWhere((c) => c.id == billId);
    expect(billBefore.startDate, DateTime(2027, 1, 5));
    expect(billBefore.nextDueDate, DateTime(2027, 1, 5));

    // Marking as paid logs the real expense AND advances nextDueDate to Feb 5, 2027.
    final ok = await db.markBillAsPaid(
      categoryId: billId,
      paidAt: DateTime(2027, 1, 5, 10, 0),
    );
    expect(ok, isTrue);

    final txsAfter = await db.watchRecentTransactions(limit: 20).first;
    expect(txsAfter.length, 1);
    expect(txsAfter.first.transaction.amountCents, 800000);
    expect(txsAfter.first.transaction.categoryId, billId);

    final catsAfter = await db.watchActiveCategories().first;
    final billAfter = catsAfter.singleWhere((c) => c.id == billId);
    expect(billAfter.nextDueDate, DateTime(2027, 2, 5));

    // Backup roundtrip preserves v6 startDate & nextDueDate.
    final json = await db.exportBackupJson();
    await db.resetAllLocalData();
    await db.importBackupJson(json);
    final restoredBill = (await db.watchActiveCategories().first)
        .singleWhere((c) => c.name == 'January Rent');
    expect(restoredBill.startDate, DateTime(2027, 1, 5));
    expect(restoredBill.nextDueDate, DateTime(2027, 2, 5));
  });

  test('future-dated subscription stays in Upcoming with zero premature transactions', () async {
    await db.seedDefaultCategoriesIfEmpty();
    final cats = await db.watchActiveCategories().first;

    final planId = await db.addSubscriptionExpense(
      categoryId: cats.first.id,
      amountCents: 39900,
      startDate: DateTime(2027, 1, 5),
      cadence: SubscriptionCadence.monthly,
      note: 'Cloud Storage',
      now: DateTime(2026, 12, 30),
    );

    // Must NOT insert a December transaction!
    expect(await db.watchRecentTransactions(limit: 20).first, isEmpty);

    final plans = await db.watchActivePlansWithCategory().first;
    expect(plans.length, 1);
    expect(plans.single.plan.id, planId);
    expect(plans.single.plan.nextDueDate, DateTime(2027, 1, 5));

    // Mark subscription paid -> logs 1 expense and advances nextDueDate to Feb 5, 2027.
    final paid = await db.markSubscriptionPlanPaid(
      planId: planId,
      paidAt: DateTime(2027, 1, 5),
    );
    expect(paid, isTrue);
    expect((await db.watchRecentTransactions(limit: 20).first).length, 1);

    final updatedPlans = await db.watchActivePlansWithCategory().first;
    expect(updatedPlans.single.plan.nextDueDate, DateTime(2027, 2, 5));
  });

  test('upgrades schema v5 SQLite database to v6 cleanly', () async {
    final v5Db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE user_profiles (
              id INTEGER NOT NULL DEFAULT 1 PRIMARY KEY,
              name TEXT NOT NULL DEFAULT '',
              currency_code TEXT NOT NULL DEFAULT 'PHP',
              default_cycle TEXT NOT NULL DEFAULT 'monthly',
              cycle_budget_cents INTEGER NOT NULL DEFAULT 0,
              week_start_day INTEGER NOT NULL DEFAULT 1,
              payday_day_of_month INTEGER NOT NULL DEFAULT 1,
              income_schedule_type TEXT NOT NULL DEFAULT 'monthly',
              income_schedule_days TEXT NOT NULL DEFAULT '1',
              hide_balances INTEGER NOT NULL DEFAULT 0 CHECK (hide_balances IN (0, 1)),
              onboarding_completed INTEGER NOT NULL DEFAULT 1 CHECK (onboarding_completed IN (0, 1)),
              theme_color_value INTEGER NOT NULL DEFAULT 4281166415,
              theme_mode_name TEXT NOT NULL DEFAULT 'system',
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
              updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE categories (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL DEFAULT 'category',
              color_key TEXT NOT NULL DEFAULT 'sage',
              color_hex TEXT NULL,
              budget_limit_cents INTEGER NOT NULL DEFAULT 0,
              budget_cycle TEXT NOT NULL DEFAULT 'monthly',
              is_recurring INTEGER NOT NULL DEFAULT 0 CHECK (is_recurring IN (0, 1)),
              due_day_of_month INTEGER NULL,
              one_time_due_date INTEGER NULL,
              is_watchlisted INTEGER NOT NULL DEFAULT 0 CHECK (is_watchlisted IN (0, 1)),
              rollover_enabled INTEGER NOT NULL DEFAULT 0 CHECK (rollover_enabled IN (0, 1)),
              is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
              sort_order INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE recurring_plans (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              plan_kind TEXT NOT NULL,
              category_id INTEGER NOT NULL REFERENCES categories (id),
              amount_cents INTEGER NOT NULL,
              total_amount_cents INTEGER NOT NULL DEFAULT 0,
              cadence TEXT NOT NULL DEFAULT 'monthly',
              total_installments INTEGER NULL,
              anchor_day INTEGER NOT NULL DEFAULT 1,
              note TEXT NOT NULL DEFAULT '',
              start_date INTEGER NOT NULL,
              last_generated_at INTEGER NULL,
              is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE transactions (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              category_id INTEGER NOT NULL REFERENCES categories (id),
              amount_cents INTEGER NOT NULL,
              entry_type TEXT NOT NULL DEFAULT 'expense',
              recurrence_kind TEXT NOT NULL DEFAULT 'once',
              plan_id INTEGER NULL REFERENCES recurring_plans (id) ON DELETE SET NULL,
              installment_index INTEGER NULL,
              installment_total INTEGER NULL,
              note TEXT NOT NULL DEFAULT '',
              occurred_at INTEGER NOT NULL,
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE keep_jars (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL DEFAULT 'savings',
              color_key TEXT NOT NULL DEFAULT 'sage',
              photo_path TEXT NULL,
              target_cents INTEGER NOT NULL DEFAULT 0,
              saved_cents INTEGER NOT NULL DEFAULT 0,
              highest_milestone_celebrated INTEGER NOT NULL DEFAULT 0,
              budget_limit_cents INTEGER NOT NULL DEFAULT 0,
              budget_cycle TEXT NOT NULL DEFAULT 'monthly',
              target_date INTEGER NULL,
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE TABLE jar_entries (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              jar_id INTEGER NOT NULL REFERENCES keep_jars (id) ON DELETE CASCADE,
              delta_cents INTEGER NOT NULL,
              reason TEXT NOT NULL DEFAULT '',
              occurred_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            INSERT INTO categories (name, is_recurring, due_day_of_month, budget_limit_cents)
            VALUES ('Rent', 1, 5, 500000);
            INSERT INTO recurring_plans (plan_kind, category_id, amount_cents, cadence, anchor_day, note, start_date)
            VALUES ('subscription', 1, 29900, 'monthly', 5, 'Music', 1767571200);
            PRAGMA user_version = 5;
          ''');
        },
      ),
    );
    try {
      final cats = await v5Db.watchActiveCategories().first;
      expect(cats.single.name, 'Rent');
      expect(cats.single.nextDueDate, isNotNull);

      final plans = await v5Db.watchActivePlansWithCategory().first;
      expect(plans.single.plan.note, 'Music');
      expect(plans.single.plan.nextDueDate, isNotNull);
    } finally {
      await v5Db.close();
    }
  });

  test('recovers cleanly if onCreate re-runs when indexes already exist', () async {
    final interruptedDb = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // Simulate an interrupted first launch where tables & indexes were
          // written before PRAGMA user_version was committed (user_version=0).
          raw.execute('''
            CREATE TABLE transactions (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              category_id INTEGER NOT NULL,
              amount_cents INTEGER NOT NULL,
              entry_type TEXT NOT NULL DEFAULT 'expense',
              note TEXT NOT NULL DEFAULT '',
              occurred_at INTEGER NOT NULL,
              recurrence_kind TEXT NOT NULL DEFAULT 'none',
              plan_id INTEGER NULL,
              installment_index INTEGER NULL,
              installment_total INTEGER NULL,
              created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
            );
            CREATE INDEX idx_transactions_occurred_at ON transactions (occurred_at);
            PRAGMA user_version = 0;
          ''');
        },
      ),
    );
    try {
      final cats = await interruptedDb.watchActiveCategories().first;
      expect(cats.length, greaterThanOrEqualTo(8));
    } finally {
      await interruptedDb.close();
    }
  });
}

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/budget_cycle.dart';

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
}

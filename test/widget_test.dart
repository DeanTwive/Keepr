import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/app.dart';
import 'package:keepr/core/config/app_version.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/providers/app_providers.dart';

void main() {
  testWidgets('offline onboarding -> Home Keep Room -> Quick Add flow', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
    });

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const KeeprApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Starts on Stage 1 (4-slide carousel) -> Stage 2 (Spotlight Tour) ->
      //    Stage 3 (Name + Budget prompt) -> Stage 4 (Live-preview First Budget).
      expect(find.text('Know your real daily safe-to-spend.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_carousel_skip')));
      await tester.pumpAndSettle();

      // Stage 2: Live spotlight tour overlaid on real Home screen.
      expect(find.byKey(const Key('spotlight_tooltip_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('spotlight_skip_button')));
      await tester.pumpAndSettle();

      // Stage 3a: "What should we call you?"
      expect(find.text('What should we call you?'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('onboarding_name_input')),
        'Maya',
      );
      await tester.tap(find.byKey(const Key('onboarding_save_name_button')));
      await tester.pumpAndSettle();

      // Stage 3b: "Set your first budget" -> "Set my budget"
      expect(find.text('Set your first budget'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_set_budget_cta')));
      await tester.pumpAndSettle();

      // Stage 4: Live-preview first budget setup -> enter 10,000 -> Save
      await tester.enterText(
        find.byKey(const Key('onboarding_budget_amount_input')),
        '10000',
      );
      await tester.pump();
      expect(
        find.byKey(const Key('onboarding_budget_live_preview')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('onboarding_save_budget_button')));
      await tester.pumpAndSettle();

      // 2. Arrives on Home Dashboard with crystal-clear remaining budget & Spending Calendar.
      expect(find.text('Hi, Maya'), findsOneWidget);
      expect(find.text('Left to spend this month'), findsOneWidget);
      expect(find.text('₱10,000'), findsWidgets);
      expect(find.text('Add a spend'), findsOneWidget);
      expect(find.text('SPENDING CALENDAR'), findsOneWidget);

      // 3. Opens Quick Add (+), verifies Expense | Income | Save toggle,
      //    types 1500 via native keyboard -> auto-formats to 1,500, and saves.
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();

      expect(find.text('Expense'), findsWidgets);
      expect(find.text('Income'), findsWidgets);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Enter an amount above'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '1500');
      await tester.pump();
      expect(find.text('1,500'), findsOneWidget);

      final saveFinder = find.text('Save ₱1,500 • Food & Dining');
      expect(saveFinder, findsOneWidget);

      // Verify Save button sits completely above the 48px Android system nav bar.
      final saveRect = tester.getRect(saveFinder);
      expect(saveRect.bottom, lessThanOrEqualTo(915 - 48));

      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      // 4. Remaining budget updates reactively to ₱8,500 and shows activity.
      expect(find.text('₱8,500'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('−₱1,500'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('−₱1,500'), findsOneWidget);

      // 5. Segmented cycle toggle switches smoothly to Daily (₱1,500 exceeds ~₱323 daily budget).
      await tester.scrollUntilVisible(
        find.text('Daily'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      expect(find.text('Over budget • Easy to adjust'), findsOneWidget);

      // 6. Switch back to Monthly and use "Check a buy" to test affordability.
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check a buy'));
      await tester.pumpAndSettle();

      // Comfortable buy: ₱500 out of ₱8,500 left
      await tester.enterText(find.byType(TextField).first, '500');
      await tester.pump();
      expect(find.text('Yes — fits your budget'), findsOneWidget);

      // Over-budget buy: ₱15,000 out of ₱8,500 left -> auto-formats to 15,000
      await tester.enterText(find.byType(TextField).first, '15000');
      await tester.pump();
      expect(find.text('15,000'), findsOneWidget);
      expect(find.text('Over budget by ₱6,500'), findsOneWidget);
      expect(find.text('Save for it in a Keep Jar'), findsOneWidget);

      // 7. Save for it in a Keep Jar, then verify Budgets shows Payday schedule & cycle toggle.
      await tester.tap(find.text('Save for it in a Keep Jar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Budgets'));
      await tester.pumpAndSettle();
      expect(find.text('Payday: Every 1st'), findsOneWidget);

      // 8. Re-open Quick Add (+), switch to Save mode, and save ₱1,000 to Planned buy.
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, '1000');
      await tester.pump();
      expect(find.text('Save ₱1,000 to Planned buy'), findsOneWidget);
      await tester.tap(find.text('Save ₱1,000 to Planned buy'));
      await tester.pumpAndSettle();

      // 9. Switch to Jars tab, tap the jar to see history, and reduce ₱200 with reason "Emergency".
      await tester.tap(find.text('Jars'));
      await tester.pumpAndSettle();
      expect(find.text('₱1,000 saved of ₱15,000'), findsOneWidget);

      await tester.tap(find.text('Planned buy'));
      await tester.pumpAndSettle();
      expect(find.text('History'), findsOneWidget);
      expect(find.text('+₱1,000'), findsOneWidget);

      await tester.tap(find.text('Reduce').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '200');
      await tester.pump();
      // Requires a reason before reducing
      expect(find.text('Add a short reason to reduce'), findsOneWidget);

      await tester.tap(find.text('Emergency'));
      await tester.pump();
      await tester.ensureVisible(find.text('Reduce ₱200 from Planned buy'));
      await tester.tap(find.text('Reduce ₱200 from Planned buy'));
      await tester.pumpAndSettle();

      // History sheet updates immediately with the Emergency reduction.
      expect(find.text('Emergency'), findsOneWidget);
      expect(find.text('−₱200'), findsOneWidget);

      // Dismiss history sheet and verify Settings calm storage message & theme color.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Private & saved on your device'), findsOneWidget);
      expect(find.textContaining('SQLite'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Theme color'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Keepr Green (Default)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('${AppVersion.appName} ${AppVersion.displayLabel}'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.text('${AppVersion.appName} ${AppVersion.displayLabel}'),
        findsOneWidget,
      );
    } finally {
      // Unmount widget tree and flush Drift's zero-duration stream cleanup timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    }
  });

  testWidgets('Home Budget button, signed calendar on 360px, installment split, and milestone dialog', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    // Narrow 360px phone with 1.5x accessibility text scale.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    try {
      await tester.runAsync(() async {
        await db.completeOnboarding(
          name: 'Warren',
          currencyCode: 'PHP',
          defaultCycle: BudgetCycle.monthly,
          cycleBudgetCents: 2000000,
        );
        final cats = await db.watchActiveCategories().first;
        await db.addTransaction(
          categoryId: cats.first.id,
          amountCents: 150000, // ₱1,500 -> should appear as -1.5k on calendar
          occurredAt: DateTime.now(),
          note: 'Groceries',
        );
        await db.createJar(
          name: 'London',
          targetCents: 100000,
          savedCents: 0,
          photoPath: 'jar_photos/missing_on_disk.jpg',
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const KeeprApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Home "Set budget" AppBar button opens Set overall budget dialog directly.
      expect(find.text('Set budget'), findsOneWidget);
      await tester.tap(find.text('Set budget'));
      await tester.pumpAndSettle();
      expect(find.text('Set overall budget'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // 2. Calendar displays signed negative expense amount (-1.5k) with zero overflow.
      await tester.scrollUntilVisible(
        find.text('-1.5k'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('-1.5k'), findsOneWidget);

      // 3. Quick Add Installment mode splits ₱6,000 across 3 months.
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '6000');
      await tester.pump();
      await tester.ensureVisible(find.text('Repeat or split payment'));
      await tester.tap(find.text('Repeat or split payment'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Installment'));
      await tester.tap(find.text('Installment'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('3 mo'));
      await tester.tap(find.text('3 mo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('₱2,000 / month × 3 months'), findsOneWidget);
      await tester.ensureVisible(find.text('Split ₱6,000 ÷ 3 mo'));
      await tester.tap(find.text('Split ₱6,000 ÷ 3 mo'));
      await tester.pumpAndSettle();

      final installmentCount = await tester.runAsync(() async {
        final txs = await db.watchRecentTransactions(limit: 20).first;
        return txs
            .where((t) => t.transaction.recurrenceKind == 'installment')
            .length;
      });
      expect(installmentCount, 3);

      // 4. Jars tab handles missing photo file gracefully and triggers 25% milestone celebration.
      await tester.tap(find.text('Jars'));
      await tester.pumpAndSettle();
      expect(find.text('London'), findsOneWidget);

      await tester.tap(find.text('Add money'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '300');
      await tester.pump();
      await tester.ensureVisible(find.text('Add ₱300 to London'));
      await tester.tap(find.text('Add ₱300 to London'));
      await tester.pumpAndSettle();

      expect(find.text('25% milestone'), findsOneWidget);
      expect(find.text('Quarter of the way!'), findsOneWidget);
      await tester.ensureVisible(find.text('Keep going'));
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await tester.runAsync(() => db.close());
    }
  });
}

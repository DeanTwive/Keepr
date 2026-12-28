import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/app.dart';
import 'package:keepr/core/database/app_database.dart';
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

      // 1. Starts on offline onboarding with zero sign-in walls.
      expect(find.text('100% On-Device'), findsOneWidget);
      expect(find.text('Start keeping'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).first,
        'Maya',
      );
      await tester.enterText(
        find.byType(TextField).last,
        '10000',
      );
      await tester.ensureVisible(find.text('Start keeping'));
      await tester.tap(find.text('Start keeping'));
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
        -200,
        scrollable: find.byType(Scrollable).first,
      );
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

      // 7. Save for it in a Keep Jar, then verify Budgets no longer shows Jar row & shows Payday schedule.
      await tester.tap(find.text('Save for it in a Keep Jar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Budgets'));
      await tester.pumpAndSettle();
      expect(find.text('Payday: Every 1st'), findsOneWidget);
      expect(find.text('Set budget'), findsNothing);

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

      // Dismiss history sheet and verify Settings theme color defaults to Keepr Green.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Theme color'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Keepr Green (Default)'), findsOneWidget);
    } finally {
      // Unmount widget tree and flush Drift's zero-duration stream cleanup timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    }
  });
}

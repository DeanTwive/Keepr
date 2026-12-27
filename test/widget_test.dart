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

      // 2. Arrives on Home Dashboard with crystal-clear remaining budget.
      expect(find.text('Hi, Maya'), findsOneWidget);
      expect(find.text('Left to spend this month'), findsOneWidget);
      expect(find.text('₱10,000'), findsWidgets);
      expect(find.text('Add a spend'), findsOneWidget);

      // 3. Opens Quick Add (+), verifies "Save to Jar" is first in category picker,
      //    types 1500 via native keyboard -> auto-formats to 1,500, and saves.
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();

      expect(find.text('Save to Jar'), findsOneWidget);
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

      // 7. Save for it in a Keep Jar, then set a monthly budget for that jar in Budgets & bills.
      await tester.tap(find.text('Save for it in a Keep Jar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Budgets'));
      await tester.pumpAndSettle();

      // Verify Overall monthly budget sits above the Jar budgets row.
      final walletRect = tester.getRect(find.text('Overall monthly budget'));
      final jarRowRect = tester.getRect(find.text('Planned buy'));
      expect(walletRect.top, lessThan(jarRowRect.top));

      await tester.tap(find.text('Set budget'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '2000');
      await tester.pump();
      expect(find.text('2,000'), findsOneWidget);
      await tester.tap(find.text('Save budget for Planned buy'));
      await tester.pumpAndSettle();

      // Remaining budget drops from ₱8,500 to ₱6,500 with ₱2,000 set aside for the jar.
      expect(find.text('₱2,000 / monthly • Set aside'), findsOneWidget);
      expect(find.text('₱6,500'), findsOneWidget);

      // 8. Re-open Quick Add (+) and verify "Planned buy" jar appears first and saves to jar.
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();
      expect(find.text('Planned buy'), findsWidgets);
      await tester.tap(find.text('Planned buy').last);
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, '1000');
      await tester.pump();
      expect(find.text('Save ₱1,000 to Planned buy'), findsOneWidget);
      await tester.tap(find.text('Save ₱1,000 to Planned buy'));
      await tester.pumpAndSettle();

      // Switch to Jars tab and verify ₱1,000 saved in Planned buy.
      await tester.tap(find.text('Jars'));
      await tester.pumpAndSettle();
      expect(find.text('₱1,000 saved of ₱15,000'), findsOneWidget);
    } finally {
      // Unmount widget tree and flush Drift's zero-duration stream cleanup timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    }
  });
}

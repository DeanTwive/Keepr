import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/utils/bill_date_logic.dart';
import 'package:keepr/core/utils/cycle_calculator.dart';
import 'package:keepr/features/budgets/presentation/budgets_screen.dart';
import 'package:keepr/features/dashboard/presentation/home_dashboard_screen.dart';

import 'test_helpers.dart';

/// Shared human-like E2E test suite executed both on real Android devices /
/// emulators via `integration_test/app_e2e_test.dart` and headlessly in CI via
/// `test/e2e_flows_test.dart`.
void registerKeeprE2eFlows() {
  group('keepr — Human-like Offline E2E Flows', () {
    testWidgets(
      'Guest onboarding, Set budget routing, Quick Add cancel/reopen, cycles, calendar -, recurring bill future date, archive & theme',
      (tester) async {
        final harness = KeeprE2eHarness();
        try {
          await harness.pumpApp(tester);

          // -----------------------------------------------------------------
          // 1. Offline 4-Stage Progressive Onboarding (Skippable Guest Path)
          // -----------------------------------------------------------------
          expect(
            find.text('Know your real daily safe-to-spend.'),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('onboarding_carousel_skip')));
          await tester.pumpAndSettle();

          // Skip Spotlight Tour -> Skip Name -> Maybe later on First Budget.
          await tester.tap(find.byKey(const Key('spotlight_skip_button')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('onboarding_skip_name_button')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('onboarding_maybe_later_cta')));
          await tester.pumpAndSettle();

          final homeScrollable = find
              .descendant(
                of: find.byType(HomeDashboardScreen),
                matching: find.byType(Scrollable),
              )
              .first;

          // Home shows clean unset-budget state & empty activity state.
          expect(find.text('No budget limit set'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.textContaining('Nothing logged'),
            240,
            scrollable: homeScrollable,
          );
          expect(find.textContaining('Nothing logged'), findsOneWidget);
          await scrollToTop(tester, homeScrollable);

          // Empty state on Keep Jars tab.
          await tester.tap(find.text('Jars'));
          await tester.pumpAndSettle();
          expect(find.text('Give your savings a name'), findsOneWidget);

          // Return to Home.
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();

          // -----------------------------------------------------------------
          // 2. Direct Home "Set budget" button -> Set Overall Budget dialog
          // -----------------------------------------------------------------
          await tester.tap(find.text('Set budget').first);
          await tester.pumpAndSettle();
          expect(find.text('Set overall budget'), findsOneWidget);

          await tester.enterText(find.byType(TextField).first, '10000');
          await tester.pump();
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(find.text('Left to spend this month'), findsOneWidget);
          expect(find.text('₱10,000'), findsWidgets);

          // -----------------------------------------------------------------
          // 3. Impatient Quick Add: open -> type -> cancel halfway -> reopen -> save
          // -----------------------------------------------------------------
          await tester.tap(find.byTooltip('Quick add expense'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, '150');
          await tester.pump();

          // Dismiss sheet halfway without saving (tap scrim at top-left).
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          // Balance must still be untouched at ₱10,000!
          expect(find.text('₱10,000'), findsWidgets);

          // Reopen Quick Add, type ₱150 + note "Lunch", tap sticky Save.
          await tester.tap(find.byTooltip('Quick add expense'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, '150');
          await tester.pump();
          await tester.enterText(find.byType(TextField).at(1), 'Lunch');
          await tester.pump();
          await tester.tap(find.text('Save ₱150 • Food & Dining'));
          await tester.pumpAndSettle();

          // Balance updates reactively to ₱9,850.
          expect(find.text('₱9,850'), findsOneWidget);

          // -----------------------------------------------------------------
          // 4. Toggle Daily | Weekly | Monthly & verify live math updates
          // -----------------------------------------------------------------
          await tester.tap(find.text('Daily'));
          await tester.pumpAndSettle();
          expect(find.text('Left to spend today'), findsOneWidget);

          await tester.tap(find.text('Weekly'));
          await tester.pumpAndSettle();
          expect(find.text('Left to spend this week'), findsOneWidget);

          await tester.tap(find.text('Monthly'));
          await tester.pumpAndSettle();
          expect(find.text('₱9,850'), findsOneWidget);

          // -----------------------------------------------------------------
          // 5. Calendar View: assert expense renders with leading '-' sign
          // -----------------------------------------------------------------
          await tester.scrollUntilVisible(
            find.text('-150'),
            200,
            scrollable: homeScrollable,
          );
          expect(find.text('-150'), findsOneWidget);

          // Tap the day cell -> day activity drawer shows Lunch with minus amount.
          await tester.ensureVisible(find.text('-150'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('-150'));
          await tester.pumpAndSettle();
          expect(find.text('Lunch'), findsWidgets);
          expect(find.text('−₱150'), findsWidgets);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          // -----------------------------------------------------------------
          // 6. Recurring Bill Future-Date Regression (next month does NOT
          //    deduct from current month's spent or Safe-to-Spend!)
          // -----------------------------------------------------------------
          final now = DateTime.now();
          final nextMonthYear = now.month == 12 ? now.year + 1 : now.year;
          final nextMonth = now.month == 12 ? 1 : now.month + 1;
          final futureBillDate = DateTime(nextMonthYear, nextMonth, 5);

          await tester.runAsync(() async {
            await harness.db.createCategory(
              name: 'Next Month Rent',
              iconKey: 'receipt',
              colorKey: 'amber',
              budgetLimitCents: 400000, // ₱4,000
              budgetCycle: BudgetCycle.monthly,
              isRecurring: true,
              startDate: futureBillDate,
              nextDueDate: futureBillDate,
            );
          });
          await tester.pumpAndSettle();

          // Verify Home balance is STILL ₱9,850 (NOT deducted by ₱4,000!).
          await scrollToTop(tester, homeScrollable);
          expect(find.text('₱9,850'), findsOneWidget);

          // Open Budgets -> verify Upcoming section lists Next Month Rent with
          // "Next cycle" and 1-tap "Mark as Paid".
          await tester.tap(find.text('Budgets'));
          await tester.pumpAndSettle();
          final budgetsScrollable = find
              .descendant(
                of: find.byType(BudgetsScreen),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.text('Upcoming & scheduled bills'),
            200,
            scrollable: budgetsScrollable,
          );
          expect(find.text('Upcoming & scheduled bills'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Next Month Rent'),
            200,
            scrollable: budgetsScrollable,
          );
          expect(find.text('Next Month Rent'), findsOneWidget);
          expect(find.textContaining('Next cycle'), findsWidgets);

          // Tap "Mark as Paid" -> logs real ₱4,000 expense & advances nextDueDate.
          final markPaidBtn = find.text('Mark as Paid').first;
          await tester.ensureVisible(markPaidBtn);
          await tester.tap(markPaidBtn);
          await tester.pumpAndSettle();

          // Switch back to Home -> balance now reflects the paid ₱4,000 bill (₱5,850).
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.text('₱5,850'), findsOneWidget);

          // -----------------------------------------------------------------
          // 7. Category Color Edit (direct from Home!) + Non-destructive Archive
          // -----------------------------------------------------------------
          await tester.scrollUntilVisible(
            find.text('Food & Dining'),
            200,
            scrollable: homeScrollable,
          );
          await tester.tap(find.text('Food & Dining').first);
          await tester.pumpAndSettle();
          expect(find.text('Edit category'), findsOneWidget);

          // Pick Ocean color swatch & tap sticky Save changes.
          await tester.ensureVisible(find.byTooltip('Ocean'));
          await tester.tap(find.byTooltip('Ocean'));
          await tester.pump();
          await tester.tap(find.text('Save changes'));
          await tester.pumpAndSettle();

          // Reopen Food & Dining and Archive it (has existing ₱150 Lunch tx).
          await tester.tap(find.text('Food & Dining').first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Archive'));
          await tester.pumpAndSettle();

          // Verify historical "Lunch" transaction is STILL preserved on Home!
          await tester.scrollUntilVisible(
            find.text('Lunch'),
            200,
            scrollable: homeScrollable,
          );
          expect(find.text('Lunch'), findsOneWidget);

          // -----------------------------------------------------------------
          // 8. Whole-Page Theme Switch updates Scaffold background across screens
          // -----------------------------------------------------------------
          await tester.tap(find.text('Settings'));
          await tester.pumpAndSettle();
          final initialBg = currentScaffoldBg(tester);

          // Display & theme is right at the top of Settings — no deep scroll needed.
          await tester.tap(find.text('Theme color'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Ocean'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Done'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();

          final oceanSettingsBg = currentScaffoldBg(tester);
          expect(oceanSettingsBg, isNot(initialBg));

          // Verify Home scaffold also adopted the Ocean whole-page tint.
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(currentScaffoldBg(tester), oceanSettingsBg);

          // -----------------------------------------------------------------
          // 9. Offline Backup Export & Restore Integrity (Zero network)
          // -----------------------------------------------------------------
          final backupJson = await tester.runAsync(
            () => harness.db.exportBackupJson(),
          );
          expect(backupJson, isNotNull);
          expect(backupJson, contains('"Next Month Rent"'));

          // Verify BillDateLogic invariant for Dec 30 -> Jan 5 inside E2E run.
          final dec30Period = CycleCalculator.currentPeriod(
            cycle: BudgetCycle.monthly,
            now: DateTime(2026, 12, 30),
          );
          expect(
            BillDateLogic.isBillActiveInPeriod(
              startDate: DateTime(2027, 1, 5),
              nextDueDate: DateTime(2027, 1, 5),
              oneTimeDueDate: null,
              billCycle: BudgetCycle.monthly,
              period: dec30Period,
            ),
            isFalse,
          );
        } finally {
          await harness.dispose(tester);
        }
      },
    );
  });
}

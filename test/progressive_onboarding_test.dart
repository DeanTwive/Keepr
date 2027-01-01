import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/app.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/providers/app_providers.dart';

void main() {
  testWidgets(
    '4-stage progressive onboarding: splash -> 4 slides -> live spotlight tour -> name & budget sheets -> live preview -> returning bypass -> replay from Settings',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const KeeprApp(),
          ),
        );

        // Stage 1a: Minimal branded splash (`keepr.` + `by twive.`).
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('keepr.'), findsWidgets);
        expect(find.text('by twive.'), findsWidgets);

        // Transitions cleanly into Stage 1b: 4-slide PageView carousel.
        await tester.pumpAndSettle();
        expect(
          find.text('Know your real daily safe-to-spend.'),
          findsOneWidget,
        );
        expect(find.text('Skip'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_carousel_next')));
        await tester.pumpAndSettle();
        expect(find.text('Log expenses in one tap.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_carousel_next')));
        await tester.pumpAndSettle();
        expect(
          find.text('Keep recurring bills & savings jars organized.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('onboarding_carousel_next')));
        await tester.pumpAndSettle();
        expect(find.text('100% offline-first & private.'), findsOneWidget);
        expect(find.text('Get started'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_carousel_next')));
        await tester.pumpAndSettle();

        // Stage 2: Live Spotlight Tour over the real Home screen (4 steps).
        expect(find.text('Step 1 of 4'), findsOneWidget);
        expect(find.text('Your Safe-to-Spend room'), findsOneWidget);
        expect(find.text('Skip tour'), findsOneWidget);

        await tester.tap(find.byKey(const Key('spotlight_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 4'), findsOneWidget);
        expect(find.text('Log in one tap'), findsOneWidget);

        await tester.tap(find.byKey(const Key('spotlight_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Step 3 of 4'), findsOneWidget);
        expect(find.text('Budgets & upcoming bills'), findsOneWidget);

        await tester.tap(find.byKey(const Key('spotlight_next_button')));
        await tester.pumpAndSettle();
        expect(find.text('Step 4 of 4'), findsOneWidget);
        expect(find.text('Keep Jars for savings'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        await tester.tap(find.byKey(const Key('spotlight_next_button')));
        await tester.pumpAndSettle();

        // Stage 3a: "What should we call you?"
        expect(find.text('What should we call you?'), findsOneWidget);
        expect(find.text('Stored only on your device.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('onboarding_name_input')),
          'Warren',
        );
        await tester.tap(find.byKey(const Key('onboarding_save_name_button')));
        await tester.pumpAndSettle();

        // Stage 3b: "Set your first budget"
        expect(find.text('Set your first budget'), findsOneWidget);
        expect(find.text('Maybe later'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_set_budget_cta')));
        await tester.pumpAndSettle();

        // Stage 4: Live-Preview First Budget Setup.
        // Verify Custom dates (15 & 30 + adding 5 -> 5, 15 & 30) updates live.
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();
        expect(find.text('Live preview • Every 15th & 30th'), findsOneWidget);
        await tester.tap(find.byKey(const Key('schedule_month_day_5')));
        await tester.pumpAndSettle();
        expect(
          find.text('Live preview • Every 5th, 15th & 30th'),
          findsOneWidget,
        );

        // Verify multi-weekday student allowance (Mon, Tue & Fri) updates live.
        await tester.tap(find.text('Weekly').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('schedule_weekday_2'))); // Tue
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('schedule_weekday_5'))); // Fri
        await tester.pumpAndSettle();
        expect(
          find.text('Live preview • Every Mon, Tue & Fri'),
          findsOneWidget,
        );

        // Toggle Tue & Fri back off -> standard 7-day weekly preview (₱7,000 -> ₱1,000/day).
        await tester.tap(find.byKey(const Key('schedule_weekday_2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('schedule_weekday_5')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('onboarding_budget_amount_input')),
          '7000',
        );
        await tester.pump();

        expect(find.text('7 days'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_preview_date_range')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('onboarding_budget_live_preview')),
            matching: find.text('₱1,000'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('onboarding_save_budget_button')));
        await tester.pumpAndSettle();

        // Returns to populated Home screen showing name & live budget.
        expect(find.text('Hi, Warren'), findsOneWidget);
        expect(find.text('₱7,000'), findsWidgets);

        final profile = await tester.runAsync(() => db.getProfile());
        expect(profile, isNotNull);
        expect(profile!.onboardingCompleted, isTrue);
        expect(profile.name, 'Warren');
        expect(profile.cycleBudgetCents, 700000);
        expect(profile.defaultCycle, 'weekly');

        // Returning user check: fresh ProviderScope + KeeprApp skips straight to Home.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const KeeprApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hi, Warren'), findsOneWidget);
        expect(find.byKey(const Key('onboarding_carousel_skip')), findsNothing);
        expect(find.byKey(const Key('spotlight_tooltip_card')), findsNothing);

        // Replay onboarding from Settings preserves data & re-enters Stage 1.
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        final settingsScrollable = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_replay_onboarding')),
          240,
          scrollable: settingsScrollable,
        );
        await tester.ensureVisible(
          find.byKey(const Key('settings_replay_onboarding')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_replay_onboarding')));
        await tester.pumpAndSettle();

        expect(
          find.text('Know your real daily safe-to-spend.'),
          findsOneWidget,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await tester.runAsync(() => db.close());
      }
    },
  );
}

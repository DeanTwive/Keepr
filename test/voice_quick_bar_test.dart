import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/app.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/providers/app_providers.dart';
import 'package:keepr/core/services/voice_input_service.dart';

class _FakeVoiceInputService implements VoiceInputService {
  bool _listening = false;
  VoiceResultCallback? _onResult;
  VoiceStatusCallback? _onStatusChanged;
  int startCount = 0;

  @override
  bool get isListening => _listening;

  @override
  Future<bool> startListening({
    required VoiceResultCallback onResult,
    VoiceStatusCallback? onStatusChanged,
    VoiceErrorCallback? onError,
  }) async {
    startCount++;
    _listening = true;
    _onResult = onResult;
    _onStatusChanged = onStatusChanged;
    onStatusChanged?.call(true);
    return true;
  }

  void emitWords(String words, {bool isFinal = true}) {
    _onResult?.call(words, isFinal);
    if (isFinal) {
      _listening = false;
      _onStatusChanged?.call(false);
    }
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    _onStatusChanged?.call(false);
  }

  @override
  Future<void> cancel() async {
    _listening = false;
    _onStatusChanged?.call(false);
  }
}

void main() {
  testWidgets(
    'Voice quick bar transcribes speech, supports Speak again, and saves income & jar deposits',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      final fakeVoice = _FakeVoiceInputService();

      await tester.runAsync(() async {
        await db.completeOnboarding(
          name: 'Warren',
          currencyCode: 'PHP',
          defaultCycle: BudgetCycle.monthly,
          cycleBudgetCents: 2000000,
        );
        await db.createJar(
          name: 'Japan Trip',
          targetCents: 5000000,
          savedCents: 0,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            voiceInputServiceProvider.overrideWithValue(fakeVoice),
          ],
          child: const KeeprApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap mic button on Home's AI-style voice quick bar.
      final micBtn = find.byKey(const Key('voice_quick_bar_mic_button'));
      expect(micBtn, findsOneWidget);
      await tester.tap(micBtn);
      await tester.pump();
      expect(fakeVoice.startCount, 1);

      // Simulate user speaking an expense.
      fakeVoice.emitWords('Spent 150 on Jollibee lunch', isFinal: true);
      await tester.pumpAndSettle();

      expect(find.text('-₱150'), findsOneWidget);
      expect(find.text('Food & Dining'), findsWidgets);
      expect(find.byKey(const Key('voice_quick_bar_speak_again')), findsOneWidget);
      expect(find.byKey(const Key('voice_quick_bar_go_button')), findsOneWidget);

      // 2. Tap "Speak again" and say an income entry instead.
      await tester.tap(find.byKey(const Key('voice_quick_bar_speak_again')));
      await tester.pump();
      expect(fakeVoice.startCount, 2);

      fakeVoice.emitWords('Got 15k salary', isFinal: true);
      await tester.pumpAndSettle();

      expect(find.text('+₱15,000'), findsOneWidget);
      expect(find.text('Go • Income'), findsOneWidget);

      // 3. Tap "Go • Income" to save directly to SQLite.
      await tester.tap(find.byKey(const Key('voice_quick_bar_go_button')));
      await tester.pumpAndSettle();

      final savedTxs = await tester.runAsync(
        () => db.watchRecentTransactions(limit: 10).first,
      );
      expect(savedTxs, isNotNull);
      expect(savedTxs!.length, 1);
      expect(savedTxs.first.transaction.amountCents, 1500000);
      expect(savedTxs.first.transaction.entryType, 'income');
      expect(savedTxs.first.transaction.note, 'Salary');

      // 4. Tap the bar to type a Keep Jar save naturally and tap Go.
      await tester.tap(find.byKey(const Key('voice_quick_bar_trigger')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('voice_quick_bar_input')),
        'Save 500 to Japan Trip',
      );
      await tester.pumpAndSettle();

      expect(find.text('Go • Save'), findsOneWidget);
      await tester.tap(find.byKey(const Key('voice_quick_bar_go_button')));
      await tester.pumpAndSettle();

      final jars = await tester.runAsync(() => db.watchJars().first);
      expect(jars!.first.savedCents, 50000);

      // 5. Open Quick Add (+): unified single form (NO duplicate Go button),
      //    manually picked category ("Coffee & Treats") stays selected when
      //    speaking an uncategorized phrase like "spend $5,000".
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Coffee & Treats').last);
      await tester.pumpAndSettle();

      // Tap the embedded voice mic inside Quick Add.
      await tester.tap(find.byKey(const Key('voice_quick_bar_mic_button')).last);
      await tester.pump();

      // Misheard speech with no number ("income by Bandit") shows automatic error
      // and does not corrupt the form below.
      fakeVoice.emitWords('income by Bandit', isFinal: true);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('voice_quick_bar_no_number_error')),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);

      // Tap "Try again" and speak an actual amount.
      await tester.tap(find.text('Try again'));
      await tester.pump();
      fakeVoice.emitWords('spend \$5,000', isFinal: true);
      await tester.pumpAndSettle();

      // No duplicate "Go • Add" CTA inside Quick Add; single bottom Save keeps Coffee & Treats.
      expect(find.byKey(const Key('voice_quick_bar_go_button')), findsNothing);
      expect(find.text('Save ₱5,000 • Coffee & Treats'), findsOneWidget);

      await tester.tap(find.text('Save ₱5,000 • Coffee & Treats'));
      await tester.pumpAndSettle();

      final txsAfterQuickAdd = await tester.runAsync(
        () => db.watchRecentTransactions(limit: 10).first,
      );
      expect(txsAfterQuickAdd!.first.category.name, 'Coffee & Treats');
      expect(txsAfterQuickAdd.first.transaction.amountCents, 500000);

      // Clean up.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    },
  );
}

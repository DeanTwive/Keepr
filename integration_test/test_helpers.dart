import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/app.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/providers/app_providers.dart';

/// Offline-first test harness that boots [KeeprApp] against a clean in-memory
/// Drift SQLite database (zero Firebase or network calls).
class KeeprE2eHarness {
  KeeprE2eHarness() : db = AppDatabase(NativeDatabase.memory());

  final AppDatabase db;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KeeprApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Cleanly unmounts the widget tree and flushes Drift stream cleanup timers.
  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await tester.runAsync(() => db.close());
  }
}

/// Scrolls the first visible scrollable until [finder] is visible, then taps it.
Future<void> scrollAndTap(
  WidgetTester tester,
  Finder finder, {
  double delta = 220,
  Finder? scrollable,
}) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: scrollable ?? find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// Jumps a [Scrollable] cleanly back to scroll offset 0 across any screen height.
Future<void> scrollToTop(WidgetTester tester, Finder scrollable) async {
  final state = tester.state<ScrollableState>(scrollable.first);
  state.position.jumpTo(0);
  await tester.pumpAndSettle();
}

/// Reads the currently rendered Scaffold background color on screen.
Color currentScaffoldBg(WidgetTester tester) {
  final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold)).toList();
  // Prefer the innermost active tab Scaffold.
  final target = scaffolds.last;
  final element = tester.element(find.byWidget(target));
  return target.backgroundColor ?? Theme.of(element).scaffoldBackgroundColor;
}

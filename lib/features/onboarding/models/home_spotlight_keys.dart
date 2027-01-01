import 'package:flutter/widgets.dart';

/// Holds the [GlobalKey]s attached to real Home screen and AppShell widgets
/// highlighted during Stage 2 (Live Spotlight Tour).
class HomeSpotlightKeys {
  HomeSpotlightKeys();

  /// Step 1: Safe-to-Spend / main balance hero card on [HomeDashboardScreen].
  final GlobalKey safeToSpendCardKey = GlobalKey(
    debugLabel: 'spotlight_safe_to_spend_card',
  );

  /// Step 2: Quick-add (+) center button in [AppShell].
  final GlobalKey quickAddFabKey = GlobalKey(
    debugLabel: 'spotlight_quick_add_fab',
  );

  /// Step 3: Budgets & recurring bills tab in [AppShell].
  final GlobalKey budgetsNavKey = GlobalKey(
    debugLabel: 'spotlight_budgets_nav',
  );

  /// Step 4: Keep Jars savings goals tab in [AppShell].
  final GlobalKey jarsNavKey = GlobalKey(
    debugLabel: 'spotlight_jars_nav',
  );
}

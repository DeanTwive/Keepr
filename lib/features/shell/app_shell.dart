import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/budget_cycle.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/keepr_theme.dart';
import '../budgets/presentation/budgets_screen.dart';
import '../dashboard/presentation/home_dashboard_screen.dart';
import '../jars/presentation/jars_screen.dart';
import '../onboarding/models/home_spotlight_keys.dart';
import '../onboarding/presentation/onboarding_sheets.dart';
import '../onboarding/presentation/spotlight_tour_overlay.dart';
import '../onboarding/providers/onboarding_flow_provider.dart';
import '../settings/presentation/settings_screen.dart';
import '../transactions/presentation/quick_add_sheet.dart';

/// Main bottom-navigation shell with centered Quick Add (+) button.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _currentIndex = 0;
  final HomeSpotlightKeys _spotlightKeys = HomeSpotlightKeys();
  SpotlightTourController? _tourController;
  bool _isRunningOnboardingSheets = false;

  @override
  void initState() {
    super.initState();
    // Idempotently materialize any due offline subscription occurrences on startup.
    Future.microtask(() {
      if (!mounted) return;
      ref.read(databaseProvider).materializeDueSubscriptions(DateTime.now());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleOnboardingStage(ref.read(onboardingStageProvider));
    });
  }

  @override
  void dispose() {
    _tourController?.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  void _handleOnboardingStage(OnboardingStage stage) {
    if (!mounted) return;
    if (stage == OnboardingStage.spotlightTour) {
      if (_currentIndex != 0) {
        setState(() => _currentIndex = 0);
      }
      _startSpotlightTourWhenReady();
    } else if (stage == OnboardingStage.nameSheet) {
      _runSequentialOnboardingSheets();
    } else if (stage == OnboardingStage.idle) {
      _tourController?.dismiss();
    }
  }

  void _startSpotlightTourWhenReady({int attempt = 0}) {
    if (!mounted) return;
    if (ref.read(onboardingStageProvider) != OnboardingStage.spotlightTour) {
      return;
    }
    if (_tourController?.isShowing ?? false) return;

    // Wait briefly for the live Home hero card to mount after snapshot loads
    // (capped at 12 frames so the tour always starts even on empty/slow frames).
    if (_spotlightKeys.safeToSpendCardKey.currentContext == null &&
        attempt < 12) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startSpotlightTourWhenReady(attempt: attempt + 1);
      });
      return;
    }

    _tourController ??= SpotlightTourController(
      keys: _spotlightKeys,
      onFinish: () {
        if (!mounted) return;
        ref.read(onboardingStageProvider.notifier).openNameSheet();
      },
    );
    _tourController!.show(context);
  }

  Future<void> _runSequentialOnboardingSheets() async {
    if (_isRunningOnboardingSheets || !mounted) return;
    _isRunningOnboardingSheets = true;
    try {
      // Stage 3a: "What should we call you?"
      await showOnboardingNameSheet(context);
      if (!mounted) return;

      // Stage 3b: "Set your first budget"
      ref.read(onboardingStageProvider.notifier).openBudgetPrompt();
      final wantsBudget = await showOnboardingBudgetPromptSheet(context);
      if (!mounted) return;

      if (wantsBudget) {
        // Stage 4: Live-Preview First Budget Setup (marks onboarding complete on save)
        ref.read(onboardingStageProvider.notifier).openBudgetSetup();
        await showOnboardingFirstBudgetSheet(context);
      } else {
        // User tapped "Maybe later" — mark onboarding complete while preserving
        // any nickname saved in Stage 3a and existing profile settings.
        final profile = ref.read(profileStreamProvider).value;
        await ref.read(databaseProvider).completeOnboarding(
              name: profile?.name ?? '',
              currencyCode: profile?.currencyCode ?? 'PHP',
              defaultCycle: BudgetCycle.fromStorageKey(profile?.defaultCycle),
              cycleBudgetCents: profile?.cycleBudgetCents ?? 0,
            );
      }
      if (!mounted) return;
      ref.read(onboardingStageProvider.notifier).complete();
    } finally {
      _isRunningOnboardingSheets = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    ref.listen<OnboardingStage>(onboardingStageProvider, (previous, next) {
      if (previous == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleOnboardingStage(next);
      });
    });

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeDashboardScreen(
            onOpenBudgetsTab: () => _selectTab(1),
            safeToSpendCardKey: _spotlightKeys.safeToSpendCardKey,
          ),
          const BudgetsScreen(),
          const KeepJarsScreen(),
          const SettingsScreen(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        key: _spotlightKeys.quickAddFabKey,
        tooltip: 'Quick add expense',
        onPressed: () => showQuickAddSheet(context),
        elevation: 2,
        shape: const CircleBorder(),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.borderSubtle, width: 1)),
        ),
        child: BottomAppBar(
          color: colors.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          notchMargin: 8,
          shape: const CircularNotchedRectangle(),
          padding: const EdgeInsets.symmetric(horizontal: KeeprSpacing.xs),
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: _currentIndex == 0,
                  onTap: () => _selectTab(0),
                ),
                _NavItem(
                  key: _spotlightKeys.budgetsNavKey,
                  icon: Icons.tune_outlined,
                  activeIcon: Icons.tune_rounded,
                  label: 'Budgets',
                  selected: _currentIndex == 1,
                  onTap: () => _selectTab(1),
                ),
                const SizedBox(width: 56),
                _NavItem(
                  key: _spotlightKeys.jarsNavKey,
                  icon: Icons.savings_outlined,
                  activeIcon: Icons.savings_rounded,
                  label: 'Jars',
                  selected: _currentIndex == 2,
                  onTap: () => _selectTab(2),
                ),
                _NavItem(
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                  label: 'Settings',
                  selected: _currentIndex == 3,
                  onTap: () => _selectTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : context.keeprColors.textMuted;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(
                  selected ? activeIcon : icon,
                  color: selected
                      ? theme.colorScheme.onPrimaryContainer
                      : color,
                  size: 22,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

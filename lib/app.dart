import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/theme/keepr_theme.dart';
import 'core/widgets/keepr_splash_screen.dart';
import 'core/widgets/keepr_widgets.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/onboarding/providers/onboarding_flow_provider.dart';
import 'features/shell/app_shell.dart';

/// Root keepr MaterialApp wired to local SQLite profile state.
class KeeprApp extends ConsumerWidget {
  const KeeprApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final seedColor = ref.watch(themeSeedColorProvider);

    return MaterialApp(
      title: 'keepr',
      debugShowCheckedModeBanner: false,
      theme: KeeprTheme.light(seedColor: seedColor),
      darkTheme: KeeprTheme.dark(seedColor: seedColor),
      themeMode: themeMode,
      home: const _RootGate(),
    );
  }
}

class _RootGate extends ConsumerWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileStreamProvider);
    final onboardingStage = ref.watch(onboardingStageProvider);

    final Widget child = profileAsync.when(
      loading: () => const KeeprSplashScreen(key: ValueKey('splash')),
      error: (err, _) => Scaffold(
        key: const ValueKey('storage_error'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(KeeprSpacing.xl),
            child: KeeprEmptyState(
              icon: Icons.storage_rounded,
              title: 'Could not open local storage',
              message: '$err',
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(profileStreamProvider),
            ),
          ),
        ),
      ),
      data: (profile) {
        final hasCompleted = profile != null && profile.onboardingCompleted;
        if (!hasCompleted &&
            (onboardingStage == OnboardingStage.idle ||
                onboardingStage == OnboardingStage.carousel)) {
          return const OnboardingScreen(key: ValueKey('onboarding'));
        }
        return const AppShell(key: ValueKey('app_shell'));
      },
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: child,
    );
  }
}

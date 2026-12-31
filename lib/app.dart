import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/theme/keepr_theme.dart';
import 'core/widgets/keepr_widgets.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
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

    return profileAsync.when(
      loading: () => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KeeprLogo(size: 64),
              SizedBox(height: KeeprSpacing.md),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      ),
      error: (err, _) => Scaffold(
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
        if (profile == null || !profile.onboardingCompleted) {
          return const OnboardingScreen();
        }
        return const AppShell();
      },
    );
  }
}

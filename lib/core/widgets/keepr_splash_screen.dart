import 'package:flutter/material.dart';

import '../theme/keepr_theme.dart';
import 'keepr_widgets.dart';

/// Ultra-lightweight, zero-jank minimalist splash screen (`keepr.` / `by twive.`).
///
/// Avoids expensive first-frame blur shadows and scale transitions so cold start
/// stays locked at 60/120 FPS on both mobile and web.
class KeeprSplashScreen extends StatelessWidget {
  const KeeprSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.xl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Crisp elevated squircle badge without GPU blur jank
                    Container(
                      padding: const EdgeInsets.all(KeeprSpacing.xxs),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.22,
                          ),
                          width: 1.5,
                        ),
                      ),
                      child: const KeeprLogo(size: 80, borderRadius: 22),
                    ),
                    const SizedBox(height: KeeprSpacing.md),
                    Text(
                      'keepr.',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.1,
                        height: 1.05,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: KeeprSpacing.xxs),
                    Text(
                      'Keep room. Keep the rest.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: KeeprSpacing.lg),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        width: 56,
                        height: 3,
                        child: LinearProgressIndicator(
                          backgroundColor: colors.borderSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KeeprSpacing.lg,
                0,
                KeeprSpacing.lg,
                KeeprSpacing.xl,
              ),
              child: Text(
                'by twive.',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.textMuted,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

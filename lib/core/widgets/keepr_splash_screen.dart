import 'package:flutter/material.dart';

import '../theme/keepr_theme.dart';
import 'keepr_widgets.dart';

/// Minimalist, calm, modern startup splash screen shown while local SQLite
/// initializes. Automatically adapts to light/dark mode and custom theme color.
class KeeprSplashScreen extends StatefulWidget {
  const KeeprSplashScreen({super.key});

  @override
  State<KeeprSplashScreen> createState() => _KeeprSplashScreenState();
}

class _KeeprSplashScreenState extends State<KeeprSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleIn = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final primaryGlow = theme.colorScheme.primary.withValues(
      alpha: isDark ? 0.18 : 0.11,
    );

    final centerContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Elevated squircle logo badge with soft ambient halo
        Container(
          padding: const EdgeInsets.all(KeeprSpacing.xxs),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(
                  alpha: isDark ? 0.28 : 0.18,
                ),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const KeeprLogo(size: 88, borderRadius: 24),
        ),
        const SizedBox(height: KeeprSpacing.lg),

        // Modern lowercase indie wordmark
        Text(
          'keepr',
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -1.1,
            height: 1.05,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: KeeprSpacing.xs),

        // Calm brand tagline
        Text(
          'Keep room. Keep the rest.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.textMuted,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: KeeprSpacing.xl),

        // Sleek minimal loading pill instead of bulky spinner
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 72,
            height: 3.5,
            child: LinearProgressIndicator(
              backgroundColor: colors.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.18),
            radius: 0.85,
            colors: [
              primaryGlow,
              theme.scaffoldBackgroundColor,
            ],
            stops: const [0.0, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KeeprSpacing.xl,
                  ),
                  child: reduceMotion
                      ? centerContent
                      : FadeTransition(
                          opacity: _fadeIn,
                          child: ScaleTransition(
                            scale: _scaleIn,
                            child: centerContent,
                          ),
                        ),
                ),
              ),
              const Spacer(),
              // Calm offline-first reassurance footer
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KeeprSpacing.lg,
                  0,
                  KeeprSpacing.lg,
                  KeeprSpacing.xl,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: KeeprSpacing.xxs),
                    Flexible(
                      child: Text(
                        'Private • Stored on your device',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.textMuted,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

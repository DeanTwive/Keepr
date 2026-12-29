import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';

/// Displays a calm, subtle celebratory dialog when a Keep Jar crosses
/// 25%, 50%, 75%, or 100% of its goal for the first time.
Future<void> showJarMilestoneCelebration(
  BuildContext context, {
  required KeepJar jar,
  required int milestonePercent,
  required CurrencyInfo currency,
  required bool hideBalances,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _JarMilestoneCelebrationDialog(
      jar: jar,
      milestonePercent: milestonePercent,
      currency: currency,
      hideBalances: hideBalances,
    ),
  );
}

class _JarMilestoneCelebrationDialog extends StatefulWidget {
  const _JarMilestoneCelebrationDialog({
    required this.jar,
    required this.milestonePercent,
    required this.currency,
    required this.hideBalances,
  });

  final KeepJar jar;
  final int milestonePercent;
  final CurrencyInfo currency;
  final bool hideBalances;

  @override
  State<_JarMilestoneCelebrationDialog> createState() =>
      _JarMilestoneCelebrationDialogState();
}

class _JarMilestoneCelebrationDialogState
    extends State<_JarMilestoneCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.milestonePercent >= 100) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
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
    final brightness = theme.brightness;
    final jarAccent = CategoryCatalog.colorFor(widget.jar.colorKey, brightness);
    final badgeBg = CategoryCatalog.containerColorFor(
      widget.jar.colorKey,
      brightness,
    );
    final isGoalReached = widget.milestonePercent >= 100;

    final (String headline, String message, String buttonLabel) =
        switch (widget.milestonePercent) {
          100 => (
            'Goal reached!',
            'You reached 100% of ${widget.jar.name}. Take a moment to enjoy the room you built.',
            'Wonderful',
          ),
          75 => (
            'Three-quarters there!',
            '75% of ${widget.jar.name} is already tucked away. The finish line is in sight.',
            'Keep going',
          ),
          50 => (
            'Halfway there!',
            'You’ve kept 50% of ${widget.jar.name}. Steady habits really add up.',
            'Keep going',
          ),
          _ => (
            'Quarter of the way!',
            'You crossed 25% of ${widget.jar.name}. A great start to keep your rhythm.',
            'Keep going',
          ),
        };

    final particleColors = [
      jarAccent,
      theme.colorScheme.primary,
      colors.positive,
      colors.warning,
    ];

    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(KeeprSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 140,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return CustomPaint(
                          size: const Size(140, 112),
                          painter: _MilestoneBurstPainter(
                            progress: _controller.value,
                            colors: particleColors,
                          ),
                        );
                      },
                    ),
                  ),
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.82, end: 1.0).animate(
                      CurvedAnimation(
                        parent: _controller,
                        curve: Curves.easeOutBack,
                      ),
                    ),
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: jarAccent.withValues(alpha: 0.55),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        isGoalReached
                            ? Icons.workspace_premium_rounded
                            : CategoryCatalog.iconFor(widget.jar.iconKey),
                        size: 32,
                        color: jarAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: KeeprSpacing.sm,
                vertical: KeeprSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${widget.milestonePercent}% milestone',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: jarAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: KeeprSpacing.sm),
            Text(
              headline,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textMuted,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KeeprSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: KeeprSpacing.md,
                vertical: KeeprSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${MoneyFormatter.format(widget.jar.savedCents, widget.currency, hideBalance: widget.hideBalances)} saved of ${MoneyFormatter.format(widget.jar.targetCents, widget.currency, hideBalance: widget.hideBalances)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: KeeprSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle radial confetti-dot burst painted without third-party dependencies.
class _MilestoneBurstPainter extends CustomPainter {
  const _MilestoneBurstPainter({
    required this.progress,
    required this.colors,
  });

  final double progress;
  final List<Color> colors;

  static const int _particleCount = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final maxRadius = math.min(size.width, size.height) * 0.48;

    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < _particleCount; i++) {
      final angle = (i / _particleCount) * math.pi * 2 - (math.pi / 2);
      final radialFactor = i.isEven ? 1.0 : 0.72;
      final distance = (22.0 + (maxRadius - 14.0) * eased) * radialFactor;
      final dx = center.dx + math.cos(angle) * distance;
      final dy = center.dy + math.sin(angle) * distance;
      final radius = (i.isEven ? 4.2 : 3.0) * (1.0 - progress * 0.35);

      paint.color = colors[i % colors.length].withValues(alpha: opacity * 0.85);
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MilestoneBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

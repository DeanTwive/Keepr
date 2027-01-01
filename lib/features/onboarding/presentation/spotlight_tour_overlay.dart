import 'package:flutter/material.dart';

import '../../../core/theme/keepr_theme.dart';
import '../models/home_spotlight_keys.dart';

class _SpotlightStep {
  const _SpotlightStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.padding = const EdgeInsets.all(6),
    this.borderRadius = 20,
  });

  final GlobalKey targetKey;
  final String title;
  final String description;
  final EdgeInsets padding;
  final double borderRadius;
}

/// Manages Stage 2 (Live Spotlight Tour) over the real Home screen using
/// [GlobalKey] measurements and a single [OverlayEntry] with zero third-party
/// packages.
class SpotlightTourController {
  SpotlightTourController({
    required this.keys,
    required this.onFinish,
  });

  final HomeSpotlightKeys keys;
  final VoidCallback onFinish;

  OverlayEntry? _entry;
  int _stepIndex = 0;
  bool _disposed = false;

  late final List<_SpotlightStep> _steps = [
    _SpotlightStep(
      targetKey: keys.safeToSpendCardKey,
      title: 'Your Safe-to-Spend room',
      description:
          'See what is truly left to spend today, this week, or this month after upcoming bills.',
      padding: const EdgeInsets.all(6),
      borderRadius: 24,
    ),
    _SpotlightStep(
      targetKey: keys.quickAddFabKey,
      title: 'Log in one tap',
      description:
          'Tap + anytime to record an expense, income, or Keep Jar savings in seconds.',
      padding: const EdgeInsets.all(8),
      borderRadius: 999,
    ),
    _SpotlightStep(
      targetKey: keys.budgetsNavKey,
      title: 'Budgets & upcoming bills',
      description:
          'Keep recurring bills and category limits organized so surprises never throw you off.',
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      borderRadius: 16,
    ),
    _SpotlightStep(
      targetKey: keys.jarsNavKey,
      title: 'Keep Jars for savings',
      description:
          'Set money aside into named savings jars and celebrate milestones along the way.',
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      borderRadius: 16,
    ),
  ];

  bool get isShowing => _entry != null;

  void show(BuildContext context) {
    if (_disposed || _entry != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _stepIndex = 0;
    _entry = OverlayEntry(
      builder: (overlayContext) => _SpotlightTourLayer(
        step: _steps[_stepIndex],
        stepIndex: _stepIndex,
        totalSteps: _steps.length,
        onNext: _next,
        onSkip: _finish,
      ),
    );
    overlay.insert(_entry!);
    _ensureCurrentTargetVisible();
  }

  void _ensureCurrentTargetVisible() {
    final targetContext = _steps[_stepIndex].targetKey.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: 0.25,
    ).whenComplete(() {
      if (!_disposed) _entry?.markNeedsBuild();
    });
  }

  void _next() {
    if (_disposed) return;
    if (_stepIndex < _steps.length - 1) {
      _stepIndex++;
      _entry?.markNeedsBuild();
      _ensureCurrentTargetVisible();
    } else {
      _finish();
    }
  }

  void _finish() {
    dismiss();
    if (!_disposed) {
      onFinish();
    }
  }

  void dismiss() {
    _entry?.remove();
    _entry = null;
  }

  void dispose() {
    _disposed = true;
    dismiss();
  }
}

class _SpotlightTourLayer extends StatelessWidget {
  const _SpotlightTourLayer({
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.onNext,
    required this.onSkip,
  });

  final _SpotlightStep step;
  final int stepIndex;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  Rect? _measureTargetRect() {
    final ctx = step.targetKey.currentContext;
    if (ctx == null) return null;
    final renderObject = ctx.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final rawRect = topLeft & renderObject.size;
    return Rect.fromLTRB(
      rawRect.left - step.padding.left,
      rawRect.top - step.padding.top,
      rawRect.right + step.padding.right,
      rawRect.bottom + step.padding.bottom,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final media = MediaQuery.of(context);
    final screen = media.size;
    final safeTop = media.padding.top + KeeprSpacing.md;
    final safeBottom = media.padding.bottom + KeeprSpacing.md;
    final targetRect = _measureTargetRect();

    // Choose whether to place the tooltip card below or above the highlighted
    // widget so it never covers the cutout or clips off-screen.
    final bool placeAbove;
    if (targetRect == null) {
      placeAbove = false;
    } else {
      final spaceBelow = screen.height - safeBottom - targetRect.bottom;
      final spaceAbove = targetRect.top - safeTop;
      placeAbove = spaceBelow < 210 && spaceAbove > spaceBelow;
    }

    final tooltipCard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Card(
        key: const Key('spotlight_tooltip_card'),
        margin: EdgeInsets.zero,
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.all(KeeprSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Step ${stepIndex + 1} of $totalSteps',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    key: const Key('spotlight_skip_button'),
                    onPressed: onSkip,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.xs,
                      ),
                    ),
                    child: const Text('Skip tour'),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                step.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Text(
                step.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    key: const Key('spotlight_next_button'),
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(104, 44),
                    ),
                    child: Text(
                      stepIndex == totalSteps - 1 ? 'Done' : 'Next',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Dimmed scrim with rounded cutout around the live target widget.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onNext,
            child: CustomPaint(
              painter: _SpotlightCutoutPainter(
                targetRect: targetRect,
                borderRadius: step.borderRadius,
                scrimColor: Colors.black.withValues(alpha: 0.72),
                ringColor: theme.colorScheme.primary,
              ),
            ),
          ),

          // Positioned tooltip card styled with the app's existing Card theme.
          if (targetRect == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.md,
                ),
                child: tooltipCard,
              ),
            )
          else if (placeAbove)
            Positioned(
              left: KeeprSpacing.md,
              right: KeeprSpacing.md,
              bottom: (screen.height - targetRect.top + KeeprSpacing.md).clamp(
                safeBottom,
                screen.height - safeTop - 160,
              ),
              child: Center(child: tooltipCard),
            )
          else
            Positioned(
              left: KeeprSpacing.md,
              right: KeeprSpacing.md,
              top: (targetRect.bottom + KeeprSpacing.md).clamp(
                safeTop,
                screen.height - safeBottom - 160,
              ),
              child: Center(child: tooltipCard),
            ),
        ],
      ),
    );
  }
}

class _SpotlightCutoutPainter extends CustomPainter {
  const _SpotlightCutoutPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.scrimColor,
    required this.ringColor,
  });

  final Rect? targetRect;
  final double borderRadius;
  final Color scrimColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final path = Path()..addRect(fullRect);

    RRect? hole;
    if (targetRect != null && !targetRect!.isEmpty) {
      final radius = borderRadius >= 900
          ? Radius.circular(targetRect!.shortestSide / 2)
          : Radius.circular(borderRadius);
      hole = RRect.fromRectAndRadius(targetRect!, radius);
      path
        ..addRRect(hole)
        ..fillType = PathFillType.evenOdd;
    }

    canvas.drawPath(path, Paint()..color = scrimColor);

    if (hole != null) {
      canvas.drawRRect(
        hole,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightCutoutPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.ringColor != ringColor;
  }
}

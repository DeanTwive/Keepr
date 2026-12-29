import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/theme/keepr_theme.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  group('KeeprTheme whole-page tinting & WCAG 2.1 AA contrast', () {
    const testSeeds = <String, Color>{
      'Default Green': KeeprTheme.defaultSeedColor,
      'Ocean': Color(0xFF1D6FA5),
      'Rose': Color(0xFFBE4B6A),
      'Neon Yellow': Color(0xFFFFFF00),
      'Pure White': Color(0xFFFFFFFF),
      'Pure Black': Color(0xFF000000),
      'Pure Red': Color(0xFFFF0000),
      'Alpha Zero Seed': Color(0x001D6FA5),
    };

    for (final entry in testSeeds.entries) {
      test('maintains >= 4.5:1 text contrast in light and dark for ${entry.key}', () {
        for (final theme in [
          KeeprTheme.light(seedColor: entry.value),
          KeeprTheme.dark(seedColor: entry.value),
        ]) {
          final cs = theme.colorScheme;
          final semantic = theme.extension<KeeprSemanticColors>()!;

          // Primary body text vs scaffold and card surfaces.
          expect(
            _contrastRatio(cs.onSurface, theme.scaffoldBackgroundColor),
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} (${theme.brightness}) onSurface vs scaffold',
          );
          expect(
            _contrastRatio(cs.onSurface, semantic.surfaceElevated),
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} (${theme.brightness}) onSurface vs card',
          );
          // Muted secondary text vs scaffold and card surfaces.
          expect(
            _contrastRatio(semantic.textMuted, theme.scaffoldBackgroundColor),
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} (${theme.brightness}) textMuted vs scaffold',
          );
          expect(
            _contrastRatio(semantic.textMuted, semantic.surfaceElevated),
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} (${theme.brightness}) textMuted vs card',
          );
          // Primary button ink vs primary fill.
          expect(
            _contrastRatio(cs.onPrimary, cs.primary),
            greaterThanOrEqualTo(4.5),
            reason: '${entry.key} (${theme.brightness}) onPrimary vs primary',
          );
          // Dark mode must never use harsh pure black scaffold.
          if (theme.brightness == Brightness.dark) {
            expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFF000000)));
          }
        }
      });
    }

    test('custom seed colors visibly tint scaffold and cards cohesively', () {
      final defaultLight = KeeprTheme.light();
      final oceanLight = KeeprTheme.light(seedColor: const Color(0xFF1D6FA5));
      final roseDark = KeeprTheme.dark(seedColor: const Color(0xFFBE4B6A));
      final defaultDark = KeeprTheme.dark();

      expect(
        oceanLight.scaffoldBackgroundColor,
        isNot(defaultLight.scaffoldBackgroundColor),
      );
      expect(
        oceanLight.cardTheme.color,
        isNot(defaultLight.cardTheme.color),
      );
      expect(
        oceanLight.appBarTheme.backgroundColor,
        oceanLight.scaffoldBackgroundColor,
      );
      expect(
        roseDark.scaffoldBackgroundColor,
        isNot(defaultDark.scaffoldBackgroundColor),
      );
      expect(
        roseDark.extension<KeeprSemanticColors>()!.surfaceElevated,
        isNot(defaultDark.extension<KeeprSemanticColors>()!.surfaceElevated),
      );
    });
  });
}

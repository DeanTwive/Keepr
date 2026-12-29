import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/theme/category_catalog.dart';
import 'package:keepr/core/utils/installment_calculator.dart';
import 'package:keepr/core/utils/jar_milestone_detector.dart';

void main() {
  group('CategoryCatalog.resolveColor', () {
    test('parses valid #RRGGBB hex and falls back safely on invalid values', () {
      expect(CategoryCatalog.parseHex('#1D6FA5'), const Color(0xFF1D6FA5));
      expect(CategoryCatalog.parseHex('#1d6fa5'), const Color(0xFF1D6FA5));
      expect(CategoryCatalog.parseHex('not-a-hex'), isNull);
      expect(CategoryCatalog.parseHex('#123'), isNull);

      final fallback = CategoryCatalog.resolveColor(
        colorKey: 'amber',
        colorHex: 'invalid',
        brightness: Brightness.light,
      );
      expect(fallback, CategoryCatalog.colorFor('amber', Brightness.light));
    });

    test('lifts dark hex colors in dark mode for contrast', () {
      final resolvedDark = CategoryCatalog.resolveColor(
        colorKey: 'sage',
        colorHex: '#111111',
        brightness: Brightness.dark,
      );
      expect(HSLColor.fromColor(resolvedDark).lightness, greaterThanOrEqualTo(0.65));
    });
  });

  group('InstallmentCalculator (integer-cent & calendar safety)', () {
    test('splits remainder cents cleanly with exact total sum', () {
      final slices = InstallmentCalculator.buildSchedule(
        totalCents: 100000, // ₱1,000.00 / 3
        months: 3,
        startDate: DateTime(2026, 1, 15),
      );
      expect(slices.length, 3);
      expect(slices.map((s) => s.amountCents).toList(), [33334, 33333, 33333]);
      final sum = slices.fold<int>(0, (acc, s) => acc + s.amountCents);
      expect(sum, 100000);
      expect(slices.map((s) => s.index).toList(), [1, 2, 3]);
    });

    test('clamps Jan 31 across leap and non-leap Februaries and restores Mar 31', () {
      final nonLeap = InstallmentCalculator.buildSchedule(
        totalCents: 30000,
        months: 3,
        startDate: DateTime(2025, 1, 31),
      );
      expect(nonLeap[0].occurredAt, DateTime(2025, 1, 31));
      expect(nonLeap[1].occurredAt, DateTime(2025, 2, 28));
      expect(nonLeap[2].occurredAt, DateTime(2025, 3, 31));

      final leap = InstallmentCalculator.buildSchedule(
        totalCents: 30000,
        months: 3,
        startDate: DateTime(2024, 1, 31),
      );
      expect(leap[1].occurredAt, DateTime(2024, 2, 29));
      expect(leap[2].occurredAt, DateTime(2024, 3, 31));
    });

    test('advances subscription occurrences with anchorDay clamping', () {
      final feb = InstallmentCalculator.nextOccurrence(
        previous: DateTime(2025, 1, 31),
        cadence: SubscriptionCadence.monthly,
        anchorDay: 31,
      );
      expect(feb, DateTime(2025, 2, 28));

      final mar = InstallmentCalculator.nextOccurrence(
        previous: feb,
        cadence: SubscriptionCadence.monthly,
        anchorDay: 31,
      );
      expect(mar, DateTime(2025, 3, 31));

      final nextYear = InstallmentCalculator.nextOccurrence(
        previous: DateTime(2024, 2, 29),
        cadence: SubscriptionCadence.yearly,
        anchorDay: 29,
      );
      expect(nextYear, DateTime(2025, 2, 28));
    });
  });

  group('JarMilestoneDetector (exact integer-cent milestones)', () {
    test('does not prematurely report 100% at 99.51%', () {
      expect(
        JarMilestoneDetector.displayPercent(
          savedCents: 9951,
          targetCents: 10000,
        ),
        99,
      );
      expect(
        JarMilestoneDetector.isReached(
          savedCents: 9951,
          targetCents: 10000,
          milestone: 100,
        ),
        isFalse,
      );
      expect(
        JarMilestoneDetector.isReached(
          savedCents: 10000,
          targetCents: 10000,
          milestone: 100,
        ),
        isTrue,
      );
    });

    test('celebrates single highest crossed milestone and never re-fires', () {
      // Jump 0% -> 80% fires only 75.
      expect(
        JarMilestoneDetector.detectNewlyCelebrated(
          oldSavedCents: 0,
          newSavedCents: 80000,
          targetCents: 100000,
          highestAlreadyCelebrated: 0,
        ),
        75,
      );

      // Reduce to 40% then re-add to 60% does NOT re-fire 50 when 75 already celebrated.
      expect(
        JarMilestoneDetector.detectNewlyCelebrated(
          oldSavedCents: 40000,
          newSavedCents: 60000,
          targetCents: 100000,
          highestAlreadyCelebrated: 75,
        ),
        isNull,
      );

      // Open-ended jar (target == 0) never fires milestones.
      expect(
        JarMilestoneDetector.detectNewlyCelebrated(
          oldSavedCents: 0,
          newSavedCents: 50000,
          targetCents: 0,
          highestAlreadyCelebrated: 0,
        ),
        isNull,
      );
    });
  });
}

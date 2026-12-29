import 'cycle_calculator.dart';

/// Supported cadences for recurring subscriptions.
enum SubscriptionCadence {
  weekly(storageKey: 'weekly', label: 'Weekly', shortUnit: 'wk'),
  monthly(storageKey: 'monthly', label: 'Monthly', shortUnit: 'mo'),
  yearly(storageKey: 'yearly', label: 'Yearly', shortUnit: 'yr');

  const SubscriptionCadence({
    required this.storageKey,
    required this.label,
    required this.shortUnit,
  });

  final String storageKey;
  final String label;
  final String shortUnit;

  static SubscriptionCadence fromStorageKey(String? key) {
    return switch (key) {
      'weekly' => SubscriptionCadence.weekly,
      'yearly' => SubscriptionCadence.yearly,
      _ => SubscriptionCadence.monthly,
    };
  }
}

/// Scheduled installment slice produced by [InstallmentCalculator].
class InstallmentSlice {
  const InstallmentSlice({
    required this.index,
    required this.totalCount,
    required this.amountCents,
    required this.occurredAt,
  });

  /// 1-based installment number (1..totalCount).
  final int index;
  final int totalCount;
  final int amountCents;
  final DateTime occurredAt;
}

/// Pure integer-cent calculator for installment schedules and recurring
/// subscription due-date advancement.
abstract final class InstallmentCalculator {
  /// Splits [totalCents] into [months] exact integer minor-unit slices whose
  /// sum equals [totalCents] with zero penny drift.
  ///
  /// The remainder (`totalCents % months`) is front-loaded as +1 minor unit on
  /// the first `rem` installments, so consecutive payments differ by at most 1
  /// minor unit. Month-end dates clamp safely via [CycleCalculator.clampDayInMonth].
  static List<InstallmentSlice> buildSchedule({
    required int totalCents,
    required int months,
    required DateTime startDate,
  }) {
    if (totalCents <= 0 || months < 1) return const [];

    final base = totalCents ~/ months;
    final rem = totalCents % months;
    final anchorDay = startDate.day;
    final startTotalMonths = (startDate.year * 12) + (startDate.month - 1);

    return List<InstallmentSlice>.generate(months, (i) {
      final sliceAmount = base + (i < rem ? 1 : 0);
      final targetMonthIndex = startTotalMonths + i;
      final year = targetMonthIndex ~/ 12;
      final month = (targetMonthIndex % 12) + 1;
      final clampedDay = CycleCalculator.clampDayInMonth(year, month, anchorDay);
      final occurredAt = DateTime(
        clampedDay.year,
        clampedDay.month,
        clampedDay.day,
        startDate.hour,
        startDate.minute,
      );
      return InstallmentSlice(
        index: i + 1,
        totalCount: months,
        amountCents: sliceAmount,
        occurredAt: occurredAt,
      );
    }, growable: false);
  }

  /// Advances a subscription occurrence date by 1 cadence step while keeping
  /// [anchorDay] intact across shorter months (e.g. Jan 31 -> Feb 28 -> Mar 31).
  static DateTime nextOccurrence({
    required DateTime previous,
    required SubscriptionCadence cadence,
    required int anchorDay,
  }) {
    switch (cadence) {
      case SubscriptionCadence.weekly:
        return previous.add(const Duration(days: 7));
      case SubscriptionCadence.monthly:
        final nextMonthIndex = (previous.year * 12) + previous.month;
        final year = nextMonthIndex ~/ 12;
        final month = (nextMonthIndex % 12) + 1;
        final clamped = CycleCalculator.clampDayInMonth(year, month, anchorDay);
        return DateTime(
          clamped.year,
          clamped.month,
          clamped.day,
          previous.hour,
          previous.minute,
        );
      case SubscriptionCadence.yearly:
        final clamped = CycleCalculator.clampDayInMonth(
          previous.year + 1,
          previous.month,
          anchorDay,
        );
        return DateTime(
          clamped.year,
          clamped.month,
          clamped.day,
          previous.hour,
          previous.minute,
        );
    }
  }
}

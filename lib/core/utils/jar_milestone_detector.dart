/// Pure integer-math helper for Keep Jar milestone progress and detection.
abstract final class JarMilestoneDetector {
  static const List<int> milestones = [25, 50, 75, 100];

  /// Exact integer check: returns true only when `savedCents / targetCents >= milestone / 100`.
  ///
  /// Prevents premature rounding bugs (e.g. 99.51% never counts as 100%).
  static bool isReached({
    required int savedCents,
    required int targetCents,
    required int milestone,
  }) {
    if (targetCents <= 0 || savedCents <= 0) return false;
    return savedCents * 100 >= targetCents * milestone;
  }

  /// Floored display percentage (0..100), so 99.51% displays as 99% until
  /// the full target is actually reached.
  static int displayPercent({
    required int savedCents,
    required int targetCents,
  }) {
    if (targetCents <= 0 || savedCents <= 0) return 0;
    if (savedCents >= targetCents) return 100;
    return ((savedCents * 100) ~/ targetCents).clamp(0, 99);
  }

  /// Returns the highest milestone currently reached (0, 25, 50, 75, or 100).
  static int highestReached({
    required int savedCents,
    required int targetCents,
  }) {
    if (targetCents <= 0 || savedCents <= 0) return 0;
    var highest = 0;
    for (final m in milestones) {
      if (isReached(savedCents: savedCents, targetCents: targetCents, milestone: m)) {
        highest = m;
      }
    }
    return highest;
  }

  /// Returns the single highest newly crossed milestone (25, 50, 75, or 100)
  /// when depositing into a jar, or `null` if no new milestone was reached.
  ///
  /// - Never fires for open-ended jars (`targetCents <= 0`).
  /// - Never fires on withdrawals (`newSavedCents <= oldSavedCents`).
  /// - Never re-fires milestones at or below [highestAlreadyCelebrated].
  static int? detectNewlyCelebrated({
    required int oldSavedCents,
    required int newSavedCents,
    required int targetCents,
    required int highestAlreadyCelebrated,
  }) {
    if (targetCents <= 0 || newSavedCents <= oldSavedCents) return null;

    final floorBaseline = highestAlreadyCelebrated >
            highestReached(savedCents: oldSavedCents, targetCents: targetCents)
        ? highestAlreadyCelebrated
        : highestReached(savedCents: oldSavedCents, targetCents: targetCents);

    final newHighest = highestReached(
      savedCents: newSavedCents,
      targetCents: targetCents,
    );

    if (newHighest > floorBaseline) {
      return newHighest;
    }
    return null;
  }
}

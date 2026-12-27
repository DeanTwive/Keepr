/// Supported budgeting cycles for keepr.
enum BudgetCycle {
  daily(storageKey: 'daily', label: 'Daily', periodNoun: 'today'),
  weekly(storageKey: 'weekly', label: 'Weekly', periodNoun: 'this week'),
  monthly(storageKey: 'monthly', label: 'Monthly', periodNoun: 'this month');

  const BudgetCycle({
    required this.storageKey,
    required this.label,
    required this.periodNoun,
  });

  final String storageKey;
  final String label;
  final String periodNoun;

  static BudgetCycle fromStorageKey(String? key) {
    return switch (key) {
      'daily' => BudgetCycle.daily,
      'weekly' => BudgetCycle.weekly,
      _ => BudgetCycle.monthly,
    };
  }
}

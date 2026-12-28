/// Supported budgeting cycles for keepr.
enum BudgetCycle {
  once(storageKey: 'once', label: 'Once', periodNoun: 'once'),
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
      'once' => BudgetCycle.once,
      'daily' => BudgetCycle.daily,
      'weekly' => BudgetCycle.weekly,
      _ => BudgetCycle.monthly,
    };
  }

  /// Repeating cycles used for Home/overall budget cadence.
  static const List<BudgetCycle> repeating = [daily, weekly, monthly];
}

/// Entry type for local transactions.
enum TransactionType {
  expense(storageKey: 'expense', label: 'Expense'),
  income(storageKey: 'income', label: 'Income');

  const TransactionType({required this.storageKey, required this.label});

  final String storageKey;
  final String label;

  static TransactionType fromStorageKey(String? key) {
    return key == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../providers/dashboard_providers.dart';

/// Opens the "Check a buy" affordability helper sheet.
///
/// Lets users test a planned purchase against their remaining budget before
/// spending, then either log it directly or save for it in a Keep Jar.
Future<void> showBudgetCheckSheet(
  BuildContext context, {
  VoidCallback? onOpenBudgets,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BudgetCheckSheet(onOpenBudgets: onOpenBudgets),
  );
}

class BudgetCheckSheet extends ConsumerStatefulWidget {
  const BudgetCheckSheet({super.key, this.onOpenBudgets});

  final VoidCallback? onOpenBudgets;

  @override
  ConsumerState<BudgetCheckSheet> createState() => _BudgetCheckSheetState();
}

class _BudgetCheckSheetState extends ConsumerState<BudgetCheckSheet> {
  final _amountController = TextEditingController();
  final _itemController = TextEditingController();

  int? _selectedCategoryId;
  bool _isWorking = false;

  @override
  void dispose() {
    _amountController.dispose();
    _itemController.dispose();
    super.dispose();
  }

  Future<void> _logSpend({
    required int amountCents,
    required List<Category> categories,
  }) async {
    if (_isWorking || amountCents <= 0) return;
    final categoryId =
        _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);
    if (categoryId == null) return;

    setState(() => _isWorking = true);
    try {
      await ref.read(databaseProvider).addTransaction(
            categoryId: categoryId,
            amountCents: amountCents,
            occurredAt: DateTime.now(),
            note: _itemController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Spend logged to your budget.')),
      );
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _saveInKeepJar({required int amountCents}) async {
    if (_isWorking || amountCents <= 0) return;
    setState(() => _isWorking = true);
    try {
      final rawName = _itemController.text.trim();
      final jarName = rawName.isEmpty ? 'Planned buy' : rawName;
      await ref.read(databaseProvider).createJar(
            name: jarName,
            targetCents: amountCents,
            savedCents: 0,
            iconKey: 'savings',
            colorKey: 'sage',
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "$jarName" to your Keep Jars.')),
      );
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final activeCycle = ref.watch(activeCycleProvider);
    final snapshot = ref.watch(dashboardSnapshotProvider).value;
    final categories = ref.watch(activeCategoriesProvider).value ?? const [];

    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );

    CategoryProgressItem? selectedProgress;
    if (snapshot != null && _selectedCategoryId != null) {
      for (final item in snapshot.allCategoryProgress) {
        if (item.category.id == _selectedCategoryId) {
          selectedProgress = item;
          break;
        }
      }
    }

    final PurchaseCheckResult? checkResult =
        (snapshot != null && amountCents > 0)
        ? CycleCalculator.evaluatePurchase(
            summary: snapshot.summary,
            amountCents: amountCents,
            categoryLimitCents: selectedProgress?.scaledLimitCents,
            categorySpentCents: selectedProgress?.spentCents,
            isCategoryRecurring: selectedProgress?.category.isRecurring ?? false,
          )
        : null;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KeeprSpacing.xl,
            0,
            KeeprSpacing.xl,
            KeeprSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.fact_check_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Text(
                    'Check a buy',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                'Enter what you plan to buy to see if it fits your ${activeCycle.label.toLowerCase()} budget.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Amount input
              TextField(
                controller: _amountController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.supportsDecimals,
                ),
                inputFormatters: [
                  ThousandsAmountInputFormatter(
                    allowDecimal: currency.supportsDecimals,
                  ),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  labelText: 'How much does it cost?',
                  prefixText: '${currency.symbol} ',
                  hintText: currency.supportsDecimals ? '0.00' : '0',
                ),
              ),
              const SizedBox(height: KeeprSpacing.sm),

              // Item name (optional)
              TextField(
                controller: _itemController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'What are you buying? (optional)',
                  hintText: 'e.g. New shoes, Headphones, Dinner out',
                  isDense: true,
                ),
              ),
              const SizedBox(height: KeeprSpacing.sm),

              // Optional category chip strip
              Text(
                'Category (optional)',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: KeeprSpacing.xs),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final selected = _selectedCategoryId == cat.id;
                    return ChoiceChip(
                      avatar: Icon(
                        CategoryCatalog.iconFor(cat.iconKey),
                        size: 16,
                      ),
                      label: Text(cat.name),
                      selected: selected,
                      onSelected: (isSelected) {
                        setState(() {
                          _selectedCategoryId = isSelected ? cat.id : null;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Live Verdict Card
              if (checkResult != null) ...[
                _PurchaseVerdictCard(
                  result: checkResult,
                  cycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  selectedCategoryName: selectedProgress?.category.name,
                ),
                const SizedBox(height: KeeprSpacing.md),

                if (checkResult.verdict == PurchaseVerdict.noBudget)
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onOpenBudgets?.call();
                    },
                    child: const Text('Set up a budget first'),
                  )
                else if (checkResult.verdict == PurchaseVerdict.overBudget) ...[
                  FilledButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _saveInKeepJar(amountCents: amountCents),
                    icon: const Icon(Icons.savings_outlined, size: 20),
                    label: const Text('Save for it in a Keep Jar'),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  OutlinedButton(
                    onPressed: _isWorking
                        ? null
                        : () => _logSpend(
                              amountCents: amountCents,
                              categories: categories,
                            ),
                    child: Text(
                      'Buy & log ${MoneyFormatter.format(amountCents, currency)} anyway',
                    ),
                  ),
                ] else ...[
                  FilledButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _logSpend(
                              amountCents: amountCents,
                              categories: categories,
                            ),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: Text(
                      'Log ${MoneyFormatter.format(amountCents, currency)} spend',
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  TextButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _saveInKeepJar(amountCents: amountCents),
                    icon: const Icon(Icons.savings_outlined, size: 18),
                    label: const Text('Or save for it in a Keep Jar'),
                  ),
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(KeeprSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: colors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: KeeprSpacing.sm),
                      Expanded(
                        child: Text(
                          snapshot != null && snapshot.summary.hasBudgetConfigured
                              ? 'Current room ${activeCycle.periodNoun}: ${MoneyFormatter.format(snapshot.summary.safeToSpendCents, currency, hideBalance: hideBalances)}'
                              : 'Enter an amount above to check if it fits your budget.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseVerdictCard extends StatelessWidget {
  const _PurchaseVerdictCard({
    required this.result,
    required this.cycle,
    required this.currency,
    required this.hideBalances,
    this.selectedCategoryName,
  });

  final PurchaseCheckResult result;
  final BudgetCycle cycle;
  final CurrencyInfo currency;
  final bool hideBalances;
  final String? selectedCategoryName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    final (IconData icon, Color fg, Color bg, String headline, String detail) =
        switch (result.verdict) {
          PurchaseVerdict.comfortable => (
            Icons.check_circle_rounded,
            colors.positive,
            colors.positiveContainer,
            'Yes — fits your budget',
            cycle == BudgetCycle.daily
                ? 'You will still have ${MoneyFormatter.format(result.remainingAfterCents, currency, hideBalance: hideBalances)} left today.'
                : 'You will still have ${MoneyFormatter.format(result.remainingAfterCents, currency, hideBalance: hideBalances)} left ${cycle.periodNoun} (about ${MoneyFormatter.format(result.dailyRoomAfterCents, currency, hideBalance: hideBalances)}/day).',
          ),
          PurchaseVerdict.tight => (
            Icons.info_rounded,
            colors.warning,
            colors.warningContainer,
            result.exceedsCategoryLimit && selectedCategoryName != null
                ? 'Fits overall budget, over $selectedCategoryName limit'
                : 'Fits, but leaves little room',
            result.exceedsCategoryLimit && selectedCategoryName != null
                ? 'Over $selectedCategoryName by ${MoneyFormatter.format(result.categoryOverByCents, currency, hideBalance: hideBalances)}, with ${MoneyFormatter.format(result.remainingAfterCents, currency, hideBalance: hideBalances)} left overall.'
                : 'After buying, you will have ${MoneyFormatter.format(result.remainingAfterCents, currency, hideBalance: hideBalances)} left ${cycle.periodNoun} (${MoneyFormatter.format(result.dailyRoomAfterCents, currency, hideBalance: hideBalances)}/day).',
          ),
          PurchaseVerdict.overBudget => (
            Icons.warning_amber_rounded,
            colors.softAlert,
            colors.softAlertContainer,
            'Over budget by ${MoneyFormatter.format(result.overBudgetByCents, currency, hideBalance: hideBalances)}',
            'Buying this pushes your ${cycle.label.toLowerCase()} budget into the negative. Consider waiting or saving for it in a Keep Jar.',
          ),
          PurchaseVerdict.noBudget => (
            Icons.tune_rounded,
            colors.textMuted,
            colors.surfaceSubtle,
            'No budget set yet',
            'Set a ${cycle.label.toLowerCase()} budget first so keepr can check if this purchase fits.',
          ),
        };

    return Container(
      padding: const EdgeInsets.all(KeeprSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fg.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 24),
          const SizedBox(width: KeeprSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../dashboard/providers/dashboard_providers.dart';

/// Calm 1-tap category rebalancing sheet ("Cover from another category").
///
/// Prevents overspending shame spirals by letting users shift headroom between
/// categories inside an atomic SQLite transaction.
Future<void> showRebalanceSheet(
  BuildContext context, {
  required CategoryProgressItem targetItem,
  required List<CategoryProgressItem> allProgress,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _RebalanceSheetBody(
      targetItem: targetItem,
      allProgress: allProgress,
    ),
  );
}

class _RebalanceSheetBody extends ConsumerStatefulWidget {
  const _RebalanceSheetBody({
    required this.targetItem,
    required this.allProgress,
  });

  final CategoryProgressItem targetItem;
  final List<CategoryProgressItem> allProgress;

  @override
  ConsumerState<_RebalanceSheetBody> createState() =>
      _RebalanceSheetBodyState();
}

class _RebalanceSheetBodyState extends ConsumerState<_RebalanceSheetBody> {
  bool _isWorking = false;

  Future<void> _coverFrom(
    CategoryProgressItem donor,
    int amountToMoveCents,
  ) async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    try {
      final ok = await ref.read(databaseProvider).rebalanceCategoryBudget(
            fromCategoryId: donor.category.id,
            toCategoryId: widget.targetItem.category.id,
            amountCents: amountToMoveCents,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Covered ${widget.targetItem.category.name} from ${donor.category.name}.',
            ),
          ),
        );
      }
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

    final targetCycle = BudgetCycle.fromStorageKey(
      widget.targetItem.category.budgetCycle,
    );

    // Donor categories must share the same budget cycle and have available room.
    final donors = widget.allProgress.where((item) {
      if (item.category.id == widget.targetItem.category.id) return false;
      if (BudgetCycle.fromStorageKey(item.category.budgetCycle) !=
          targetCycle) {
        return false;
      }
      return item.remainingCents > 0 && item.category.budgetLimitCents > 0;
    }).toList(growable: false);

    final overage = widget.targetItem.overageCents;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          KeeprSpacing.xl,
          KeeprSpacing.xs,
          KeeprSpacing.xl,
          KeeprSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calm rebalance',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Text(
              '${widget.targetItem.category.name} went over by '
              '${MoneyFormatter.format(overage, currency, hideBalance: hideBalances)}. '
              'Shift room from another ${targetCycle.label.toLowerCase()} category—no guilt.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: KeeprSpacing.lg),
            if (donors.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(KeeprSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'No other ${targetCycle.label.toLowerCase()} categories currently have spare limit. '
                  'You can adjust limits directly in Budgets.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: donors.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: KeeprSpacing.xs),
                  itemBuilder: (context, index) {
                    final donor = donors[index];
                    final transferable = overage < donor.remainingCents
                        ? overage
                        : donor.remainingCents;
                    final clampedTransfer =
                        transferable <= donor.category.budgetLimitCents
                        ? transferable
                        : donor.category.budgetLimitCents;
                    final brightness = theme.brightness;

                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: colors.borderSubtle),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: CategoryCatalog.resolveContainerColor(
                          colorKey: donor.category.colorKey,
                          colorHex: donor.category.colorHex,
                          brightness: brightness,
                        ),
                        child: Icon(
                          CategoryCatalog.iconFor(donor.category.iconKey),
                          color: CategoryCatalog.resolveColor(
                            colorKey: donor.category.colorKey,
                            colorHex: donor.category.colorHex,
                            brightness: brightness,
                          ),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        donor.category.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${MoneyFormatter.format(donor.remainingCents, currency, hideBalance: hideBalances)} room available',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: _isWorking || clampedTransfer <= 0
                            ? null
                            : () => _coverFrom(donor, clampedTransfer),
                        child: Text(
                          'Move ${MoneyFormatter.format(clampedTransfer, currency, hideBalance: hideBalances)}',
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

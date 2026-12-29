import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';

class _OverallBudgetResult {
  const _OverallBudgetResult({
    required this.cycle,
    required this.amountCents,
  });

  final BudgetCycle cycle;
  final int amountCents;
}

/// Shared dialog for setting the user's overall Daily / Weekly / Monthly budget.
///
/// Accessible directly from both the Home dashboard ("Budget" / "Set budget")
/// and the Budgets screen wallet card. Resets any Home cycle override on save
/// so the newly chosen cycle is immediately reflected.
Future<bool> showOverallBudgetDialog(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onManageAllBudgets,
}) async {
  final profile = ref.read(profileStreamProvider).value;
  final currency = ref.read(currencyProvider);
  final currentCents = profile?.cycleBudgetCents ?? 0;
  final initialCycle = BudgetCycle.fromStorageKey(profile?.defaultCycle);

  final result = await showDialog<_OverallBudgetResult>(
    context: context,
    builder: (_) => _OverallBudgetDialog(
      currentCents: currentCents,
      initialCycle:
          initialCycle == BudgetCycle.once ? BudgetCycle.monthly : initialCycle,
      currency: currency,
      onManageAllBudgets: onManageAllBudgets,
    ),
  );

  if (result == null) return false;

  await ref.read(databaseProvider).updateProfile(
        defaultCycle: result.cycle,
        cycleBudgetCents: result.amountCents,
      );
  ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
  return true;
}

class _OverallBudgetDialog extends StatefulWidget {
  const _OverallBudgetDialog({
    required this.currentCents,
    required this.initialCycle,
    required this.currency,
    this.onManageAllBudgets,
  });

  final int currentCents;
  final BudgetCycle initialCycle;
  final CurrencyInfo currency;
  final VoidCallback? onManageAllBudgets;

  @override
  State<_OverallBudgetDialog> createState() => _OverallBudgetDialogState();
}

class _OverallBudgetDialogState extends State<_OverallBudgetDialog> {
  late final TextEditingController _controller;
  late BudgetCycle _selectedCycle;

  @override
  void initState() {
    super.initState();
    _selectedCycle = widget.initialCycle;
    _controller = TextEditingController(
      text: MoneyFormatter.toEditableString(
        widget.currentCents,
        widget.currency,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = MoneyFormatter.parseToMinorUnits(
      _controller.text,
      widget.currency,
    );
    Navigator.of(context).pop(
      _OverallBudgetResult(cycle: _selectedCycle, amountCents: parsed),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set overall budget'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<BudgetCycle>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: BudgetCycle.daily,
                  label: Text('Daily', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                ButtonSegment(
                  value: BudgetCycle.weekly,
                  label: Text('Weekly', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                ButtonSegment(
                  value: BudgetCycle.monthly,
                  label: Text('Monthly', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
              selected: {_selectedCycle},
              onSelectionChanged: (selection) =>
                  setState(() => _selectedCycle = selection.first),
            ),
            const SizedBox(height: KeeprSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.currency.supportsDecimals,
              ),
              inputFormatters: [
                ThousandsAmountInputFormatter(
                  allowDecimal: widget.currency.supportsDecimals,
                ),
              ],
              decoration: InputDecoration(
                prefixText: '${widget.currency.symbol} ',
                hintText: widget.currency.supportsDecimals ? '0.00' : '0',
                labelText: '${_selectedCycle.label} budget',
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (widget.onManageAllBudgets != null) ...[
              const SizedBox(height: KeeprSpacing.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onManageAllBudgets!();
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KeeprSpacing.xs,
                    ),
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Manage categories & bills'),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

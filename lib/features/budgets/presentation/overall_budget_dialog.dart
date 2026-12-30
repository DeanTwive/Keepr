import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';

/// Shared dialog for setting the user's overall Daily / Weekly / Monthly budget.
///
/// Accessible directly from both the Home dashboard ("Set budget") and the
/// Budgets screen wallet card. Commits to local SQLite before closing and
/// resets any Home cycle override so the updated budget appears immediately.
Future<bool> showOverallBudgetDialog(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onManageAllBudgets,
}) async {
  final profile = ref.read(profileStreamProvider).value;
  final currency = ref.read(currencyProvider);
  final currentCents = profile?.cycleBudgetCents ?? 0;
  final initialCycle = BudgetCycle.fromStorageKey(profile?.defaultCycle);

  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _OverallBudgetDialog(
      currentCents: currentCents,
      initialCycle:
          initialCycle == BudgetCycle.once ? BudgetCycle.monthly : initialCycle,
      currency: currency,
      onManageAllBudgets: onManageAllBudgets,
    ),
  );

  return saved == true;
}

class _OverallBudgetDialog extends ConsumerStatefulWidget {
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
  ConsumerState<_OverallBudgetDialog> createState() =>
      _OverallBudgetDialogState();
}

class _OverallBudgetDialogState extends ConsumerState<_OverallBudgetDialog> {
  late final TextEditingController _controller;
  late BudgetCycle _selectedCycle;
  bool _isSaving = false;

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

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final parsed = MoneyFormatter.parseToMinorUnits(
        _controller.text,
        widget.currency,
      );
      await ref.read(databaseProvider).updateProfile(
            defaultCycle: _selectedCycle,
            cycleBudgetCents: parsed,
          );
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
                  label: Text(
                    'Daily',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment(
                  value: BudgetCycle.weekly,
                  label: Text(
                    'Weekly',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment(
                  value: BudgetCycle.monthly,
                  label: Text(
                    'Monthly',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
                  onPressed: _isSaving
                      ? null
                      : () {
                          Navigator.of(context).pop(false);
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
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

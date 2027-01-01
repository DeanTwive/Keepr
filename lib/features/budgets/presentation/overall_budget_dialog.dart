import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/currency_info.dart';
import '../../../core/models/income_schedule.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/widgets/budget_schedule_picker.dart';

/// Shared dialog for setting the user's overall budget and custom schedule
/// (Daily, Weekly / multi-weekday student allowance, Twice a month, or Monthly).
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
  final initialSchedule = IncomeSchedule.fromStorage(
    typeKey: profile?.incomeScheduleType,
    daysCsv: profile?.incomeScheduleDays,
    fallbackDay: profile?.paydayDayOfMonth ?? 1,
  );

  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _OverallBudgetDialog(
      currentCents: currentCents,
      initialSchedule: initialSchedule,
      currency: currency,
      onManageAllBudgets: onManageAllBudgets,
    ),
  );

  return saved == true;
}

class _OverallBudgetDialog extends ConsumerStatefulWidget {
  const _OverallBudgetDialog({
    required this.currentCents,
    required this.initialSchedule,
    required this.currency,
    this.onManageAllBudgets,
  });

  final int currentCents;
  final IncomeSchedule initialSchedule;
  final CurrencyInfo currency;
  final VoidCallback? onManageAllBudgets;

  @override
  ConsumerState<_OverallBudgetDialog> createState() =>
      _OverallBudgetDialogState();
}

class _OverallBudgetDialogState extends ConsumerState<_OverallBudgetDialog> {
  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _fullDate = DateFormat('MMM d, yyyy');

  late final TextEditingController _controller;
  late IncomeSchedule _schedule;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _schedule = widget.initialSchedule;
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

  String _formatDateRange(CyclePeriod period) {
    final start = period.start;
    final inclusiveEnd = period.endExclusive.subtract(const Duration(days: 1));
    if (start.year == inclusiveEnd.year &&
        start.month == inclusiveEnd.month &&
        start.day == inclusiveEnd.day) {
      return _fullDate.format(start);
    }
    if (start.year == inclusiveEnd.year) {
      return '${_shortDate.format(start)} – ${_fullDate.format(inclusiveEnd)}';
    }
    return '${_fullDate.format(start)} – ${_fullDate.format(inclusiveEnd)}';
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final parsed = MoneyFormatter.parseToMinorUnits(
        _controller.text,
        widget.currency,
      );
      final primaryMonthDay =
          (_schedule.type == IncomeScheduleType.monthly ||
                  _schedule.type == IncomeScheduleType.semiMonthly) &&
              _schedule.days.isNotEmpty
          ? _schedule.days.first
          : null;
      final primaryWeekDay =
          _schedule.type == IncomeScheduleType.weekly &&
              _schedule.days.isNotEmpty
          ? _schedule.days.first
          : null;

      await ref.read(databaseProvider).updateProfile(
            defaultCycle: _schedule.linkedBudgetCycle,
            cycleBudgetCents: parsed,
            incomeScheduleType: _schedule.type.storageKey,
            incomeScheduleDays: _schedule.toDaysCsv(),
            paydayDayOfMonth: primaryMonthDay,
            weekStartDay: primaryWeekDay,
          );
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final amountCents = MoneyFormatter.parseToMinorUnits(
      _controller.text,
      widget.currency,
    );
    final period = _schedule.currentBudgetPeriod(DateTime.now());
    final dailyCents = period.totalDays > 0
        ? amountCents ~/ period.totalDays
        : amountCents;
    final labelText = switch (_schedule.type) {
      IncomeScheduleType.daily => 'Daily budget',
      IncomeScheduleType.weekly =>
        _schedule.days.length > 1 ? 'Budget per allowance' : 'Weekly budget',
      IncomeScheduleType.semiMonthly => 'Budget per cycle',
      IncomeScheduleType.monthly => 'Monthly budget',
    };

    return AlertDialog(
      title: const Text('Set overall budget'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BudgetSchedulePicker(
                schedule: _schedule,
                onChanged: (next) => setState(() => _schedule = next),
              ),
              const SizedBox(height: KeeprSpacing.md),
              TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (_) => setState(() {}),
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
                  labelText: labelText,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: KeeprSpacing.sm),
              Container(
                padding: const EdgeInsets.all(KeeprSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            _schedule.describe(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: KeeprSpacing.xs),
                        Text(
                          '${period.totalDays} ${period.totalDays == 1 ? 'day' : 'days'}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatDateRange(period)} • ${MoneyFormatter.format(dailyCents, widget.currency)}/day',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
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

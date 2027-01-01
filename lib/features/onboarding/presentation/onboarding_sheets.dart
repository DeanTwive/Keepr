import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/currency_info.dart';
import '../../../core/models/income_schedule.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/widgets/budget_schedule_picker.dart';
import '../../../core/widgets/keepr_widgets.dart';

/// Stage 3a — One-question skippable sheet: "What should we call you?"
///
/// Persists the user's optional nickname locally on-device in Drift.
Future<void> showOnboardingNameSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => const _OnboardingNameSheet(),
  );
}

class _OnboardingNameSheet extends ConsumerStatefulWidget {
  const _OnboardingNameSheet();

  @override
  ConsumerState<_OnboardingNameSheet> createState() =>
      _OnboardingNameSheetState();
}

class _OnboardingNameSheetState extends ConsumerState<_OnboardingNameSheet> {
  late final TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existingName = ref.read(profileStreamProvider).value?.name ?? '';
    _controller = TextEditingController(text: existingName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveName({required bool skip}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (!skip) {
        await ref
            .read(databaseProvider)
            .updateProfile(name: _controller.text.trim());
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          KeeprSpacing.xl,
          KeeprSpacing.xs,
          KeeprSpacing.xl,
          bottomInset + KeeprSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What should we call you?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: KeeprSpacing.xxs),
                  Expanded(
                    child: Text(
                      'Stored only on your device.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.lg),
              TextField(
                key: const Key('onboarding_name_input'),
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _saveName(skip: false),
                decoration: const InputDecoration(
                  hintText: 'Your first name or nickname',
                ),
              ),
              const SizedBox(height: KeeprSpacing.lg),
              FilledButton(
                key: const Key('onboarding_save_name_button'),
                onPressed: _isSaving ? null : () => _saveName(skip: false),
                child: const Text('Save name'),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              TextButton(
                key: const Key('onboarding_skip_name_button'),
                onPressed: _isSaving ? null : () => _saveName(skip: true),
                child: const Text('Skip for now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stage 3b — One-question skippable sheet: "Set your first budget"
///
/// Returns `true` if the user chose "Set my budget", or `false` if they chose
/// "Maybe later".
Future<bool> showOnboardingBudgetPromptSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => const _OnboardingBudgetPromptSheet(),
  );
  return result ?? false;
}

class _OnboardingBudgetPromptSheet extends StatelessWidget {
  const _OnboardingBudgetPromptSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          KeeprSpacing.xl,
          KeeprSpacing.xs,
          KeeprSpacing.xl,
          KeeprSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.positiveContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colors.positive,
                  ),
                ),
                const SizedBox(width: KeeprSpacing.sm),
                Expanded(
                  child: Text(
                    'Set your first budget',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.sm),
            Text(
              'Give your spending a comfortable ceiling so keepr. can show your live daily safe-to-spend room.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xl),
            FilledButton(
              key: const Key('onboarding_set_budget_cta'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Set my budget'),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            TextButton(
              key: const Key('onboarding_maybe_later_cta'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Maybe later'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stage 4 — Live-Preview First Budget Setup modal bottom sheet.
///
/// Displays real-time total days in period, date range, and calculated daily
/// safe-to-spend amount directly above the Save button before persisting to Drift.
Future<void> showOnboardingFirstBudgetSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => const _OnboardingFirstBudgetSheet(),
  );
}

class _OnboardingFirstBudgetSheet extends ConsumerStatefulWidget {
  const _OnboardingFirstBudgetSheet();

  @override
  ConsumerState<_OnboardingFirstBudgetSheet> createState() =>
      _OnboardingFirstBudgetSheetState();
}

class _OnboardingFirstBudgetSheetState
    extends ConsumerState<_OnboardingFirstBudgetSheet> {
  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _fullDate = DateFormat('MMM d, yyyy');

  late final TextEditingController _amountController;
  late CurrencyInfo _currency;
  late IncomeSchedule _schedule;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileStreamProvider).value;
    _currency = CurrencyCatalog.byCode(profile?.currencyCode ?? 'PHP');
    _schedule = IncomeSchedule.fromStorage(
      typeKey: profile?.incomeScheduleType,
      daysCsv: profile?.incomeScheduleDays,
      fallbackDay: profile?.paydayDayOfMonth ?? 1,
    );
    final existingCents = profile?.cycleBudgetCents ?? 0;
    _amountController = TextEditingController(
      text: existingCents > 0
          ? MoneyFormatter.toEditableString(existingCents, _currency)
          : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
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

  Future<void> _save({bool skipAmount = false}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final profile = ref.read(profileStreamProvider).value;
      final amountCents = skipAmount
          ? (profile?.cycleBudgetCents ?? 0)
          : MoneyFormatter.parseToMinorUnits(
              _amountController.text,
              _currency,
            );
      final primaryMonthDay =
          (_schedule.type == IncomeScheduleType.monthly ||
                  _schedule.type == IncomeScheduleType.semiMonthly) &&
              _schedule.days.isNotEmpty
          ? _schedule.days.first
          : (profile?.paydayDayOfMonth ?? 1);
      final primaryWeekDay =
          _schedule.type == IncomeScheduleType.weekly &&
              _schedule.days.isNotEmpty
          ? _schedule.days.first
          : (profile?.weekStartDay ?? DateTime.monday);

      await ref.read(databaseProvider).completeOnboarding(
            name: profile?.name ?? '',
            currencyCode: _currency.code,
            defaultCycle: _schedule.linkedBudgetCycle,
            cycleBudgetCents: amountCents,
            incomeScheduleType: _schedule.type.storageKey,
            incomeScheduleDays: _schedule.toDaysCsv(),
            paydayDayOfMonth: primaryMonthDay,
            weekStartDay: primaryWeekDay,
          );
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      _currency,
    );
    final period = _schedule.currentBudgetPeriod(DateTime.now());
    final dailyCents = period.totalDays > 0
        ? amountCents ~/ period.totalDays
        : amountCents;
    final dateRangeText = _formatDateRange(period);
    final daysLabel =
        '${period.totalDays} ${period.totalDays == 1 ? 'day' : 'days'}';
    final amountFieldLabel = switch (_schedule.type) {
      IncomeScheduleType.daily => 'Daily budget amount',
      IncomeScheduleType.weekly =>
        _schedule.days.length > 1
            ? 'Budget per allowance'
            : 'Weekly budget amount',
      IncomeScheduleType.semiMonthly => 'Budget per cycle',
      IncomeScheduleType.monthly => 'Monthly budget amount',
    };

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (MediaQuery.sizeOf(context).height * 0.88 - bottomInset)
                .clamp(320.0, 860.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    KeeprSpacing.xl,
                    KeeprSpacing.xs,
                    KeeprSpacing.xl,
                    KeeprSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header + Currency quick-picker chip
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Set your first budget',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: KeeprSpacing.xs),
                          ActionChip(
                            label: Text('${_currency.symbol} ${_currency.code}'),
                            onPressed: () async {
                              final picked = await showCurrencyPickerSheet(
                                context,
                                selectedCode: _currency.code,
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _currency = picked;
                                  if (!picked.supportsDecimals) {
                                    _amountController.text =
                                        _amountController.text.split('.').first;
                                  }
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: KeeprSpacing.md),

                      // Period & custom dates selector (Daily / Weekly / 2x/mo / Monthly)
                      BudgetSchedulePicker(
                        schedule: _schedule,
                        onChanged: (next) => setState(() => _schedule = next),
                      ),
                      const SizedBox(height: KeeprSpacing.md),

                      // Budget amount field with live thousands commas
                      TextField(
                        key: const Key('onboarding_budget_amount_input'),
                        controller: _amountController,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: _currency.supportsDecimals,
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) {
                          if (amountCents > 0) _save();
                        },
                        inputFormatters: [
                          ThousandsAmountInputFormatter(
                            allowDecimal: _currency.supportsDecimals,
                          ),
                        ],
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                        decoration: InputDecoration(
                          labelText: amountFieldLabel,
                          prefixText: '${_currency.symbol} ',
                          hintText: '0',
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.md),

                      // Live Preview Card right above Save
                      Container(
                        key: const Key('onboarding_budget_live_preview'),
                        padding: const EdgeInsets.all(KeeprSpacing.md),
                        decoration: BoxDecoration(
                          color: colors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(16),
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
                                    'Live preview • ${_schedule.describe()}',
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
                                  daysLabel,
                                  key: const Key('onboarding_preview_days'),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: KeeprSpacing.xs),
                            Text(
                              dateRangeText,
                              key: const Key('onboarding_preview_date_range'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: KeeprSpacing.sm),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                  child: Text(
                                    MoneyFormatter.format(
                                      dailyCents,
                                      _currency,
                                    ),
                                    key: const Key(
                                      'onboarding_preview_daily_amount',
                                    ),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: amountCents > 0
                                              ? colors.positive
                                              : colors.textMuted,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: KeeprSpacing.xxs),
                                Text(
                                  '/ day safe-to-spend',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Sticky bottom Save footer
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KeeprSpacing.xl,
                  KeeprSpacing.xs,
                  KeeprSpacing.xl,
                  KeeprSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('onboarding_save_budget_button'),
                      onPressed: (!_isSaving && amountCents > 0)
                          ? () => _save()
                          : null,
                      child: const Text('Save'),
                    ),
                    const SizedBox(height: KeeprSpacing.xxs),
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => _save(skipAmount: true),
                      child: const Text('Skip for now'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

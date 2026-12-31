import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/widgets/keepr_widgets.dart';

/// Calm, <10-second offline onboarding screen (zero sign-in required).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();

  CurrencyInfo _currency = CurrencyCatalog.byCode('PHP');
  BudgetCycle _selectedCycle = BudgetCycle.monthly;
  bool _isSaving = false;

  static const _featuredCodes = ['PHP', 'USD', 'EUR', 'GBP', 'JPY', 'SGD'];

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _submit({bool skipInputs = false}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final budgetCents = skipInputs
          ? 0
          : MoneyFormatter.parseToMinorUnits(
              _budgetController.text,
              _currency,
            );
      await ref.read(databaseProvider).completeOnboarding(
            name: skipInputs ? '' : _nameController.text.trim(),
            currencyCode: _currency.code,
            defaultCycle: _selectedCycle,
            cycleBudgetCents: budgetCents,
          );
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save setup locally: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: KeeprSpacing.xl,
                vertical: KeeprSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const KeeprLogo(size: 36),
                            const SizedBox(width: KeeprSpacing.xs),
                            Flexible(
                              child: Text(
                                'keepr',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.0,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: KeeprSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KeeprSpacing.sm,
                          vertical: KeeprSpacing.xxs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.positiveContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.offline_pin_rounded,
                              size: 16,
                              color: colors.positive,
                            ),
                            const SizedBox(width: KeeprSpacing.xxs),
                            Text(
                              '100% On-Device',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.positive,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: KeeprSpacing.xl),
                  Text(
                    'Keep room for what matters.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  Text(
                    'No accounts, no bank links, no guilt. Everything stays privately on your phone.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.textMuted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xxl),

                  // 1. Name (optional)
                  Text(
                    'What should we call you?',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Your first name (optional)',
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xl),

                  // 2. Currency
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Currency',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showCurrencyPickerSheet(
                            context,
                            selectedCode: _currency.code,
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _currency = picked;
                              if (!picked.supportsDecimals) {
                                _budgetController.text = _budgetController.text
                                    .split('.')
                                    .first;
                              }
                            });
                          }
                        },
                        child: Text('More (${CurrencyCatalog.supported.length})'),
                      ),
                    ],
                  ),
                  const SizedBox(height: KeeprSpacing.xxs),
                  Wrap(
                    spacing: KeeprSpacing.xs,
                    runSpacing: KeeprSpacing.xs,
                    children: [
                      for (final code in _featuredCodes)
                        _CurrencyChip(
                          currency: CurrencyCatalog.byCode(code),
                          selected: _currency.code == code,
                          onSelected: (picked) {
                            setState(() {
                              _currency = picked;
                              if (!picked.supportsDecimals) {
                                _budgetController.text = _budgetController.text
                                    .split('.')
                                    .first;
                              }
                            });
                          },
                        ),
                      if (!_featuredCodes.contains(_currency.code))
                        _CurrencyChip(
                          currency: _currency,
                          selected: true,
                          onSelected: (_) {},
                        ),
                    ],
                  ),
                  const SizedBox(height: KeeprSpacing.xl),

                  // 3. Default Budget Cycle
                  Text(
                    'Default rhythm',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<BudgetCycle>(
                      segments: const [
                        ButtonSegment(
                          value: BudgetCycle.daily,
                          label: Text('Daily'),
                        ),
                        ButtonSegment(
                          value: BudgetCycle.weekly,
                          label: Text('Weekly'),
                        ),
                        ButtonSegment(
                          value: BudgetCycle.monthly,
                          label: Text('Monthly'),
                        ),
                      ],
                      selected: {_selectedCycle},
                      onSelectionChanged: (selection) {
                        setState(() => _selectedCycle = selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xl),

                  // 4. Optional starting cycle budget
                  Text(
                    '${_selectedCycle.label} budget (optional)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  TextField(
                    controller: _budgetController,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: _currency.supportsDecimals,
                    ),
                    inputFormatters: [
                      ThousandsAmountInputFormatter(
                        allowDecimal: _currency.supportsDecimals,
                      ),
                    ],
                    decoration: InputDecoration(
                      prefixText: '${_currency.symbol} ',
                      hintText: _currency.supportsDecimals ? '0.00' : '0',
                      helperText:
                          'You can adjust this or set category limits anytime.',
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.xxl),

                  // Primary CTA
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSaving ? null : () => _submit(),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Start keeping'),
                    ),
                  ),
                  const SizedBox(height: KeeprSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => _submit(skipInputs: true),
                      child: const Text('Continue offline without setup'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({
    required this.currency,
    required this.selected,
    required this.onSelected,
  });

  final CurrencyInfo currency;
  final bool selected;
  final ValueChanged<CurrencyInfo> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('${currency.symbol} ${currency.code}'),
      selected: selected,
      onSelected: (_) => onSelected(currency),
    );
  }
}

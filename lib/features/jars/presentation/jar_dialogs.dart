import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';

/// Opens a sheet to set a Daily/Weekly/Monthly savings budget for a particular
/// Keep Jar (auto-reserved from Safe-to-Spend).
Future<void> showJarBudgetSheet(
  BuildContext context, {
  required List<KeepJar> jars,
  KeepJar? initialJar,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _JarBudgetSheet(jars: jars, initialJar: initialJar),
  );
}

/// Opens a friendly, clear bottom sheet to add money to (or withdraw from) a Keep Jar.
Future<void> showAddMoneyToJarSheet(
  BuildContext context, {
  required KeepJar jar,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddMoneyToJarSheet(jar: jar),
  );
}

/// Opens the create/edit Keep Jar bottom sheet.
Future<void> showJarEditorSheet(
  BuildContext context, {
  KeepJar? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _JarEditorSheet(existing: existing),
  );
}

class _JarBudgetSheet extends ConsumerStatefulWidget {
  const _JarBudgetSheet({
    required this.jars,
    this.initialJar,
  });

  final List<KeepJar> jars;
  final KeepJar? initialJar;

  @override
  ConsumerState<_JarBudgetSheet> createState() => _JarBudgetSheetState();
}

class _JarBudgetSheetState extends ConsumerState<_JarBudgetSheet> {
  final _budgetController = TextEditingController();
  late int _selectedJarId;
  late BudgetCycle _selectedCycle;
  bool _isSaving = false;

  KeepJar get _selectedJar {
    for (final j in widget.jars) {
      if (j.id == _selectedJarId) return j;
    }
    return widget.jars.first;
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialJar ?? widget.jars.first;
    _selectedJarId = initial.id;
    _selectedCycle = BudgetCycle.fromStorageKey(initial.budgetCycle);
    final currency = ref.read(currencyProvider);
    _budgetController.text = MoneyFormatter.toEditableString(
      initial.budgetLimitCents,
      currency,
    );
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _selectJar(KeepJar jar, CurrencyInfo currency) {
    setState(() {
      _selectedJarId = jar.id;
      _selectedCycle = BudgetCycle.fromStorageKey(jar.budgetCycle);
      _budgetController.text = MoneyFormatter.toEditableString(
        jar.budgetLimitCents,
        currency,
      );
    });
  }

  Future<void> _save(CurrencyInfo currency) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final cents = MoneyFormatter.parseToMinorUnits(
        _budgetController.text,
        currency,
      );
      await ref.read(databaseProvider).updateJarBudget(
            jarId: _selectedJar.id,
            budgetLimitCents: cents,
            budgetCycle: _selectedCycle,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      final msg = cents > 0
          ? 'Set ${MoneyFormatter.format(cents, currency)} / ${_selectedCycle.label.toLowerCase()} budget for ${_selectedJar.name}.'
          : 'Cleared budget for ${_selectedJar.name}.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    final jar = _selectedJar;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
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
              Text(
                'Set budget for a jar',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                'Reserve part of your budget automatically for a Keep Jar.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              if (widget.jars.length > 1) ...[
                Text(
                  'Choose jar',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xs),
                Wrap(
                  spacing: KeeprSpacing.xs,
                  runSpacing: KeeprSpacing.xs,
                  children: [
                    for (final item in widget.jars)
                      ChoiceChip(
                        avatar: Icon(
                          CategoryCatalog.iconFor(item.iconKey),
                          size: 16,
                        ),
                        label: Text(item.name),
                        selected: item.id == jar.id,
                        onSelected: (_) => _selectJar(item, currency),
                      ),
                  ],
                ),
                const SizedBox(height: KeeprSpacing.md),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(KeeprSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CategoryCatalog.iconFor(jar.iconKey),
                        color: CategoryCatalog.colorFor(
                          jar.colorKey,
                          theme.brightness,
                        ),
                      ),
                      const SizedBox(width: KeeprSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              jar.name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Goal: ${MoneyFormatter.format(jar.savedCents, currency, hideBalance: hideBalances)} of ${MoneyFormatter.format(jar.targetCents, currency, hideBalance: hideBalances)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: KeeprSpacing.md),
              ],

              Text(
                'Budget cycle',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              SegmentedButton<BudgetCycle>(
                showSelectedIcon: false,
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
                onSelectionChanged: (s) =>
                    setState(() => _selectedCycle = s.first),
              ),
              const SizedBox(height: KeeprSpacing.md),

              TextField(
                controller: _budgetController,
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
                  labelText: '${_selectedCycle.label} budget for ${jar.name}',
                  prefixText: '${currency.symbol} ',
                  hintText: currency.supportsDecimals ? '0.00' : '0',
                  helperText: 'Set to 0 to remove the reserved jar budget.',
                ),
              ),
              const SizedBox(height: KeeprSpacing.lg),

              FilledButton(
                onPressed: _isSaving ? null : () => _save(currency),
                child: Text('Save budget for ${jar.name}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMoneyToJarSheet extends ConsumerStatefulWidget {
  const _AddMoneyToJarSheet({required this.jar});

  final KeepJar jar;

  @override
  ConsumerState<_AddMoneyToJarSheet> createState() =>
      _AddMoneyToJarSheetState();
}

class _AddMoneyToJarSheetState extends ConsumerState<_AddMoneyToJarSheet> {
  final _amountController = TextEditingController();
  bool _isWithdraw = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  List<int> _quickPresetMinorUnits(CurrencyInfo currency) {
    if (!currency.supportsDecimals) {
      // Whole-unit currencies like JPY, KRW, VND, IDR
      return const [500, 1000, 5000, 10000];
    }
    return const [5000, 10000, 50000, 100000]; // 50, 100, 500, 1000
  }

  Future<void> _submit(CurrencyInfo currency) async {
    if (_isSaving) return;
    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );
    if (amountCents <= 0) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(databaseProvider).addToJar(
            jarId: widget.jar.id,
            deltaCents: _isWithdraw ? -amountCents : amountCents,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      final formatted = MoneyFormatter.format(amountCents, currency);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isWithdraw
                ? 'Took $formatted out of ${widget.jar.name}.'
                : 'Added $formatted to ${widget.jar.name}!',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    final remainingToGoal = (widget.jar.targetCents - widget.jar.savedCents)
        .clamp(0, widget.jar.targetCents);
    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );
    final canSubmit = amountCents > 0 && !_isSaving;
    final presets = _quickPresetMinorUnits(currency);

    final ctaLabel = amountCents <= 0
        ? 'Enter or tap an amount above'
        : _isWithdraw
        ? 'Take out ${MoneyFormatter.format(amountCents, currency)}'
        : 'Add ${MoneyFormatter.format(amountCents, currency)} to ${widget.jar.name}';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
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
              Text(
                _isWithdraw
                    ? 'Take money out of ${widget.jar.name}'
                    : 'Add money to ${widget.jar.name}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                remainingToGoal > 0
                    ? 'Currently saved: ${MoneyFormatter.format(widget.jar.savedCents, currency, hideBalance: hideBalances)} • ${MoneyFormatter.format(remainingToGoal, currency, hideBalance: hideBalances)} left to reach goal'
                    : 'Currently saved: ${MoneyFormatter.format(widget.jar.savedCents, currency, hideBalance: hideBalances)} • Goal reached!',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.add_rounded, size: 18),
                    label: Text('Add money'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.remove_rounded, size: 18),
                    label: Text('Take out'),
                  ),
                ],
                selected: {_isWithdraw},
                onSelectionChanged: (s) =>
                    setState(() => _isWithdraw = s.first),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // 1-tap quick preset chips
              Text(
                'Quick amounts',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Wrap(
                spacing: KeeprSpacing.xs,
                runSpacing: KeeprSpacing.xs,
                children: [
                  for (final preset in presets)
                    ActionChip(
                      label: Text(
                        '+${MoneyFormatter.format(preset, currency)}',
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        final current = MoneyFormatter.parseToMinorUnits(
                          _amountController.text,
                          currency,
                        );
                        final updated = current + preset;
                        setState(() {
                          _amountController.text =
                              MoneyFormatter.toEditableString(
                                updated,
                                currency,
                              );
                        });
                      },
                    ),
                  if (!_isWithdraw && remainingToGoal > 0)
                    ActionChip(
                      label: Text(
                        'Finish goal (${MoneyFormatter.format(remainingToGoal, currency, hideBalance: hideBalances)})',
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _amountController.text =
                              MoneyFormatter.toEditableString(
                                remainingToGoal,
                                currency,
                              );
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.md),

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
                  labelText: 'Amount',
                  prefixText: '${currency.symbol} ',
                  hintText: currency.supportsDecimals ? '0.00' : '0',
                  suffixIcon: _amountController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear',
                          onPressed: () =>
                              setState(() => _amountController.clear()),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: KeeprSpacing.lg),

              FilledButton(
                onPressed: canSubmit ? () => _submit(currency) : null,
                child: Text(
                  ctaLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JarEditorSheet extends ConsumerStatefulWidget {
  const _JarEditorSheet({this.existing});

  final KeepJar? existing;

  @override
  ConsumerState<_JarEditorSheet> createState() => _JarEditorSheetState();
}

class _JarEditorSheetState extends ConsumerState<_JarEditorSheet> {
  static final DateFormat _dateFormat = DateFormat('MMM d, yyyy');

  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _savedController = TextEditingController();

  late String _iconKey;
  late String _colorKey;
  DateTime? _targetDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final currency = ref.read(currencyProvider);
    if (existing != null) {
      _nameController.text = existing.name;
      _targetController.text = MoneyFormatter.toEditableString(
        existing.targetCents,
        currency,
      );
      _savedController.text = MoneyFormatter.toEditableString(
        existing.savedCents,
        currency,
      );
      _iconKey = existing.iconKey;
      _colorKey = existing.colorKey;
      _targetDate = existing.targetDate;
    } else {
      _iconKey = 'savings';
      _colorKey = 'sage';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _savedController.dispose();
    super.dispose();
  }

  Future<void> _save(CurrencyInfo currency) async {
    final name = _nameController.text.trim();
    final targetCents = MoneyFormatter.parseToMinorUnits(
      _targetController.text,
      currency,
    );
    if (name.isEmpty || targetCents <= 0 || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final savedCents = MoneyFormatter.parseToMinorUnits(
        _savedController.text,
        currency,
      );
      final db = ref.read(databaseProvider);
      if (_isEditing) {
        await db.updateJar(
          id: widget.existing!.id,
          name: name,
          targetCents: targetCents,
          savedCents: savedCents,
          iconKey: _iconKey,
          colorKey: _colorKey,
          targetDate: _targetDate,
        );
      } else {
        await db.createJar(
          name: name,
          targetCents: targetCents,
          savedCents: savedCents,
          iconKey: _iconKey,
          colorKey: _colorKey,
          targetDate: _targetDate,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteJar() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(databaseProvider).deleteJar(existing.id);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final currency = ref.watch(currencyProvider);
    final brightness = theme.brightness;

    const jarIcons = [
      'savings',
      'shield',
      'travel',
      'home',
      'gift',
      'education',
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KeeprSpacing.xl,
            0,
            KeeprSpacing.xl,
            KeeprSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    _isEditing ? 'Edit Keep Jar' : 'New Keep Jar',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete Keep Jar',
                      onPressed: _isSaving ? null : _deleteJar,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.softAlert,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.md),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Jar name',
                  hintText: 'e.g. Emergency cushion, For London',
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              TextField(
                controller: _targetController,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.supportsDecimals,
                ),
                inputFormatters: [
                  ThousandsAmountInputFormatter(
                    allowDecimal: currency.supportsDecimals,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Goal amount',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              TextField(
                controller: _savedController,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.supportsDecimals,
                ),
                inputFormatters: [
                  ThousandsAmountInputFormatter(
                    allowDecimal: currency.supportsDecimals,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Already saved (optional)',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Target date (optional)'),
                subtitle: Text(
                  _targetDate == null
                      ? 'Set a date to see your daily saving pace'
                      : _dateFormat.format(_targetDate!),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_targetDate != null)
                      IconButton(
                        onPressed: () => setState(() => _targetDate = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    FilledButton.tonal(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              _targetDate ?? now.add(const Duration(days: 60)),
                          firstDate: now,
                          lastDate: DateTime(now.year + 15),
                        );
                        if (picked != null && mounted) {
                          setState(() => _targetDate = picked);
                        }
                      },
                      child: const Text('Pick date'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: KeeprSpacing.sm),
              Wrap(
                spacing: KeeprSpacing.xs,
                children: [
                  for (final key in jarIcons)
                    ChoiceChip(
                      label: Icon(CategoryCatalog.iconFor(key), size: 18),
                      selected: _iconKey == key,
                      onSelected: (_) => setState(() => _iconKey = key),
                    ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.sm),
              Wrap(
                spacing: KeeprSpacing.sm,
                children: [
                  for (final key in CategoryCatalog.colorKeys)
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _colorKey = key),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: CategoryCatalog.colorFor(key, brightness),
                          shape: BoxShape.circle,
                          border: _colorKey == key
                              ? Border.all(
                                  color: theme.colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.lg),
              FilledButton(
                onPressed: _isSaving ? null : () => _save(currency),
                child: Text(_isEditing ? 'Save Keep Jar' : 'Create Keep Jar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

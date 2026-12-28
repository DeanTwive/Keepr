import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';

/// Opens a sheet showing a Keep Jar's full deposit/reduction history with 1-tap
/// Add money, Reduce (with reason), and Edit actions.
Future<void> showJarHistorySheet(
  BuildContext context, {
  required KeepJar jar,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _JarHistorySheet(jarId: jar.id, initialJar: jar),
  );
}

/// Opens a bottom sheet to add money to or reduce (with a reason) a Keep Jar.
Future<void> showAddMoneyToJarSheet(
  BuildContext context, {
  required KeepJar jar,
  bool initialReduce = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddMoneyToJarSheet(
      jar: jar,
      initialReduce: initialReduce,
    ),
  );
}

/// Opens the create/edit Keep Jar bottom sheet (goal amount & target date are optional).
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

class _JarHistorySheet extends ConsumerWidget {
  const _JarHistorySheet({
    required this.jarId,
    required this.initialJar,
  });

  static final DateFormat _entryDate = DateFormat('MMM d, yyyy • h:mm a');

  final int jarId;
  final KeepJar initialJar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    final jars = ref.watch(jarsStreamProvider).value;
    KeepJar jar = initialJar;
    if (jars != null) {
      for (final item in jars) {
        if (item.id == jarId) {
          jar = item;
          break;
        }
      }
    }

    final entriesAsync = ref.watch(jarEntriesProvider(jarId));
    final accent = CategoryCatalog.colorFor(jar.colorKey, brightness);
    final hasTarget = jar.targetCents > 0;

    return SafeArea(
      top: false,
      child: Padding(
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
                CircleAvatar(
                  radius: 22,
                  backgroundColor: CategoryCatalog.containerColorFor(
                    jar.colorKey,
                    brightness,
                  ),
                  child: Icon(
                    CategoryCatalog.iconFor(jar.iconKey),
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: KeeprSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jar.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        hasTarget
                            ? '${MoneyFormatter.format(jar.savedCents, currency, hideBalance: hideBalances)} saved of ${MoneyFormatter.format(jar.targetCents, currency, hideBalance: hideBalances)}'
                            : '${MoneyFormatter.format(jar.savedCents, currency, hideBalance: hideBalances)} saved • Open jar',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit jar',
                  onPressed: () {
                    Navigator.of(context).pop();
                    showJarEditorSheet(context, existing: jar);
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Quick Add / Reduce action row
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => showAddMoneyToJarSheet(
                      context,
                      jar: jar,
                      initialReduce: false,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add money'),
                  ),
                ),
                const SizedBox(width: KeeprSpacing.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: jar.savedCents > 0
                        ? () => showAddMoneyToJarSheet(
                            context,
                            jar: jar,
                            initialReduce: true,
                          )
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    label: const Text('Reduce'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.lg),

            Text(
              'History',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),

            entriesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(KeeprSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(KeeprSpacing.md),
                child: Text('Could not load history: $err'),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(KeeprSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'No history yet. Tap "Add money" above whenever you save into ${jar.name}.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: colors.borderSubtle),
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      final isAdd = entry.deltaCents > 0;
                      final reasonText = entry.reason.trim().isNotEmpty
                          ? entry.reason.trim()
                          : (isAdd ? 'Added to jar' : 'Reduced from jar');

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: isAdd
                              ? colors.positiveContainer
                              : colors.softAlertContainer,
                          child: Icon(
                            isAdd ? Icons.add_rounded : Icons.remove_rounded,
                            size: 18,
                            color: isAdd ? colors.positive : colors.softAlert,
                          ),
                        ),
                        title: Text(
                          reasonText,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          _entryDate.format(entry.occurredAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        trailing: Text(
                          MoneyFormatter.format(
                            entry.deltaCents,
                            currency,
                            hideBalance: hideBalances,
                            showPlusSign: isAdd,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isAdd ? colors.positive : colors.softAlert,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AddMoneyToJarSheet extends ConsumerStatefulWidget {
  const _AddMoneyToJarSheet({
    required this.jar,
    this.initialReduce = false,
  });

  final KeepJar jar;
  final bool initialReduce;

  @override
  ConsumerState<_AddMoneyToJarSheet> createState() =>
      _AddMoneyToJarSheetState();
}

class _AddMoneyToJarSheetState extends ConsumerState<_AddMoneyToJarSheet> {
  static const _reduceReasonPresets = [
    'Emergency',
    'Unexpected bill',
    'Medical',
    'Used for goal',
    'Moved to budget',
  ];

  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();
  late bool _isReduce;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isReduce = widget.initialReduce;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  List<int> _quickPresetMinorUnits(CurrencyInfo currency) {
    if (!currency.supportsDecimals) {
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

    final reason = _reasonController.text.trim();
    if (_isReduce && reason.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(databaseProvider).addToJar(
            jarId: widget.jar.id,
            deltaCents: _isReduce ? -amountCents : amountCents,
            reason: reason,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      final formatted = MoneyFormatter.format(amountCents, currency);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isReduce
                ? 'Reduced $formatted from ${widget.jar.name} ($reason).'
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

    final hasTarget = widget.jar.targetCents > 0;
    final remainingToGoal = hasTarget
        ? (widget.jar.targetCents - widget.jar.savedCents).clamp(
            0,
            widget.jar.targetCents,
          )
        : 0;
    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );
    final hasReason = _reasonController.text.trim().isNotEmpty;
    final canSubmit =
        amountCents > 0 && (!_isReduce || hasReason) && !_isSaving;
    final presets = _quickPresetMinorUnits(currency);

    final ctaLabel = amountCents <= 0
        ? 'Enter or tap an amount above'
        : _isReduce && !hasReason
        ? 'Add a short reason to reduce'
        : _isReduce
        ? 'Reduce ${MoneyFormatter.format(amountCents, currency)} from ${widget.jar.name}'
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
                _isReduce
                    ? 'Reduce ${widget.jar.name}'
                    : 'Add money to ${widget.jar.name}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                hasTarget
                    ? (remainingToGoal > 0
                          ? 'Currently saved: ${MoneyFormatter.format(widget.jar.savedCents, currency, hideBalance: hideBalances)} • ${MoneyFormatter.format(remainingToGoal, currency, hideBalance: hideBalances)} left to goal'
                          : 'Currently saved: ${MoneyFormatter.format(widget.jar.savedCents, currency, hideBalance: hideBalances)} • Goal reached!')
                    : 'Currently saved: ${MoneyFormatter.format(widget.jar.savedCents, currency, hideBalance: hideBalances)}',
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
                    label: Text('Reduce'),
                  ),
                ],
                selected: {_isReduce},
                onSelectionChanged: (s) =>
                    setState(() => _isReduce = s.first),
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
                  if (!_isReduce && hasTarget && remainingToGoal > 0)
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
              const SizedBox(height: KeeprSpacing.md),

              // Reason textbox (required when reducing; optional note when adding)
              if (_isReduce) ...[
                Text(
                  'Why are you reducing this jar?',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xs),
                Wrap(
                  spacing: KeeprSpacing.xs,
                  runSpacing: KeeprSpacing.xs,
                  children: [
                    for (final preset in _reduceReasonPresets)
                      ChoiceChip(
                        label: Text(preset),
                        selected: _reasonController.text.trim() == preset,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _reasonController.text = preset);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: KeeprSpacing.xs),
                TextField(
                  controller: _reasonController,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Reason (required)',
                    hintText: 'e.g. Emergency, medical, unexpected bill',
                    helperText:
                        'Saved in your jar history so you always remember why.',
                    isDense: true,
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _reasonController,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. Payday savings, extra cash',
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: KeeprSpacing.lg),

              FilledButton(
                style: _isReduce
                    ? FilledButton.styleFrom(
                        backgroundColor: colors.softAlert,
                      )
                    : null,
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
    if (name.isEmpty || _isSaving) return;

    final targetCents = MoneyFormatter.parseToMinorUnits(
      _targetController.text,
      currency,
    );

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
                onChanged: (_) => setState(() {}),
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
                  labelText: 'Goal amount (optional)',
                  prefixText: '${currency.symbol} ',
                  helperText: 'Leave blank for an open-ended savings jar.',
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
                      ? 'Optional — set to see a daily saving pace'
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
                onPressed: _isSaving || _nameController.text.trim().isEmpty
                    ? null
                    : () => _save(currency),
                child: Text(_isEditing ? 'Save Keep Jar' : 'Create Keep Jar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

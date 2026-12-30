import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/jar_photo_storage.dart';
import 'jar_cover_image.dart';
import 'milestone_celebration_dialog.dart';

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
///
/// If the deposit crosses a new milestone (25/50/75/100%), shows the subtle
/// celebratory feedback dialog on the parent [context] after closing the sheet.
Future<void> showAddMoneyToJarSheet(
  BuildContext context, {
  required KeepJar jar,
  bool initialReduce = false,
}) async {
  final result = await showModalBottomSheet<_JarSheetSubmission>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddMoneyToJarSheet(
      jar: jar,
      initialReduce: initialReduce,
    ),
  );
  if (result == null || !context.mounted) return;

  final container = ProviderScope.containerOf(context, listen: false);
  final currency = container.read(currencyProvider);
  final hideBalances = container.read(hideBalancesProvider);

  final formatted = MoneyFormatter.format(
    result.requestedAmountCents,
    currency,
    hideBalance: hideBalances,
  );
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        result.isReduce
            ? 'Reduced $formatted from ${result.depositResult.jar.name} (${result.reason}).'
            : 'Added $formatted to ${result.depositResult.jar.name}!',
      ),
    ),
  );

  final milestone = result.depositResult.newlyCelebratedMilestone;
  if (milestone != null && context.mounted) {
    await showJarMilestoneCelebration(
      context,
      jar: result.depositResult.jar,
      milestonePercent: milestone,
      currency: currency,
      hideBalances: hideBalances,
    );
  }
}

class _JarSheetSubmission {
  const _JarSheetSubmission({
    required this.depositResult,
    required this.requestedAmountCents,
    required this.isReduce,
    required this.reason,
  });

  final JarDepositResult depositResult;
  final int requestedAmountCents;
  final bool isReduce;
  final String reason;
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
    final containerColor = CategoryCatalog.containerColorFor(
      jar.colorKey,
      brightness,
    );
    final hasTarget = jar.targetCents > 0;
    final hasPhoto = jar.photoPath != null && jar.photoPath!.trim().isNotEmpty;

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
            if (hasPhoto) ...[
              JarCoverImage(
                photoPath: jar.photoPath,
                height: 140,
                fallbackIcon: CategoryCatalog.iconFor(jar.iconKey),
                accent: accent,
                containerColor: containerColor,
                borderRadius: BorderRadius.circular(18),
                collapseWhenMissing: true,
              ),
              const SizedBox(height: KeeprSpacing.md),
            ],
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: containerColor,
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
                if (JarPhotoStorage.isSupported)
                  IconButton(
                    tooltip: 'Change goal photo',
                    onPressed: () async {
                      final picked =
                          await JarPhotoStorage.pickAndPersistJarPhoto();
                      if (picked == null) return;
                      final oldPath = jar.photoPath;
                      await ref.read(databaseProvider).updateJar(
                            id: jar.id,
                            name: jar.name,
                            targetCents: jar.targetCents,
                            savedCents: jar.savedCents,
                            iconKey: jar.iconKey,
                            colorKey: jar.colorKey,
                            photoPath: picked,
                            updatePhotoPath: true,
                            targetDate: jar.targetDate,
                          );
                      if (oldPath != null && oldPath != picked) {
                        await JarPhotoStorage.deletePhoto(oldPath);
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined, size: 20),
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
      final result = await ref.read(databaseProvider).addToJar(
            jarId: widget.jar.id,
            deltaCents: _isReduce ? -amountCents : amountCents,
            reason: reason,
          );
      if (!mounted) return;
      Navigator.of(context).pop(
        result == null
            ? null
            : _JarSheetSubmission(
                depositResult: result,
                requestedAmountCents: amountCents,
                isReduce: _isReduce,
                reason: reason,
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
  String? _photoPath;
  String? _initialPhotoPath;
  final List<String> _pickedTempPaths = [];
  bool _savedSuccessfully = false;
  bool _isPickingPhoto = false;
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
      _photoPath = existing.photoPath;
      _initialPhotoPath = existing.photoPath;
      _targetDate = existing.targetDate;
    } else {
      _iconKey = 'savings';
      _colorKey = 'sage';
    }
  }

  @override
  void dispose() {
    if (!_savedSuccessfully) {
      for (final path in _pickedTempPaths) {
        JarPhotoStorage.deletePhoto(path);
      }
    }
    _nameController.dispose();
    _targetController.dispose();
    _savedController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isPickingPhoto || !JarPhotoStorage.isSupported) return;
    setState(() => _isPickingPhoto = true);
    try {
      final relativePath = await JarPhotoStorage.pickAndPersistJarPhoto();
      if (relativePath == null || !mounted) return;
      _pickedTempPaths.add(relativePath);
      setState(() => _photoPath = relativePath);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Could not open photo library. You can try again anytime.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  void _removePhoto() {
    setState(() => _photoPath = null);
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
          photoPath: _photoPath,
          updatePhotoPath: true,
          targetDate: _targetDate,
        );
      } else {
        await db.createJar(
          name: name,
          targetCents: targetCents,
          savedCents: savedCents,
          iconKey: _iconKey,
          colorKey: _colorKey,
          photoPath: _photoPath,
          targetDate: _targetDate,
        );
      }
      _savedSuccessfully = true;
      // Clean up replaced initial photo and any intermediate picks not saved.
      if (_initialPhotoPath != null && _initialPhotoPath != _photoPath) {
        await JarPhotoStorage.deletePhoto(_initialPhotoPath);
      }
      for (final path in _pickedTempPaths) {
        if (path != _photoPath) {
          await JarPhotoStorage.deletePhoto(path);
        }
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
      await JarPhotoStorage.deletePhoto(existing.photoPath);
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
              if (JarPhotoStorage.isSupported) ...[
                Text(
                  'Goal photo (optional)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xs),
                if (_photoPath != null && _photoPath!.trim().isNotEmpty) ...[
                  JarCoverImage(
                    photoPath: _photoPath,
                    height: 128,
                    fallbackIcon: CategoryCatalog.iconFor(_iconKey),
                    accent: CategoryCatalog.colorFor(_colorKey, brightness),
                    containerColor: CategoryCatalog.containerColorFor(
                      _colorKey,
                      brightness,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  const SizedBox(height: KeeprSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPickingPhoto ? null : _pickPhoto,
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('Change photo'),
                        ),
                      ),
                      const SizedBox(width: KeeprSpacing.xs),
                      TextButton.icon(
                        onPressed: _isPickingPhoto ? null : _removePhoto,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: colors.softAlert,
                        ),
                        label: Text(
                          'Remove',
                          style: TextStyle(color: colors.softAlert),
                        ),
                      ),
                    ],
                  ),
                ] else
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _isPickingPhoto ? null : _pickPhoto,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.md,
                        vertical: KeeprSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: _isPickingPhoto
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                          ),
                          const SizedBox(width: KeeprSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add a goal photo from gallery',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Saved privately on your device',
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
                  ),
                const SizedBox(height: KeeprSpacing.md),
              ],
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

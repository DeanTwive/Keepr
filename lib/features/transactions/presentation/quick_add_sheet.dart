import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../jars/presentation/jar_dialogs.dart';

/// Opens the fast Quick Add / Edit sheet using the device's native keyboard.
///
/// Places Keep Jars ("Save money" / jar names) first in the category picker so
/// users can either log a spend or add money to a jar from one place.
Future<void> showQuickAddSheet(
  BuildContext context, {
  TransactionWithCategory? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickAddSheet(existing: existing),
  );
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({super.key, this.existing});

  final TransactionWithCategory? existing;

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  static final DateFormat _dateLabel = DateFormat('MMM d, yyyy');

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  Timer? _recallDebounce;

  int? _selectedCategoryId;
  int? _selectedJarId;
  bool _userManuallyPicked = false;
  bool _autoRecalled = false;
  late DateTime _occurredAt;
  bool _isSaving = false;
  List<NoteRecallSuggestion> _recentNotes = const [];

  bool get _isEditing => widget.existing != null;
  bool get _isJarSelected => !_isEditing && _selectedJarId != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final currency = ref.read(currencyProvider);
      _amountController.text = MoneyFormatter.toEditableString(
        existing.transaction.amountCents,
        currency,
      );
      _selectedCategoryId = existing.transaction.categoryId;
      _userManuallyPicked = true;
      _noteController.text = existing.transaction.note;
      _occurredAt = existing.transaction.occurredAt;
    } else {
      _occurredAt = DateTime.now();
    }
    _loadRecentNotes();
  }

  @override
  void dispose() {
    _recallDebounce?.cancel();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentNotes() async {
    final suggestions = await ref
        .read(databaseProvider)
        .getRecentNoteSuggestions(limit: 6);
    if (!mounted) return;
    setState(() => _recentNotes = suggestions);
  }

  void _onNoteChanged(String value) {
    if (_userManuallyPicked || _isJarSelected) return;
    _recallDebounce?.cancel();
    _recallDebounce = Timer(const Duration(milliseconds: 220), () async {
      final recalledId = await ref
          .read(databaseProvider)
          .recallCategoryForNote(value);
      if (!mounted || recalledId == null || _userManuallyPicked) return;
      setState(() {
        _selectedCategoryId = recalledId;
        _selectedJarId = null;
        _autoRecalled = true;
      });
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(now.year - 5),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _occurredAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  String _friendlyDateLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(
      _occurredAt.year,
      _occurredAt.month,
      _occurredAt.day,
    );
    final diff = today.difference(selectedDay).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return _dateLabel.format(selectedDay);
  }

  Future<void> _save(
    List<Category> categories,
    List<KeepJar> jars,
    CurrencyInfo currency,
  ) async {
    if (_isSaving) return;
    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );
    if (amountCents <= 0) return;

    if (_isJarSelected) {
      final jarId = _selectedJarId!;
      KeepJar? targetJar;
      for (final j in jars) {
        if (j.id == jarId) {
          targetJar = j;
          break;
        }
      }
      if (targetJar == null) return;

      setState(() => _isSaving = true);
      try {
        await ref.read(databaseProvider).addToJar(
              jarId: jarId,
              deltaCents: amountCents,
            );
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added ${MoneyFormatter.format(amountCents, currency)} to ${targetJar.name}!',
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    final categoryId =
        _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);
    if (categoryId == null) return;

    setState(() => _isSaving = true);
    try {
      final db = ref.read(databaseProvider);
      if (_isEditing) {
        await db.updateTransaction(
          id: widget.existing!.transaction.id,
          categoryId: categoryId,
          amountCents: amountCents,
          occurredAt: _occurredAt,
          note: _noteController.text,
        );
      } else {
        await db.addTransaction(
          categoryId: categoryId,
          amountCents: amountCents,
          occurredAt: _occurredAt,
          note: _noteController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(databaseProvider)
          .deleteTransaction(existing.transaction.id);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final currency = ref.watch(currencyProvider);
    final activeCycle = ref.watch(activeCycleProvider);
    final categories = ref.watch(activeCategoriesProvider).value ?? const [];
    final jars = ref.watch(jarsStreamProvider).value ?? const [];
    final snapshot = ref.watch(dashboardSnapshotProvider).value;

    KeepJar? selectedJar;
    if (_isJarSelected) {
      for (final j in jars) {
        if (j.id == _selectedJarId) {
          selectedJar = j;
          break;
        }
      }
    }

    final effectiveCategoryId = _isJarSelected
        ? null
        : (_selectedCategoryId ??
              (categories.isNotEmpty ? categories.first.id : null));
    Category? selectedCategory;
    for (final cat in categories) {
      if (cat.id == effectiveCategoryId) {
        selectedCategory = cat;
        break;
      }
    }

    final amountCents = MoneyFormatter.parseToMinorUnits(
      _amountController.text,
      currency,
    );
    final canSave =
        amountCents > 0 &&
        (_isJarSelected
            ? selectedJar != null
            : effectiveCategoryId != null) &&
        !_isSaving;

    // Live budget impact warning while typing a spend.
    CategoryProgressItem? selectedProgress;
    if (snapshot != null && effectiveCategoryId != null && !_isJarSelected) {
      for (final item in snapshot.allCategoryProgress) {
        if (item.category.id == effectiveCategoryId) {
          selectedProgress = item;
          break;
        }
      }
    }
    final existingOffset = _isEditing
        ? widget.existing!.transaction.amountCents
        : 0;
    final netAddedCents = amountCents - existingOffset;
    final PurchaseCheckResult? liveImpact =
        (!_isJarSelected && snapshot != null && netAddedCents > 0)
        ? CycleCalculator.evaluatePurchase(
            summary: snapshot.summary,
            amountCents: netAddedCents,
            categoryLimitCents: selectedProgress?.scaledLimitCents,
            categorySpentCents: selectedProgress?.spentCents,
            isCategoryRecurring: selectedProgress?.category.isRecurring ?? false,
          )
        : null;
    final showLiveWarning =
        liveImpact != null &&
        (liveImpact.verdict == PurchaseVerdict.overBudget ||
            liveImpact.exceedsCategoryLimit);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final saveLabel = amountCents <= 0
        ? 'Enter an amount above'
        : _isJarSelected && selectedJar != null
        ? 'Save ${MoneyFormatter.format(amountCents, currency)} to ${selectedJar.name}'
        : _isEditing
        ? 'Update ${MoneyFormatter.format(amountCents, currency)}'
        : selectedCategory != null
        ? 'Save ${MoneyFormatter.format(amountCents, currency)} • ${selectedCategory.name}'
        : 'Save ${MoneyFormatter.format(amountCents, currency)}';

    // Build unified horizontal picker items: Keep Jars FIRST, then spending categories.
    final pickerTiles = <Widget>[];
    if (!_isEditing) {
      if (jars.isEmpty) {
        pickerTiles.add(
          _QuickPickTile(
            icon: Icons.savings_rounded,
            label: 'Save to Jar',
            badge: 'New',
            color: colors.positive,
            selected: false,
            onTap: () async {
              HapticFeedback.selectionClick();
              await showJarEditorSheet(context);
            },
          ),
        );
      } else {
        for (final jar in jars) {
          final jarColor = CategoryCatalog.colorFor(jar.colorKey, brightness);
          pickerTiles.add(
            _QuickPickTile(
              icon: CategoryCatalog.iconFor(jar.iconKey),
              label: jar.name,
              badge: 'Jar',
              color: jarColor,
              selected: _selectedJarId == jar.id,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedJarId = jar.id;
                  _userManuallyPicked = true;
                  _autoRecalled = false;
                });
              },
            ),
          );
        }
      }
    }

    for (final cat in categories) {
      final catColor = CategoryCatalog.colorFor(cat.colorKey, brightness);
      pickerTiles.add(
        _QuickPickTile(
          icon: CategoryCatalog.iconFor(cat.iconKey),
          label: cat.name,
          color: catColor,
          selected: !_isJarSelected && cat.id == effectiveCategoryId,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _selectedJarId = null;
              _selectedCategoryId = cat.id;
              _userManuallyPicked = true;
              _autoRecalled = false;
            });
          },
        ),
      );
    }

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
              // Header row: title + date pill + delete (if editing)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing
                          ? 'Edit spend'
                          : _isJarSelected
                          ? 'Save to Jar'
                          : 'Add spend or save',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  if (!_isJarSelected)
                    ActionChip(
                      avatar: const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                      ),
                      label: Text(_friendlyDateLabel()),
                      onPressed: _pickDate,
                    ),
                  if (_isEditing) ...[
                    const SizedBox(width: KeeprSpacing.xxs),
                    IconButton(
                      tooltip: 'Delete spend',
                      onPressed: _isSaving ? null : _deleteExisting,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.softAlert,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Native-keyboard amount TextField with live thousands commas
              TextField(
                controller: _amountController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.supportsDecimals,
                ),
                textInputAction: _isJarSelected
                    ? TextInputAction.done
                    : TextInputAction.next,
                onSubmitted: (_) {
                  if (canSave) _save(categories, jars, currency);
                },
                inputFormatters: [
                  ThousandsAmountInputFormatter(
                    allowDecimal: currency.supportsDecimals,
                  ),
                ],
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
                decoration: InputDecoration(
                  labelText: _isJarSelected
                      ? 'Amount to save'
                      : 'How much did you spend?',
                  prefixText: '${currency.symbol} ',
                  hintText: currency.supportsDecimals ? '0.00' : '0',
                  suffixIcon: _amountController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear amount',
                          onPressed: () =>
                              setState(() => _amountController.clear()),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        )
                      : null,
                ),
              ),

              if (showLiveWarning) ...[
                const SizedBox(height: KeeprSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KeeprSpacing.sm,
                    vertical: KeeprSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.softAlertContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.softAlert.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: colors.softAlert,
                      ),
                      const SizedBox(width: KeeprSpacing.xs),
                      Expanded(
                        child: Text(
                          liveImpact.verdict == PurchaseVerdict.overBudget
                              ? 'Over ${activeCycle.label.toLowerCase()} budget by ${MoneyFormatter.format(liveImpact.overBudgetByCents, currency)}'
                              : 'Over ${selectedCategory?.name ?? 'category'} limit by ${MoneyFormatter.format(liveImpact.categoryOverByCents, currency)}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.softAlert,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: KeeprSpacing.md),

              // Unified Category + Keep Jars picker (Jars shown FIRST!)
              Row(
                children: [
                  Text(
                    'Pick a category',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_autoRecalled) ...[
                    const SizedBox(width: KeeprSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.positiveContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Auto-picked',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.positive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: KeeprSpacing.xs),
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pickerTiles.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: KeeprSpacing.xs),
                  itemBuilder: (_, index) => pickerTiles[index],
                ),
              ),

              if (!_isJarSelected) ...[
                const SizedBox(height: KeeprSpacing.md),
                TextField(
                  controller: _noteController,
                  onChanged: _onNoteChanged,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (canSave) _save(categories, jars, currency);
                  },
                  decoration: const InputDecoration(
                    hintText: 'Note (optional, e.g. Lunch, Coffee, Grab)',
                    prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                    isDense: true,
                  ),
                ),
                if (_recentNotes.isNotEmpty) ...[
                  const SizedBox(height: KeeprSpacing.xs),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _recentNotes.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: KeeprSpacing.xs),
                      itemBuilder: (context, index) {
                        final item = _recentNotes[index];
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(item.note),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _noteController.text = item.note;
                            setState(() {
                              _selectedJarId = null;
                              _selectedCategoryId = item.categoryId;
                              _autoRecalled = true;
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
              const SizedBox(height: KeeprSpacing.lg),

              // Primary Save button (clears keyboard and Android bottom nav bar)
              FilledButton(
                onPressed: canSave
                    ? () => _save(categories, jars, currency)
                    : null,
                child: Text(
                  saveLabel,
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

class _QuickPickTile extends StatelessWidget {
  const _QuickPickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minWidth: 92),
        padding: const EdgeInsets.symmetric(
          horizontal: KeeprSpacing.sm,
          vertical: KeeprSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(
                  alpha: brightness == Brightness.dark ? 0.28 : 0.16,
                )
              : colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? color
                : badge != null
                ? color.withValues(alpha: 0.35)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: selected || badge != null ? color : colors.textMuted, size: 22),
                if (badge != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: KeeprSpacing.xxs),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? theme.colorScheme.onSurface : colors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

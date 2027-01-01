import 'dart:async';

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
import '../../../core/utils/bill_date_logic.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/utils/installment_calculator.dart';
import '../../../core/utils/voice_entry_parser.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../jars/presentation/jar_dialogs.dart';
import '../../jars/presentation/milestone_celebration_dialog.dart';
import 'voice_quick_bar.dart';

/// Modes available in the Quick Add sheet's 3-way toggle.
enum QuickAddMode { expense, income, save }

/// Optional expense payment cadence / split modes inside Quick Add.
enum _ExpensePlanMode { once, subscription, installment }

/// Opens the Quick Add / Edit sheet using the device's native keyboard.
///
/// Supports Expense (one-time, subscription, or installment), Income, and Save
/// (Keep Jar) modes, plus an optional [initialDate] when launched from a calendar day.
Future<void> showQuickAddSheet(
  BuildContext context, {
  TransactionWithCategory? existing,
  DateTime? initialDate,
  QuickAddMode initialMode = QuickAddMode.expense,
  ParsedVoiceEntry? initialParsedEntry,
}) async {
  final jarResult = await showModalBottomSheet<JarDepositResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickAddSheet(
      existing: existing,
      initialDate: initialDate,
      initialMode: initialMode,
      initialParsedEntry: initialParsedEntry,
    ),
  );
  if (jarResult == null || !context.mounted) return;

  final container = ProviderScope.containerOf(context, listen: false);
  final currency = container.read(currencyProvider);
  final hideBalances = container.read(hideBalancesProvider);

  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        'Saved ${MoneyFormatter.format(jarResult.actualDeltaCents, currency, hideBalance: hideBalances)} to ${jarResult.jar.name}!',
      ),
    ),
  );

  final milestone = jarResult.newlyCelebratedMilestone;
  if (milestone != null && context.mounted) {
    await showJarMilestoneCelebration(
      context,
      jar: jarResult.jar,
      milestonePercent: milestone,
      currency: currency,
      hideBalances: hideBalances,
    );
  }
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({
    super.key,
    this.existing,
    this.initialDate,
    this.initialMode = QuickAddMode.expense,
    this.initialParsedEntry,
  });

  final TransactionWithCategory? existing;
  final DateTime? initialDate;
  final QuickAddMode initialMode;
  final ParsedVoiceEntry? initialParsedEntry;

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  static final DateFormat _dateLabel = DateFormat('MMM d, yyyy');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');
  static const _installmentPresets = [3, 6, 12, 24];
  static const _incomeSources = [
    'Salary',
    'Freelance',
    'Bonus',
    'Gift',
    'Refund',
    'Side hustle',
  ];

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _monthsController = TextEditingController(text: '6');
  Timer? _recallDebounce;

  late QuickAddMode _mode;
  _ExpensePlanMode _planMode = _ExpensePlanMode.once;
  bool _showPlanPicker = false;
  SubscriptionCadence _subscriptionCadence = SubscriptionCadence.monthly;
  int _installmentMonths = 6;
  int? _selectedCategoryId;
  int? _selectedJarId;
  bool _userManuallyPicked = false;
  bool _userManuallyPickedMode = false;
  bool _autoRecalled = false;
  late DateTime _occurredAt;
  bool _isSaving = false;
  List<NoteRecallSuggestion> _recentNotes = const [];

  bool get _isEditing => widget.existing != null;
  int get _clampedInstallmentMonths => _installmentMonths.clamp(2, 120);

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
      _mode =
          TransactionType.fromStorageKey(existing.transaction.entryType) ==
              TransactionType.income
          ? QuickAddMode.income
          : QuickAddMode.expense;
      _selectedCategoryId = existing.transaction.categoryId;
      _userManuallyPicked = true;
      _noteController.text = existing.transaction.note;
      _occurredAt = existing.transaction.occurredAt;
    } else if (widget.initialParsedEntry != null) {
      final parsed = widget.initialParsedEntry!;
      final currency = ref.read(currencyProvider);
      _mode = switch (parsed.kind) {
        ParsedEntryKind.expense => QuickAddMode.expense,
        ParsedEntryKind.income => QuickAddMode.income,
        ParsedEntryKind.save => QuickAddMode.save,
      };
      if (parsed.amountCents > 0) {
        _amountController.text = MoneyFormatter.toEditableString(
          parsed.amountCents,
          currency,
        );
      }
      _selectedCategoryId = parsed.matchedCategoryId;
      _selectedJarId = parsed.matchedJarId;
      _userManuallyPicked = parsed.matchedCategoryId != null;
      _noteController.text = parsed.note;
      _occurredAt = parsed.occurredAt;
    } else {
      _mode = widget.initialMode;
      final now = DateTime.now();
      final initDay = widget.initialDate;
      _occurredAt = initDay != null
          ? DateTime(initDay.year, initDay.month, initDay.day, now.hour, now.minute)
          : now;
    }
    _loadRecentNotes();
  }

  @override
  void dispose() {
    _recallDebounce?.cancel();
    _amountController.dispose();
    _noteController.dispose();
    _monthsController.dispose();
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
    if (_userManuallyPicked || _mode != QuickAddMode.expense) return;
    _recallDebounce?.cancel();
    _recallDebounce = Timer(const Duration(milliseconds: 220), () async {
      final recalledId = await ref
          .read(databaseProvider)
          .recallCategoryForNote(value);
      if (!mounted || recalledId == null || _userManuallyPicked) return;
      setState(() {
        _selectedCategoryId = recalledId;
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
    if (diff == -1) return 'Tomorrow';
    return _dateLabel.format(selectedDay);
  }

  void _applyVoiceParsedEntry(ParsedVoiceEntry entry) {
    // Don't overwrite the form with misheard speech that has no amount.
    if (!entry.hasAmount) return;

    final currency = ref.read(currencyProvider);
    setState(() {
      final parsedMode = switch (entry.kind) {
        ParsedEntryKind.expense => QuickAddMode.expense,
        ParsedEntryKind.income => QuickAddMode.income,
        ParsedEntryKind.save => QuickAddMode.save,
      };
      // Respect a manually toggled mode unless the user explicitly spoke a
      // command word ("Expense…", "Income…", "Save…") or strong cue.
      if (entry.matchedCommandPrefix ||
          entry.kind != ParsedEntryKind.expense ||
          !_userManuallyPickedMode) {
        _mode = parsedMode;
      }

      final formatted = MoneyFormatter.toEditableString(
        entry.amountCents,
        currency,
      );
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );

      // Only override category when the user actually named one, OR when the
      // user hasn't manually picked a category yet (defaulting to "Other").
      if (entry.matchedCategoryId != null &&
          (entry.matchedExplicitCategory || !_userManuallyPicked)) {
        _selectedCategoryId = entry.matchedCategoryId;
      }
      if (entry.matchedJarId != null) {
        _selectedJarId = entry.matchedJarId;
      }
      if (entry.note.isNotEmpty) {
        _noteController.text = entry.note;
      }
      if (entry.matchedExplicitDate) {
        _occurredAt = entry.occurredAt;
      }
    });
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

    if (_mode == QuickAddMode.save && !_isEditing) {
      final jarId = _selectedJarId ?? (jars.isNotEmpty ? jars.first.id : null);
      if (jarId == null) return;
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
        final result = await ref.read(databaseProvider).addToJar(
              jarId: jarId,
              deltaCents: amountCents,
            );
        if (!mounted) return;
        Navigator.of(context).pop(result);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    // Expense or Income transaction.
    final entryType = _mode == QuickAddMode.income
        ? TransactionType.income
        : TransactionType.expense;

    int? categoryId;
    if (entryType == TransactionType.income) {
      // Attach income to "Other" category if present, else first active category.
      Category? otherCat;
      for (final c in categories) {
        if (c.name.toLowerCase() == 'other') {
          otherCat = c;
          break;
        }
      }
      categoryId =
          otherCat?.id ?? (categories.isNotEmpty ? categories.first.id : null);
    } else {
      categoryId =
          _selectedCategoryId ??
          (categories.isNotEmpty ? categories.first.id : null);
    }
    if (categoryId == null) return;

    setState(() => _isSaving = true);
    try {
      final db = ref.read(databaseProvider);
      final noteText = _noteController.text.trim().isEmpty &&
              entryType == TransactionType.income
          ? 'Income'
          : _noteController.text;
      if (_isEditing) {
        await db.updateTransaction(
          id: widget.existing!.transaction.id,
          categoryId: categoryId,
          amountCents: amountCents,
          occurredAt: _occurredAt,
          note: noteText,
          entryType: entryType,
        );
      } else if (entryType == TransactionType.expense &&
          _planMode == _ExpensePlanMode.subscription) {
        await db.addSubscriptionExpense(
          categoryId: categoryId,
          amountCents: amountCents,
          startDate: _occurredAt,
          cadence: _subscriptionCadence,
          note: noteText,
        );
      } else if (entryType == TransactionType.expense &&
          _planMode == _ExpensePlanMode.installment) {
        await db.addInstallmentExpense(
          categoryId: categoryId,
          totalAmountCents: amountCents,
          months: _clampedInstallmentMonths,
          startDate: _occurredAt,
          note: noteText,
        );
      } else {
        await db.addTransaction(
          categoryId: categoryId,
          amountCents: amountCents,
          occurredAt: _occurredAt,
          note: noteText,
          entryType: entryType,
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

    final effectiveJarId =
        _selectedJarId ?? (jars.isNotEmpty ? jars.first.id : null);
    KeepJar? selectedJar;
    for (final j in jars) {
      if (j.id == effectiveJarId) {
        selectedJar = j;
        break;
      }
    }

    final effectiveCategoryId =
        _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);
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
    final bool isInstallment =
        _mode == QuickAddMode.expense &&
        !_isEditing &&
        _planMode == _ExpensePlanMode.installment;
    final bool isSubscription =
        _mode == QuickAddMode.expense &&
        !_isEditing &&
        _planMode == _ExpensePlanMode.subscription;

    final List<InstallmentSlice> installmentPreview =
        isInstallment && amountCents > 0
        ? InstallmentCalculator.buildSchedule(
            totalCents: amountCents,
            months: _clampedInstallmentMonths,
            startDate: _occurredAt,
          )
        : const [];

    final canSave =
        amountCents > 0 &&
        (!isInstallment || _installmentMonths >= 2) &&
        switch (_mode) {
          QuickAddMode.save => selectedJar != null,
          QuickAddMode.income => categories.isNotEmpty,
          QuickAddMode.expense => effectiveCategoryId != null,
        } &&
        !_isSaving;

    // Live over-budget warning when typing an expense.
    CategoryProgressItem? selectedProgress;
    if (snapshot != null &&
        effectiveCategoryId != null &&
        _mode == QuickAddMode.expense) {
      for (final item in snapshot.allCategoryProgress) {
        if (item.category.id == effectiveCategoryId) {
          selectedProgress = item;
          break;
        }
      }
    }
    final existingOffset =
        (_isEditing &&
            TransactionType.fromStorageKey(
                  widget.existing!.transaction.entryType,
                ) ==
                TransactionType.expense)
        ? widget.existing!.transaction.amountCents
        : 0;
    final effectiveExpenseImpactCents = isInstallment && installmentPreview.isNotEmpty
        ? installmentPreview.first.amountCents
        : amountCents;
    final netAddedCents = effectiveExpenseImpactCents - existingOffset;
    final PurchaseCheckResult? liveImpact =
        (_mode == QuickAddMode.expense &&
            snapshot != null &&
            netAddedCents > 0)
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

    final String headerTitle = _isEditing
        ? (_mode == QuickAddMode.income ? 'Edit income' : 'Edit expense')
        : switch (_mode) {
            QuickAddMode.expense => 'New expense',
            QuickAddMode.income => 'New income',
            QuickAddMode.save => 'Save to Keep Jar',
          };

    final Color amountAccent = switch (_mode) {
      QuickAddMode.expense => theme.colorScheme.onSurface,
      QuickAddMode.income => colors.positive,
      QuickAddMode.save => theme.colorScheme.primary,
    };

    final String saveLabel = amountCents <= 0
        ? 'Enter an amount above'
        : switch (_mode) {
            QuickAddMode.save =>
              selectedJar != null
                  ? 'Save ${MoneyFormatter.format(amountCents, currency)} to ${selectedJar.name}'
                  : 'Create a Keep Jar first',
            QuickAddMode.income =>
              _isEditing
                  ? 'Update +${MoneyFormatter.format(amountCents, currency)} income'
                  : 'Add +${MoneyFormatter.format(amountCents, currency)} income',
            QuickAddMode.expense =>
              _isEditing
                  ? 'Update ${MoneyFormatter.format(amountCents, currency)}'
                  : isInstallment
                  ? 'Split ${MoneyFormatter.format(amountCents, currency)} ÷ $_clampedInstallmentMonths mo'
                  : isSubscription
                  ? 'Save ${MoneyFormatter.format(amountCents, currency)}/${_subscriptionCadence.shortUnit} • ${selectedCategory?.name ?? 'Subscription'}'
                  : selectedCategory != null
                  ? 'Save ${MoneyFormatter.format(amountCents, currency)} • ${selectedCategory.name}'
                  : 'Save ${MoneyFormatter.format(amountCents, currency)}',
          };

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (MediaQuery.sizeOf(context).height * 0.88 - bottomInset)
                .clamp(280.0, 900.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    KeeprSpacing.xl,
                    0,
                    KeeprSpacing.xl,
                    KeeprSpacing.md,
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
                      headerTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  if (_mode != QuickAddMode.save)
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
                      tooltip: 'Delete entry',
                      onPressed: _isSaving ? null : _deleteExisting,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.softAlert,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: KeeprSpacing.sm),

              if (!_isEditing) ...[
                VoiceQuickBar(
                  mode: VoiceQuickBarMode.embedded,
                  onParsedUpdated: _applyVoiceParsedEntry,
                ),
                const SizedBox(height: KeeprSpacing.sm),
              ],

              // 3-way toggle: Expense | Income | Save
              SegmentedButton<QuickAddMode>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: QuickAddMode.expense,
                    label: Text('Expense'),
                  ),
                  const ButtonSegment(
                    value: QuickAddMode.income,
                    label: Text('Income'),
                  ),
                  if (!_isEditing)
                    const ButtonSegment(
                      value: QuickAddMode.save,
                      label: Text('Save'),
                    ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _mode = s.first;
                    _userManuallyPickedMode = true;
                  });
                },
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Native-keyboard amount TextField with live thousands commas
              TextField(
                controller: _amountController,
                autofocus: widget.initialParsedEntry == null,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.supportsDecimals,
                ),
                textInputAction: _mode == QuickAddMode.save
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
                  color: amountAccent,
                ),
                decoration: InputDecoration(
                  labelText: switch (_mode) {
                    QuickAddMode.expense =>
                      isInstallment
                          ? 'Total amount to split'
                          : isSubscription
                          ? 'Recurring amount'
                          : 'How much did you spend?',
                    QuickAddMode.income => 'How much did you receive?',
                    QuickAddMode.save => 'Amount to save in jar',
                  },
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

              // Mode-specific picker
              if (_mode == QuickAddMode.save) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pick a Keep Jar',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showJarEditorSheet(context),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('New jar'),
                    ),
                  ],
                ),
                if (jars.isEmpty)
                  OutlinedButton.icon(
                    onPressed: () => showJarEditorSheet(context),
                    icon: const Icon(Icons.savings_rounded),
                    label: const Text('Create your first Keep Jar'),
                  )
                else
                  SizedBox(
                    height: 82,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: jars.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: KeeprSpacing.xs),
                      itemBuilder: (context, index) {
                        final jar = jars[index];
                        final jarColor = CategoryCatalog.colorFor(
                          jar.colorKey,
                          brightness,
                        );
                        return _QuickPickTile(
                          icon: CategoryCatalog.iconFor(jar.iconKey),
                          label: jar.name,
                          badge: 'Jar',
                          color: jarColor,
                          selected: jar.id == effectiveJarId,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedJarId = jar.id);
                          },
                        );
                      },
                    ),
                  ),
              ] else if (_mode == QuickAddMode.income) ...[
                Text(
                  'Source (optional)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xs),
                Wrap(
                  spacing: KeeprSpacing.xs,
                  runSpacing: KeeprSpacing.xs,
                  children: [
                    for (final source in _incomeSources)
                      ChoiceChip(
                        label: Text(source),
                        selected: _noteController.text.trim() == source,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _noteController.text = source);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: KeeprSpacing.sm),
                TextField(
                  controller: _noteController,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (canSave) _save(categories, jars, currency);
                  },
                  decoration: const InputDecoration(
                    hintText: 'Note (e.g. Payday, Freelance, Refund)',
                    prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ] else ...[
                // Expense mode: Category picker (with quick Save-to-Jar shortcut first if not editing)
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Pick a category',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    itemCount: categories.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: KeeprSpacing.xs),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final catColor = CategoryCatalog.resolveColor(
                        colorKey: cat.colorKey,
                        colorHex: cat.colorHex,
                        brightness: brightness,
                      );
                      return _QuickPickTile(
                        icon: CategoryCatalog.iconFor(cat.iconKey),
                        label: cat.name,
                        color: catColor,
                        selected: cat.id == effectiveCategoryId,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedCategoryId = cat.id;
                            _userManuallyPicked = true;
                            _autoRecalled = false;
                          });
                        },
                      );
                    },
                  ),
                ),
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
                              _selectedCategoryId = item.categoryId;
                              _autoRecalled = true;
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
                if (_isEditing &&
                    widget.existing!.transaction.recurrenceKind != 'once') ...[
                  const SizedBox(height: KeeprSpacing.md),
                  _ExistingPlanInfoCard(
                    tx: widget.existing!.transaction,
                    onStopSubscription:
                        widget.existing!.transaction.recurrenceKind ==
                                'subscription' &&
                            widget.existing!.transaction.planId != null
                        ? () async {
                            final planId = widget.existing!.transaction.planId!;
                            await ref
                                .read(databaseProvider)
                                .stopRecurringPlan(planId);
                            if (!context.mounted) return;
                            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Future repeats paused. Past entries stay in your history.',
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ] else if (!_isEditing) ...[
                  const SizedBox(height: KeeprSpacing.md),
                  _ExpensePlanSection(
                    expanded: _showPlanPicker,
                    planMode: _planMode,
                    cadence: _subscriptionCadence,
                    installmentMonths: _clampedInstallmentMonths,
                    monthsController: _monthsController,
                    amountCents: amountCents,
                    startDate: _occurredAt,
                    currency: currency,
                    installmentPreview: installmentPreview,
                    monthYearFormat: _monthYear,
                    presets: _installmentPresets,
                    onToggleExpanded: () =>
                        setState(() => _showPlanPicker = !_showPlanPicker),
                    onPlanModeChanged: (mode) => setState(() {
                      _planMode = mode;
                      _showPlanPicker = true;
                    }),
                    onCadenceChanged: (cadence) =>
                        setState(() => _subscriptionCadence = cadence),
                    onMonthsChanged: (months) => setState(() {
                      _installmentMonths = months;
                    }),
                  ),
                ],
              ],
                    ],
                  ),
                ),
              ),

              // Sticky primary Save footer (always visible above keyboard & nav bar)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  KeeprSpacing.xl,
                  KeeprSpacing.sm,
                  KeeprSpacing.xl,
                  KeeprSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  border: Border(
                    top: BorderSide(color: colors.borderSubtle),
                  ),
                ),
                child: FilledButton(
                  onPressed: canSave
                      ? () => _save(categories, jars, currency)
                      : null,
                  child: Text(
                    saveLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
                Icon(
                  icon,
                  color: selected || badge != null ? color : colors.textMuted,
                  size: 22,
                ),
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

/// Optional collapsed-by-default payment cadence / installment split section
/// inside Quick Add (keeps 1-time entry fast with zero extra friction).
class _ExpensePlanSection extends StatelessWidget {
  const _ExpensePlanSection({
    required this.expanded,
    required this.planMode,
    required this.cadence,
    required this.installmentMonths,
    required this.monthsController,
    required this.amountCents,
    required this.startDate,
    required this.currency,
    required this.installmentPreview,
    required this.monthYearFormat,
    required this.presets,
    required this.onToggleExpanded,
    required this.onPlanModeChanged,
    required this.onCadenceChanged,
    required this.onMonthsChanged,
  });

  final bool expanded;
  final _ExpensePlanMode planMode;
  final SubscriptionCadence cadence;
  final int installmentMonths;
  final TextEditingController monthsController;
  final int amountCents;
  final DateTime startDate;
  final CurrencyInfo currency;
  final List<InstallmentSlice> installmentPreview;
  final DateFormat monthYearFormat;
  final List<int> presets;
  final VoidCallback onToggleExpanded;
  final ValueChanged<_ExpensePlanMode> onPlanModeChanged;
  final ValueChanged<SubscriptionCadence> onCadenceChanged;
  final ValueChanged<int> onMonthsChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    final String summaryBadge = switch (planMode) {
      _ExpensePlanMode.once => 'One-time',
      _ExpensePlanMode.subscription => 'Subscription • ${cadence.label}',
      _ExpensePlanMode.installment => 'Installment • $installmentMonths mo',
    };

    final nextSubDate = InstallmentCalculator.nextOccurrence(
      previous: startDate,
      cadence: cadence,
      anchorDay: startDate.day,
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: planMode == _ExpensePlanMode.once
              ? colors.borderSubtle
              : theme.colorScheme.primary.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KeeprSpacing.md,
                vertical: KeeprSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.event_repeat_rounded,
                    size: 18,
                    color: planMode == _ExpensePlanMode.once
                        ? colors.textMuted
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Expanded(
                    child: Text(
                      'Repeat or split payment',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.xs,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: planMode == _ExpensePlanMode.once
                            ? colors.surfaceElevated
                            : theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        summaryBadge,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: planMode == _ExpensePlanMode.once
                              ? colors.textMuted
                              : theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xxs),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: colors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KeeprSpacing.md,
                0,
                KeeprSpacing.md,
                KeeprSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: KeeprSpacing.xs,
                    runSpacing: KeeprSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('One-time'),
                        selected: planMode == _ExpensePlanMode.once,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          onPlanModeChanged(_ExpensePlanMode.once);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Subscription'),
                        selected: planMode == _ExpensePlanMode.subscription,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          onPlanModeChanged(_ExpensePlanMode.subscription);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Installment'),
                        selected: planMode == _ExpensePlanMode.installment,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          onPlanModeChanged(_ExpensePlanMode.installment);
                        },
                      ),
                    ],
                  ),
                  if (planMode == _ExpensePlanMode.subscription) ...[
                    const SizedBox(height: KeeprSpacing.sm),
                    Wrap(
                      spacing: KeeprSpacing.xs,
                      runSpacing: KeeprSpacing.xs,
                      children: [
                        for (final option in SubscriptionCadence.values)
                          ChoiceChip(
                            label: Text(option.label),
                            selected: cadence == option,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              onCadenceChanged(option);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: KeeprSpacing.xs),
                    Text(
                      BillDateLogic.dateOnly(
                            startDate,
                          ).isAfter(BillDateLogic.dateOnly(DateTime.now()))
                          ? 'Scheduled in Upcoming for ${DateFormat('MMM d, yyyy').format(startDate)} — won\'t count toward today\'s expenses until paid.'
                          : amountCents > 0
                          ? 'Logs ${MoneyFormatter.format(amountCents, currency)} now, then repeats ${cadence.label.toLowerCase()} (next on ${DateFormat('MMM d, yyyy').format(nextSubDate)}).'
                          : 'Repeats automatically ${cadence.label.toLowerCase()} offline. You can pause it anytime.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ] else if (planMode == _ExpensePlanMode.installment) ...[
                    const SizedBox(height: KeeprSpacing.sm),
                    Text(
                      'Split across how many months?',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: KeeprSpacing.xs),
                    Wrap(
                      spacing: KeeprSpacing.xs,
                      runSpacing: KeeprSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final preset in presets)
                          ChoiceChip(
                            label: Text('$preset mo'),
                            selected: installmentMonths == preset,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              monthsController.text = '$preset';
                              onMonthsChanged(preset);
                            },
                          ),
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: monthsController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            decoration: const InputDecoration(
                              isDense: true,
                              labelText: 'Months',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: KeeprSpacing.sm,
                                vertical: KeeprSpacing.xs,
                              ),
                            ),
                            onChanged: (raw) {
                              final parsed = int.tryParse(raw);
                              if (parsed != null && parsed >= 2) {
                                onMonthsChanged(parsed.clamp(2, 120));
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KeeprSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(KeeprSpacing.sm),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: installmentPreview.isEmpty
                          ? Text(
                              'Enter the total loan or purchase amount above to preview your monthly share.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textMuted,
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${MoneyFormatter.format(installmentPreview.first.amountCents, currency)} / month × $installmentMonths months',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  installmentPreview.first.amountCents !=
                                          installmentPreview.last.amountCents
                                      ? '${monthYearFormat.format(installmentPreview.first.occurredAt)} – ${monthYearFormat.format(installmentPreview.last.occurredAt)} • First month includes the rounding cent so the total matches ${MoneyFormatter.format(amountCents, currency)} exactly.'
                                      : '${monthYearFormat.format(installmentPreview.first.occurredAt)} – ${monthYearFormat.format(installmentPreview.last.occurredAt)} • Total ${MoneyFormatter.format(amountCents, currency)} split evenly.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ExistingPlanInfoCard extends StatelessWidget {
  const _ExistingPlanInfoCard({
    required this.tx,
    this.onStopSubscription,
  });

  final Transaction tx;
  final VoidCallback? onStopSubscription;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final isSub = tx.recurrenceKind == 'subscription';
    final label = isSub
        ? 'Recurring subscription payment'
        : 'Installment ${tx.installmentIndex ?? 1} of ${tx.installmentTotal ?? 1}';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KeeprSpacing.md,
        vertical: KeeprSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            isSub ? Icons.autorenew_rounded : Icons.view_timeline_outlined,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: KeeprSpacing.xs),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onStopSubscription != null)
            TextButton(
              onPressed: onStopSubscription,
              child: const Text('Pause future'),
            ),
        ],
      ),
    );
  }
}

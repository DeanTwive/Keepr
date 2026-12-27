import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/widgets/keepr_widgets.dart';
import '../../dashboard/presentation/budget_check_sheet.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../jars/presentation/jar_dialogs.dart';
import 'rebalance_sheet.dart';

/// Budgets & Fixed Recurring Bills setup screen.
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileStreamProvider).value;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final activeCycle = ref.watch(activeCycleProvider);
    final snapshotAsync = ref.watch(dashboardSnapshotProvider);
    final jars = ref.watch(jarsStreamProvider).value ?? const <KeepJar>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets & bills'),
        actions: [
          IconButton(
            tooltip: 'Check a buy',
            onPressed: () => showBudgetCheckSheet(context),
            icon: const Icon(Icons.fact_check_outlined),
          ),
          FilledButton.tonalIcon(
            onPressed: () => _showCategoryEditor(context, ref),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Category'),
          ),
          const SizedBox(width: KeeprSpacing.md),
        ],
      ),
      body: snapshotAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(KeeprSpacing.xl),
            child: KeeprEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load budgets',
              message: '$err',
            ),
          ),
        ),
        data: (snapshot) {
          final recurring = snapshot.allCategoryProgress
              .where((item) => item.category.isRecurring)
              .toList(growable: false);
          final flexible = snapshot.allCategoryProgress
              .where((item) => !item.category.isRecurring)
              .toList(growable: false);

          final profileCycle = BudgetCycle.fromStorageKey(
            profile?.defaultCycle,
          );
          final overallBudgetCents = profile?.cycleBudgetCents ?? 0;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              KeeprSpacing.md,
              KeeprSpacing.xs,
              KeeprSpacing.md,
              104,
            ),
            children: [
              // Prominent Over-Budget Warning Banner when bills or spending exceed budget
              if (snapshot.summary.isOverBudget ||
                  snapshot.summary.isPlannedOverBudget) ...[
                OverBudgetWarningBanner(
                  summary: snapshot.summary,
                  cycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  actionLabel: 'Update budget',
                  onAction: () => _showOverallBudgetDialog(
                    context,
                    ref,
                    currentCents: overallBudgetCents,
                    cycle: profileCycle,
                    currency: currency,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.md),
              ],

              // 1. Overall budget (wallet card) on TOP
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _showOverallBudgetDialog(
                    context,
                    ref,
                    currentCents: overallBudgetCents,
                    cycle: profileCycle,
                    currency: currency,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(KeeprSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  context.keeprColors.positiveContainer,
                              child: Icon(
                                Icons.account_balance_wallet_rounded,
                                color: context.keeprColors.positive,
                              ),
                            ),
                            const SizedBox(width: KeeprSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Overall ${profileCycle.label.toLowerCase()} budget',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    overallBudgetCents > 0
                                        ? MoneyFormatter.format(
                                            overallBudgetCents,
                                            currency,
                                            hideBalance: hideBalances,
                                          )
                                        : 'Tap to set a baseline budget',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: context.keeprColors.textMuted,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.edit_outlined, size: 20),
                          ],
                        ),
                        if (snapshot.summary.hasBudgetConfigured) ...[
                          const SizedBox(height: KeeprSpacing.md),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(KeeprSpacing.sm),
                            decoration: BoxDecoration(
                              color: context.keeprColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        snapshot.summary.isOverBudget
                                            ? 'Over budget'
                                            : 'Left ${activeCycle.periodNoun}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color:
                                                  snapshot.summary.isOverBudget
                                                  ? context
                                                        .keeprColors
                                                        .softAlert
                                                  : context
                                                        .keeprColors
                                                        .textMuted,
                                              fontWeight:
                                                  snapshot.summary.isOverBudget
                                                  ? FontWeight.w700
                                                  : null,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        MoneyFormatter.format(
                                          snapshot.summary.safeToSpendCents,
                                          currency,
                                          hideBalance: hideBalances,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: snapshot.summary.isOverBudget
                                                  ? context
                                                        .keeprColors
                                                        .softAlert
                                                  : context
                                                        .keeprColors
                                                        .positive,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Spent',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color:
                                                  context.keeprColors.textMuted,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        MoneyFormatter.format(
                                          snapshot.summary.totalSpentCents,
                                          currency,
                                          hideBalance: hideBalances,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (snapshot
                                        .summary
                                        .upcomingRecurringReserveCents >
                                    0)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Bills set aside',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: context
                                                    .keeprColors
                                                    .textMuted,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          MoneyFormatter.format(
                                            snapshot
                                                .summary
                                                .upcomingRecurringReserveCents,
                                            currency,
                                            hideBalance: hideBalances,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (snapshot.summary.jarBudgetReserveCents > 0)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Jars set aside',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: context
                                                    .keeprColors
                                                    .textMuted,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          MoneyFormatter.format(
                                            snapshot
                                                .summary
                                                .jarBudgetReserveCents,
                                            currency,
                                            hideBalance: hideBalances,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // 2. Compact Jar Budgets row right below wallet, above Fixed recurring bills
              _CompactJarBudgetsStrip(
                jars: jars,
                currency: currency,
                hideBalances: hideBalances,
              ),
              const SizedBox(height: KeeprSpacing.xl),

              // Fixed recurring bills
              KeeprSectionHeader(
                title: 'Fixed recurring bills',
                subtitle: 'Reserved automatically from Safe to Spend',
                trailing: TextButton(
                  onPressed: () =>
                      _showCategoryEditor(context, ref, defaultRecurring: true),
                  child: const Text('Add bill'),
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              if (recurring.isEmpty)
                KeeprEmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No recurring bills yet',
                  message:
                      'Add rent, utilities, or subscriptions so keepr reserves them automatically before due dates.',
                  actionLabel: 'Add recurring bill',
                  onAction: () => _showCategoryEditor(
                    context,
                    ref,
                    defaultRecurring: true,
                  ),
                )
              else
                _BudgetCategoryCardList(
                  items: recurring,
                  allProgress: snapshot.allCategoryProgress,
                  activeCycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  onEdit: (cat) =>
                      _showCategoryEditor(context, ref, existing: cat),
                ),
              const SizedBox(height: KeeprSpacing.xl),

              // Everyday flexible spending categories
              KeeprSectionHeader(
                title: 'Everyday categories',
                subtitle: 'Tap any category to set daily, weekly, or monthly limits',
              ),
              const SizedBox(height: KeeprSpacing.xs),
              if (flexible.isEmpty)
                KeeprEmptyState(
                  icon: Icons.category_rounded,
                  title: 'No categories yet',
                  message: 'Create categories to track your everyday rhythm.',
                  actionLabel: 'Add category',
                  onAction: () => _showCategoryEditor(context, ref),
                )
              else
                _BudgetCategoryCardList(
                  items: flexible,
                  allProgress: snapshot.allCategoryProgress,
                  activeCycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  onEdit: (cat) =>
                      _showCategoryEditor(context, ref, existing: cat),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showOverallBudgetDialog(
    BuildContext context,
    WidgetRef ref, {
    required int currentCents,
    required BudgetCycle cycle,
    required CurrencyInfo currency,
  }) async {
    final controller = TextEditingController(
      text: MoneyFormatter.toEditableString(currentCents, currency),
    );
    var selectedCycle = cycle;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return AlertDialog(
              title: const Text('Overall cycle budget'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    selected: {selectedCycle},
                    onSelectionChanged: (s) =>
                        setLocalState(() => selectedCycle = s.first),
                  ),
                  const SizedBox(height: KeeprSpacing.md),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: currency.supportsDecimals,
                    ),
                    inputFormatters: [
                      ThousandsAmountInputFormatter(
                        allowDecimal: currency.supportsDecimals,
                      ),
                    ],
                    decoration: InputDecoration(
                      prefixText: '${currency.symbol} ',
                      hintText: currency.supportsDecimals ? '0.00' : '0',
                      labelText: '${selectedCycle.label} budget',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      final parsed = MoneyFormatter.parseToMinorUnits(
        controller.text,
        currency,
      );
      await ref.read(databaseProvider).updateProfile(
            defaultCycle: selectedCycle,
            cycleBudgetCents: parsed,
          );
    }
    controller.dispose();
  }

  Future<void> _showCategoryEditor(
    BuildContext context,
    WidgetRef ref, {
    Category? existing,
    bool defaultRecurring = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CategoryEditorSheet(
        existing: existing,
        defaultRecurring: defaultRecurring,
      ),
    );
  }
}

class _CompactJarBudgetsStrip extends StatelessWidget {
  const _CompactJarBudgetsStrip({
    required this.jars,
    required this.currency,
    required this.hideBalances,
  });

  final List<KeepJar> jars;
  final CurrencyInfo currency;
  final bool hideBalances;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;

    if (jars.isEmpty) {
      return Card(
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: KeeprSpacing.md,
            vertical: KeeprSpacing.xxs,
          ),
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: colors.positiveContainer,
            child: Icon(
              Icons.savings_rounded,
              color: colors.positive,
              size: 18,
            ),
          ),
          title: Text(
            'Jar budgets',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            'Create a jar in the Jars tab to set a budget for it',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: jars.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: KeeprSpacing.md,
          endIndent: KeeprSpacing.md,
          color: colors.borderSubtle,
        ),
        itemBuilder: (context, index) {
          final jar = jars[index];
          final accent = CategoryCatalog.colorFor(jar.colorKey, brightness);
          final ownCycle = BudgetCycle.fromStorageKey(jar.budgetCycle);
          final hasBudget = jar.budgetLimitCents > 0;

          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: KeeprSpacing.md,
              vertical: KeeprSpacing.xxs,
            ),
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: CategoryCatalog.containerColorFor(
                jar.colorKey,
                brightness,
              ),
              child: Icon(
                CategoryCatalog.iconFor(jar.iconKey),
                color: accent,
                size: 18,
              ),
            ),
            title: Text(
              jar.name,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              hasBudget
                  ? '${MoneyFormatter.format(jar.budgetLimitCents, currency, hideBalance: hideBalances)} / ${ownCycle.label.toLowerCase()} • Set aside'
                  : 'No jar budget set',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: FilledButton.tonal(
              onPressed: () =>
                  showJarBudgetSheet(context, jars: jars, initialJar: jar),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.sm,
                ),
              ),
              child: Text(hasBudget ? 'Edit budget' : 'Set budget'),
            ),
            onTap: () =>
                showJarBudgetSheet(context, jars: jars, initialJar: jar),
          );
        },
      ),
    );
  }
}

class _BudgetCategoryCardList extends StatelessWidget {
  const _BudgetCategoryCardList({
    required this.items,
    required this.allProgress,
    required this.activeCycle,
    required this.currency,
    required this.hideBalances,
    required this.onEdit,
  });

  final List<CategoryProgressItem> items;
  final List<CategoryProgressItem> allProgress;
  final BudgetCycle activeCycle;
  final CurrencyInfo currency;
  final bool hideBalances;
  final ValueChanged<Category> onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.keeprColors;

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: KeeprSpacing.md,
          endIndent: KeeprSpacing.md,
          color: colors.borderSubtle,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          final cat = item.category;
          final brightness = Theme.of(context).brightness;
          final catColor = CategoryCatalog.colorFor(cat.colorKey, brightness);
          final ownCycle = BudgetCycle.fromStorageKey(cat.budgetCycle);

          final subtitleParts = <String>[
            if (cat.budgetLimitCents > 0)
              '${MoneyFormatter.format(cat.budgetLimitCents, currency, hideBalance: hideBalances)} / ${ownCycle.label.toLowerCase()}'
            else
              'No limit set',
            if (cat.isRecurring && cat.dueDayOfMonth != null)
              'Due day ${cat.dueDayOfMonth}',
            if (cat.isWatchlisted) 'Watchlist',
            if (cat.rolloverEnabled) 'Rollover',
          ];

          return InkWell(
            onTap: () => onEdit(cat),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(KeeprSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: CategoryCatalog.containerColorFor(
                          cat.colorKey,
                          brightness,
                        ),
                        child: Icon(
                          CategoryCatalog.iconFor(cat.iconKey),
                          color: catColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: KeeprSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitleParts.join(' • '),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.textMuted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (item.isOverBudget)
                        TextButton(
                          onPressed: () => showRebalanceSheet(
                            context,
                            targetItem: item,
                            allProgress: allProgress,
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.softAlert,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Cover'),
                        )
                      else
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                    ],
                  ),
                  if (item.hasLimit) ...[
                    const SizedBox(height: KeeprSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: item.progressRatio,
                        minHeight: 6,
                        backgroundColor: colors.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          item.isOverBudget
                              ? colors.softAlert
                              : item.progressRatio >= 0.8
                              ? colors.warning
                              : catColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: KeeprSpacing.xxs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${MoneyFormatter.format(item.spentCents, currency, hideBalance: hideBalances)} spent ${activeCycle.periodNoun}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: colors.textMuted),
                        ),
                        Text(
                          item.isOverBudget
                              ? 'Over by ${MoneyFormatter.format(item.overageCents, currency, hideBalance: hideBalances)}'
                              : '${MoneyFormatter.format(item.remainingCents, currency, hideBalance: hideBalances)} left',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: item.isOverBudget
                                    ? colors.softAlert
                                    : colors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryEditorSheet extends ConsumerStatefulWidget {
  const _CategoryEditorSheet({
    this.existing,
    this.defaultRecurring = false,
  });

  final Category? existing;
  final bool defaultRecurring;

  @override
  ConsumerState<_CategoryEditorSheet> createState() =>
      _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<_CategoryEditorSheet> {
  final _nameController = TextEditingController();
  final _limitController = TextEditingController();

  late String _iconKey;
  late String _colorKey;
  late BudgetCycle _budgetCycle;
  late bool _isRecurring;
  late int _dueDay;
  late bool _isWatchlisted;
  late bool _rolloverEnabled;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final currency = ref.read(currencyProvider);
    if (existing != null) {
      _nameController.text = existing.name;
      _limitController.text = MoneyFormatter.toEditableString(
        existing.budgetLimitCents,
        currency,
      );
      _iconKey = existing.iconKey;
      _colorKey = existing.colorKey;
      _budgetCycle = BudgetCycle.fromStorageKey(existing.budgetCycle);
      _isRecurring = existing.isRecurring;
      _dueDay = existing.dueDayOfMonth ?? 1;
      _isWatchlisted = existing.isWatchlisted;
      _rolloverEnabled = existing.rolloverEnabled;
    } else {
      _iconKey = widget.defaultRecurring ? 'receipt' : 'category';
      _colorKey = widget.defaultRecurring ? 'amber' : 'sage';
      _budgetCycle = BudgetCycle.monthly;
      _isRecurring = widget.defaultRecurring;
      _dueDay = 1;
      _isWatchlisted = false;
      _rolloverEnabled = false;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _save(CurrencyInfo currency) async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final limitCents = MoneyFormatter.parseToMinorUnits(
        _limitController.text,
        currency,
      );
      final db = ref.read(databaseProvider);

      if (_isEditing) {
        await db.updateCategory(
          id: widget.existing!.id,
          name: name,
          iconKey: _iconKey,
          colorKey: _colorKey,
          budgetLimitCents: limitCents,
          budgetCycle: _budgetCycle,
          isRecurring: _isRecurring,
          dueDayOfMonth: _isRecurring ? _dueDay : null,
          isWatchlisted: _isWatchlisted,
          rolloverEnabled: _rolloverEnabled,
        );
      } else {
        await db.createCategory(
          name: name,
          iconKey: _iconKey,
          colorKey: _colorKey,
          budgetLimitCents: limitCents,
          budgetCycle: _budgetCycle,
          isRecurring: _isRecurring,
          dueDayOfMonth: _isRecurring ? _dueDay : null,
          isWatchlisted: _isWatchlisted,
          rolloverEnabled: _rolloverEnabled,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _archive() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(databaseProvider).archiveCategory(existing.id);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Archived "${existing.name}". Past transactions stay intact.',
            ),
          ),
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
    final currency = ref.watch(currencyProvider);
    final brightness = theme.brightness;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                  _isEditing ? 'Edit category' : 'New category',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (_isEditing)
                  TextButton.icon(
                    onPressed: _isSaving ? null : _archive,
                    icon: Icon(
                      Icons.archive_outlined,
                      size: 18,
                      color: colors.softAlert,
                    ),
                    label: Text(
                      'Archive',
                      style: TextStyle(color: colors.softAlert),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Category name',
                hintText: 'e.g. Groceries, Rent, Coffee',
              ),
            ),
            const SizedBox(height: KeeprSpacing.md),
            TextField(
              controller: _limitController,
              keyboardType: TextInputType.numberWithOptions(
                decimal: currency.supportsDecimals,
              ),
              inputFormatters: [
                ThousandsAmountInputFormatter(
                  allowDecimal: currency.supportsDecimals,
                ),
              ],
              decoration: InputDecoration(
                labelText: 'Budget limit (optional)',
                prefixText: '${currency.symbol} ',
                hintText: currency.supportsDecimals ? '0.00' : '0',
              ),
            ),
            const SizedBox(height: KeeprSpacing.md),
            Text(
              'Limit cycle',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            SegmentedButton<BudgetCycle>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: BudgetCycle.daily, label: Text('Daily')),
                ButtonSegment(value: BudgetCycle.weekly, label: Text('Weekly')),
                ButtonSegment(
                  value: BudgetCycle.monthly,
                  label: Text('Monthly'),
                ),
              ],
              selected: {_budgetCycle},
              onSelectionChanged: (s) =>
                  setState(() => _budgetCycle = s.first),
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Icon selector
            Text(
              'Icon',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Wrap(
              spacing: KeeprSpacing.xs,
              runSpacing: KeeprSpacing.xs,
              children: [
                for (final entry in CategoryCatalog.icons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _iconKey = entry.key),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _iconKey == entry.key
                            ? CategoryCatalog.containerColorFor(
                                _colorKey,
                                brightness,
                              )
                            : colors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _iconKey == entry.key
                              ? CategoryCatalog.colorFor(_colorKey, brightness)
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 20,
                        color: _iconKey == entry.key
                            ? CategoryCatalog.colorFor(_colorKey, brightness)
                            : colors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Color selector
            Text(
              'Color',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Wrap(
              spacing: KeeprSpacing.sm,
              children: [
                for (final key in CategoryCatalog.colorKeys)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _colorKey = key),
                    child: Container(
                      width: 34,
                      height: 34,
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
            const SizedBox(height: KeeprSpacing.md),

            // Behavioral toggles
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fixed recurring bill'),
              subtitle: const Text(
                'Auto-reserved from Safe to Spend before due date',
              ),
              value: _isRecurring,
              onChanged: (v) => setState(() => _isRecurring = v),
            ),
            if (_isRecurring) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Due day of month',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  DropdownButton<int>(
                    value: _dueDay.clamp(1, 31),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('Day $d')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _dueDay = v);
                    },
                  ),
                ],
              ),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pin to Home Watchlist'),
              subtitle: const Text('Keep this category visible on Home'),
              value: _isWatchlisted,
              onChanged: (v) => setState(() => _isWatchlisted = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rollover unused room'),
              subtitle: const Text('Mark category for gentle carry-over'),
              value: _rolloverEnabled,
              onChanged: (v) => setState(() => _rolloverEnabled = v),
            ),
            const SizedBox(height: KeeprSpacing.md),
            FilledButton(
              onPressed: _isSaving ? null : () => _save(currency),
              child: Text(_isEditing ? 'Save changes' : 'Create category'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/widgets/keepr_widgets.dart';
import '../../budgets/presentation/budgets_screen.dart';
import '../../budgets/presentation/overall_budget_dialog.dart';
import '../../budgets/presentation/rebalance_sheet.dart';
import '../../transactions/presentation/quick_add_sheet.dart';
import '../../transactions/presentation/voice_quick_bar.dart';
import '../providers/dashboard_providers.dart';
import 'budget_check_sheet.dart';
import 'spending_calendar_card.dart';

enum _ActivityFilter { all, expenses, income }

/// Home ("Keep Room") Dashboard with Daily | Weekly | Monthly cycle toggle,
/// Safe-to-Spend hero card, interactive spending calendar, watchlist, and
/// filterable recent activity.
class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onOpenBudgetsTab,
    this.safeToSpendCardKey,
  });

  final VoidCallback onOpenBudgetsTab;
  final GlobalKey? safeToSpendCardKey;

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  _ActivityFilter _activityFilter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileStreamProvider).value;
    final activeCycle = ref.watch(activeCycleProvider);
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final snapshotAsync = ref.watch(dashboardSnapshotProvider);

    final greeting = (profile?.name.trim().isNotEmpty ?? false)
        ? 'Hi, ${profile!.name.trim()}'
        : 'keepr';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const KeeprLogo(size: 34),
            const SizedBox(width: KeeprSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  snapshotAsync.maybeWhen(
                    data: (s) => Text(
                      s.period.label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.keeprColors.textMuted,
                      ),
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => showOverallBudgetDialog(
              context,
              ref,
              onManageAllBudgets: widget.onOpenBudgetsTab,
            ),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Set budget'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: KeeprSpacing.sm),
            ),
          ),
          const SizedBox(width: KeeprSpacing.xs),
        ],
      ),
      body: snapshotAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(KeeprSpacing.xl),
            child: KeeprEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load your Keep Room',
              message: '$err',
            ),
          ),
        ),
        data: (snapshot) {
          final filteredTransactions = snapshot.transactions.where((item) {
            final type = TransactionType.fromStorageKey(
              item.transaction.entryType,
            );
            return switch (_activityFilter) {
              _ActivityFilter.all => true,
              _ActivityFilter.expenses => type == TransactionType.expense,
              _ActivityFilter.income => type == TransactionType.income,
            };
          }).toList(growable: false);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              KeeprSpacing.md,
              KeeprSpacing.xs,
              KeeprSpacing.md,
              104,
            ),
            children: [
              // Segmented cycle toggle: Daily | Weekly | Monthly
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
                selected: {activeCycle},
                onSelectionChanged: (selection) {
                  ref
                      .read(selectedCycleOverrideProvider.notifier)
                      .select(selection.first);
                },
              ),
              const SizedBox(height: KeeprSpacing.sm),

              // AI-style voice + conversational text bar for instant logging
              VoiceQuickBar(
                mode: VoiceQuickBarMode.standalone,
                onOpenManualQuickAdd: () => showQuickAddSheet(context),
                onOpenDetailsWithParsed: (parsed) => showQuickAddSheet(
                  context,
                  initialParsedEntry: parsed,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Prominent Over-Budget Warning Banner (when spending or bills exceed budget)
              if (snapshot.summary.isOverBudget ||
                  snapshot.summary.isPlannedOverBudget) ...[
                OverBudgetWarningBanner(
                  summary: snapshot.summary,
                  cycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  actionLabel: 'Review budgets',
                  onAction: widget.onOpenBudgetsTab,
                ),
                const SizedBox(height: KeeprSpacing.md),
              ],

              // Hero "Keep Room" Safe-to-Spend Card
              _KeepRoomHeroCard(
                key: widget.safeToSpendCardKey,
                summary: snapshot.summary,
                cycle: activeCycle,
                currency: currency,
                hideBalances: hideBalances,
                onToggleHideBalances: () =>
                    ref.read(databaseProvider).toggleHideBalances(),
                onSetBudget: () => showOverallBudgetDialog(
                  context,
                  ref,
                  onManageAllBudgets: widget.onOpenBudgetsTab,
                ),
                onAddSpend: () => showQuickAddSheet(context),
                onCheckBuy: () => showBudgetCheckSheet(
                  context,
                  onOpenBudgets: () => showOverallBudgetDialog(
                    context,
                    ref,
                    onManageAllBudgets: widget.onOpenBudgetsTab,
                  ),
                ),
              ),
              const SizedBox(height: KeeprSpacing.lg),

              // Interactive Spending Calendar (tap any day to add expense/income)
              const SpendingCalendarCard(),
              const SizedBox(height: KeeprSpacing.xl),

              // Watchlist & Category Progress
              if (snapshot.watchlist.isNotEmpty) ...[
                KeeprSectionHeader(
                  title: 'Watchlist & categories',
                  subtitle: 'Progress for ${activeCycle.periodNoun}',
                  trailing: TextButton(
                    onPressed: widget.onOpenBudgetsTab,
                    child: const Text('All budgets'),
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xs),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: KeeprSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < snapshot.watchlist.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: KeeprSpacing.md,
                              endIndent: KeeprSpacing.md,
                              color: context.keeprColors.borderSubtle,
                            ),
                          _CategoryProgressRow(
                            item: snapshot.watchlist[i],
                            currency: currency,
                            hideBalances: hideBalances,
                            onTap: () => showCategoryEditorSheet(
                              context,
                              existing: snapshot.watchlist[i].category,
                            ),
                            onCoverTap: () => showRebalanceSheet(
                              context,
                              targetItem: snapshot.watchlist[i],
                              allProgress: snapshot.allCategoryProgress,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: KeeprSpacing.xl),
              ],

              // Recent Transactions for active cycle with All | Expenses | Income filter
              KeeprSectionHeader(
                title: 'Recent activity',
                subtitle:
                    '${filteredTransactions.length} logged ${activeCycle.periodNoun}',
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Wrap(
                spacing: KeeprSpacing.xs,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _activityFilter == _ActivityFilter.all,
                    onSelected: (_) =>
                        setState(() => _activityFilter = _ActivityFilter.all),
                  ),
                  ChoiceChip(
                    label: const Text('Expenses'),
                    selected: _activityFilter == _ActivityFilter.expenses,
                    onSelected: (_) => setState(
                      () => _activityFilter = _ActivityFilter.expenses,
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Income'),
                    selected: _activityFilter == _ActivityFilter.income,
                    onSelected: (_) => setState(
                      () => _activityFilter = _ActivityFilter.income,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.xs),
              if (filteredTransactions.isEmpty)
                KeeprEmptyState(
                  icon: Icons.spa_rounded,
                  title: 'Nothing logged ${activeCycle.periodNoun}',
                  message:
                      'Tap any day on the calendar or tap the + button to log an expense or income.',
                  actionLabel: 'Add your first entry',
                  onAction: () => showQuickAddSheet(context),
                )
              else
                Card(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredTransactions.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: KeeprSpacing.md,
                      endIndent: KeeprSpacing.md,
                      color: context.keeprColors.borderSubtle,
                    ),
                    itemBuilder: (context, index) {
                      final item = filteredTransactions[index];
                      return _TransactionRow(
                        item: item,
                        currency: currency,
                        hideBalances: hideBalances,
                        onTap: () => showQuickAddSheet(context, existing: item),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KeepRoomHeroCard extends StatelessWidget {
  const _KeepRoomHeroCard({
    super.key,
    required this.summary,
    required this.cycle,
    required this.currency,
    required this.hideBalances,
    required this.onToggleHideBalances,
    required this.onSetBudget,
    required this.onAddSpend,
    required this.onCheckBuy,
  });

  final SafeToSpendSummary summary;
  final BudgetCycle cycle;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onToggleHideBalances;
  final VoidCallback onSetBudget;
  final VoidCallback onAddSpend;
  final VoidCallback onCheckBuy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    final isOver = summary.isOverBudget;
    final accent = isOver ? colors.softAlert : colors.positive;
    final accentBg = isOver
        ? colors.softAlertContainer
        : colors.positiveContainer;

    final pool = summary.totalAvailablePoolCents;
    final leftPercent = summary.hasBudgetConfigured && pool > 0
        ? ((summary.safeToSpendCents / pool) * 100).round().clamp(0, 100)
        : 0;

    final spentFraction = summary.hasBudgetConfigured && pool > 0
        ? (summary.totalSpentCents / pool).clamp(0.0, 1.0)
        : 0.0;

    final reservedFraction = summary.hasBudgetConfigured && pool > 0
        ? (summary.totalReservedCents / pool).clamp(0.0, 1.0 - spentFraction)
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KeeprSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KeeprSpacing.sm,
                      vertical: KeeprSpacing.xxs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: accentBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      !summary.hasBudgetConfigured
                          ? 'No budget limit set'
                          : isOver
                          ? 'Over budget • Easy to adjust'
                          : 'Left to spend ${cycle.periodNoun}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (summary.hasBudgetConfigured &&
                        cycle != BudgetCycle.daily) ...[
                      Text(
                        '${summary.daysRemaining}d left',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: KeeprSpacing.xxs),
                    ],
                    IconButton(
                      tooltip: hideBalances ? 'Show balances' : 'Hide balances',
                      visualDensity: VisualDensity.compact,
                      onPressed: onToggleHideBalances,
                      icon: Icon(
                        hideBalances
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            if (summary.hasBudgetConfigured) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        MoneyFormatter.format(
                          summary.safeToSpendCents,
                          currency,
                          hideBalance: hideBalances,
                        ),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.4,
                          color: isOver
                              ? colors.softAlert
                              : theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Text(
                    isOver ? 'over' : 'left',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isOver ? colors.softAlert : colors.positive,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.xxs),
              Text(
                isOver
                    ? 'You can calmly shift room between categories in Budgets.'
                    : cycle == BudgetCycle.daily
                    ? 'Out of ${MoneyFormatter.format(summary.totalBudgetCents > 0 ? summary.totalBudgetCents : pool, currency, hideBalance: hideBalances)} daily ${summary.totalBudgetCents > 0 ? 'budget' : 'pool'}.'
                    : 'About ${MoneyFormatter.format(summary.dailyRoomCents, currency, hideBalance: hideBalances)}/day for the next ${summary.daysRemaining} ${summary.daysRemaining == 1 ? 'day' : 'days'}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Visual bar clearly distinguishing Spent vs Bills set aside vs Left
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      isOver
                          ? '0% left'
                          : summary.totalBudgetCents > 0
                          ? '$leftPercent% of budget left'
                          : '$leftPercent% left',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isOver ? colors.softAlert : colors.positive,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Text(
                    'of ${MoneyFormatter.format(summary.totalBudgetCents > 0 ? summary.totalBudgetCents : pool, currency, hideBalance: hideBalances)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KeeprSpacing.xs),
              _BudgetSplitBar(
                spentFraction: spentFraction,
                reservedFraction: reservedFraction,
                isOver: isOver,
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Crystal-clear breakdown strip
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(KeeprSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: onSetBudget,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: KeeprSpacing.xs,
                                vertical: KeeprSpacing.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.borderSubtle),
                              ),
                              child: _HeroMetric(
                                label: '${cycle.label} budget',
                                value: summary.totalBudgetCents > 0
                                    ? MoneyFormatter.format(
                                        summary.totalBudgetCents,
                                        currency,
                                        hideBalance: hideBalances,
                                      )
                                    : 'Tap to set',
                                trailingIcon: Icons.edit_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: KeeprSpacing.xs),
                        if (summary.totalIncomeCents > 0)
                          Expanded(
                            child: _HeroMetric(
                              label: 'Income',
                              value: MoneyFormatter.format(
                                summary.totalIncomeCents,
                                currency,
                                hideBalance: hideBalances,
                                showPlusSign: true,
                              ),
                              dotColor: colors.positive,
                            ),
                          ),
                        Expanded(
                          child: _HeroMetric(
                            label: 'Spent',
                            value: MoneyFormatter.format(
                              summary.totalSpentCents,
                              currency,
                              hideBalance: hideBalances,
                            ),
                            dotColor: isOver
                                ? colors.softAlert
                                : theme.colorScheme.primary,
                          ),
                        ),
                        if (summary.upcomingRecurringReserveCents > 0)
                          Expanded(
                            child: _HeroMetric(
                              label: 'Bills set aside',
                              value: MoneyFormatter.format(
                                summary.upcomingRecurringReserveCents,
                                currency,
                                hideBalance: hideBalances,
                              ),
                              dotColor: colors.warning,
                            ),
                          ),
                        if (summary.jarBudgetReserveCents > 0)
                          Expanded(
                            child: _HeroMetric(
                              label: 'Jars set aside',
                              value: MoneyFormatter.format(
                                summary.jarBudgetReserveCents,
                                currency,
                                hideBalance: hideBalances,
                              ),
                              dotColor: colors.warning,
                            ),
                          ),
                      ],
                    ),
                    if (summary.totalReservedCents > 0) ...[
                      const SizedBox(height: KeeprSpacing.xs),
                      Text(
                        '${MoneyFormatter.format(summary.totalBudgetCents, currency, hideBalance: hideBalances)} budget'
                        '${summary.upcomingRecurringReserveCents > 0 ? ' − ${MoneyFormatter.format(summary.upcomingRecurringReserveCents, currency, hideBalance: hideBalances)} bills' : ''}'
                        '${summary.jarBudgetReserveCents > 0 ? ' − ${MoneyFormatter.format(summary.jarBudgetReserveCents, currency, hideBalance: hideBalances)} jars' : ''}'
                        ' − ${MoneyFormatter.format(summary.totalSpentCents, currency, hideBalance: hideBalances)} spent'
                        ' = ${MoneyFormatter.format(summary.safeToSpendCents, currency, hideBalance: hideBalances)} left',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),

              // Clear action pair: Add a spend + Check a buy
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onAddSpend,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add a spend'),
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCheckBuy,
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Check a buy'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text(
                MoneyFormatter.format(
                  summary.totalSpentCents,
                  currency,
                  hideBalance: hideBalances,
                ),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Text(
                'Spent ${cycle.periodNoun}. Set a ${cycle.label.toLowerCase()} budget to see exactly how much you have left to spend.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: onSetBudget,
                      child: const Text('Set budget'),
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.xs),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onAddSpend,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add spend'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetSplitBar extends StatelessWidget {
  const _BudgetSplitBar({
    required this.spentFraction,
    required this.reservedFraction,
    required this.isOver,
  });

  final double spentFraction;
  final double reservedFraction;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final colors = context.keeprColors;
    final spentFlex = (spentFraction * 1000).round().clamp(0, 1000);
    final reservedFlex = (reservedFraction * 1000).round().clamp(
      0,
      1000 - spentFlex,
    );
    final remainingFlex = (1000 - spentFlex - reservedFlex).clamp(0, 1000);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            if (spentFlex > 0)
              Expanded(
                flex: spentFlex,
                child: ColoredBox(
                  color: isOver ? colors.softAlert : colors.positive,
                ),
              ),
            if (reservedFlex > 0)
              Expanded(
                flex: reservedFlex,
                child: ColoredBox(
                  color: colors.warning.withValues(alpha: 0.75),
                ),
              ),
            if (remainingFlex > 0)
              Expanded(
                flex: remainingFlex,
                child: ColoredBox(color: colors.surfaceSubtle),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    this.dotColor,
    this.trailingIcon,
  });

  final String label;
  final String value;
  final Color? dotColor;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 12, color: colors.textMuted),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _CategoryProgressRow extends StatelessWidget {
  const _CategoryProgressRow({
    required this.item,
    required this.currency,
    required this.hideBalances,
    required this.onTap,
    required this.onCoverTap,
  });

  final CategoryProgressItem item;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onTap;
  final VoidCallback onCoverTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final catColor = CategoryCatalog.resolveColor(
      colorKey: item.category.colorKey,
      colorHex: item.category.colorHex,
      brightness: brightness,
    );

    final barColor = item.isOverBudget
        ? colors.softAlert
        : item.progressRatio >= 0.8
        ? colors.warning
        : catColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: KeeprSpacing.md,
          vertical: KeeprSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: CategoryCatalog.resolveContainerColor(
                  colorKey: item.category.colorKey,
                  colorHex: item.category.colorHex,
                  brightness: brightness,
                ),
                child: Icon(
                  CategoryCatalog.iconFor(item.category.iconKey),
                  color: catColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: KeeprSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.category.name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.category.isRecurring) ...[
                          const SizedBox(width: KeeprSpacing.xs),
                          Icon(
                            Icons.autorenew_rounded,
                            size: 14,
                            color: colors.textMuted,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.hasLimit
                          ? '${MoneyFormatter.format(item.spentCents, currency, hideBalance: hideBalances)} of ${MoneyFormatter.format(item.scaledLimitCents, currency, hideBalance: hideBalances)}'
                          : '${MoneyFormatter.format(item.spentCents, currency, hideBalance: hideBalances)} spent',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: item.isOverBudget
                            ? colors.softAlert
                            : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.isOverBudget)
                TextButton(
                  onPressed: onCoverTap,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.softAlert,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Cover'),
                )
              else if (item.hasLimit)
                Text(
                  '${MoneyFormatter.format(item.remainingCents, currency, hideBalance: hideBalances)} left',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (item.hasLimit) ...[
            const SizedBox(height: KeeprSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.progressRatio,
                minHeight: 6,
                backgroundColor: colors.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.currency,
    required this.hideBalances,
    required this.onTap,
  });

  static final DateFormat _shortDateTime = DateFormat('MMM d, h:mm a');

  final TransactionWithCategory item;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final isIncome =
        TransactionType.fromStorageKey(item.transaction.entryType) ==
        TransactionType.income;
    final catColor = isIncome
        ? colors.positive
        : CategoryCatalog.resolveColor(
            colorKey: item.category.colorKey,
            colorHex: item.category.colorHex,
            brightness: brightness,
          );

    final hasNote = item.transaction.note.trim().isNotEmpty;
    final tx = item.transaction;
    final String? planBadge = tx.recurrenceKind == 'subscription'
        ? 'Sub'
        : tx.recurrenceKind == 'installment' &&
              tx.installmentIndex != null &&
              tx.installmentTotal != null
        ? '${tx.installmentIndex}/${tx.installmentTotal}'
        : null;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: KeeprSpacing.md,
        vertical: KeeprSpacing.xxs,
      ),
      leading: CircleAvatar(
        backgroundColor: isIncome
            ? colors.positiveContainer
            : CategoryCatalog.resolveContainerColor(
                colorKey: item.category.colorKey,
                colorHex: item.category.colorHex,
                brightness: brightness,
              ),
        child: Icon(
          isIncome
              ? Icons.south_west_rounded
              : CategoryCatalog.iconFor(item.category.iconKey),
          color: catColor,
          size: 20,
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              hasNote
                  ? item.transaction.note
                  : (isIncome ? 'Income' : item.category.name),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (planBadge != null) ...[
            const SizedBox(width: KeeprSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                planBadge,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        hasNote
            ? '${isIncome ? 'Income' : item.category.name} • ${_shortDateTime.format(item.transaction.occurredAt)}'
            : _shortDateTime.format(item.transaction.occurredAt),
        style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        MoneyFormatter.format(
          isIncome
              ? item.transaction.amountCents
              : -item.transaction.amountCents,
          currency,
          hideBalance: hideBalances,
          showPlusSign: isIncome,
        ),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: isIncome ? colors.positive : null,
        ),
      ),
      onTap: onTap,
    );
  }
}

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
import '../../budgets/presentation/rebalance_sheet.dart';
import '../../transactions/presentation/quick_add_sheet.dart';
import '../providers/dashboard_providers.dart';
import 'budget_check_sheet.dart';

/// Home ("Keep Room") Dashboard with Daily | Weekly | Monthly cycle toggle,
/// Safe-to-Spend hero card, category watchlist/progress, and recent activity.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onOpenBudgetsTab,
  });

  final VoidCallback onOpenBudgetsTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        title: Column(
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
        actions: [
          IconButton(
            tooltip: hideBalances ? 'Show balances' : 'Hide balances',
            onPressed: () => ref.read(databaseProvider).toggleHideBalances(),
            icon: Icon(
              hideBalances
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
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
        data: (snapshot) => ListView(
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
                onAction: onOpenBudgetsTab,
              ),
              const SizedBox(height: KeeprSpacing.md),
            ],

            // Hero "Keep Room" Safe-to-Spend Card
            _KeepRoomHeroCard(
              summary: snapshot.summary,
              cycle: activeCycle,
              currency: currency,
              hideBalances: hideBalances,
              onOpenBudgets: onOpenBudgetsTab,
              onAddSpend: () => showQuickAddSheet(context),
              onCheckBuy: () => showBudgetCheckSheet(
                context,
                onOpenBudgets: onOpenBudgetsTab,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xl),

            // Watchlist & Category Progress
            if (snapshot.watchlist.isNotEmpty) ...[
              KeeprSectionHeader(
                title: 'Watchlist & categories',
                subtitle: 'Progress for ${activeCycle.periodNoun}',
                trailing: TextButton(
                  onPressed: onOpenBudgetsTab,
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

            // Recent Transactions for active cycle
            KeeprSectionHeader(
              title: 'Recent activity',
              subtitle:
                  '${snapshot.transactions.length} logged ${activeCycle.periodNoun}',
              trailing: TextButton.icon(
                onPressed: () => showQuickAddSheet(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add spend'),
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            if (snapshot.transactions.isEmpty)
              KeeprEmptyState(
                icon: Icons.spa_rounded,
                title: 'No spending logged ${activeCycle.periodNoun}',
                message:
                    'Tap "Add spend" or the green + button anytime you buy something.',
                actionLabel: 'Add your first spend',
                onAction: () => showQuickAddSheet(context),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.transactions.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: KeeprSpacing.md,
                    endIndent: KeeprSpacing.md,
                    color: context.keeprColors.borderSubtle,
                  ),
                  itemBuilder: (context, index) {
                    final item = snapshot.transactions[index];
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
        ),
      ),
    );
  }
}

class _KeepRoomHeroCard extends StatelessWidget {
  const _KeepRoomHeroCard({
    required this.summary,
    required this.cycle,
    required this.currency,
    required this.hideBalances,
    required this.onOpenBudgets,
    required this.onAddSpend,
    required this.onCheckBuy,
  });

  final SafeToSpendSummary summary;
  final BudgetCycle cycle;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onOpenBudgets;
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

    final leftPercent =
        summary.hasBudgetConfigured && summary.totalBudgetCents > 0
        ? ((summary.safeToSpendCents / summary.totalBudgetCents) * 100)
              .round()
              .clamp(0, 100)
        : 0;

    final spentFraction =
        summary.hasBudgetConfigured && summary.totalBudgetCents > 0
        ? (summary.totalSpentCents / summary.totalBudgetCents).clamp(0.0, 1.0)
        : 0.0;

    final reservedFraction =
        summary.hasBudgetConfigured && summary.totalBudgetCents > 0
        ? (summary.totalReservedCents / summary.totalBudgetCents).clamp(
            0.0,
            1.0 - spentFraction,
          )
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
                if (summary.hasBudgetConfigured && cycle != BudgetCycle.daily) ...[
                  const SizedBox(width: KeeprSpacing.xs),
                  Text(
                    '${summary.daysRemaining}d left',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
                    ? 'Out of ${MoneyFormatter.format(summary.totalBudgetCents, currency, hideBalance: hideBalances)} daily budget.'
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
                      isOver ? '0% left' : '$leftPercent% of budget left',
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
                    'of ${MoneyFormatter.format(summary.totalBudgetCents, currency, hideBalance: hideBalances)}',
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
                          child: _HeroMetric(
                            label: '${cycle.label} budget',
                            value: MoneyFormatter.format(
                              summary.totalBudgetCents,
                              currency,
                              hideBalance: hideBalances,
                            ),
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
                                : colors.positive,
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
                      onPressed: onOpenBudgets,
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
  });

  final String label;
  final String value;
  final Color? dotColor;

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
    required this.onCoverTap,
  });

  final CategoryProgressItem item;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onCoverTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final catColor = CategoryCatalog.colorFor(
      item.category.colorKey,
      brightness,
    );

    final barColor = item.isOverBudget
        ? colors.softAlert
        : item.progressRatio >= 0.8
        ? colors.warning
        : catColor;

    return Padding(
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
                backgroundColor: CategoryCatalog.containerColorFor(
                  item.category.colorKey,
                  brightness,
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
    final catColor = CategoryCatalog.colorFor(
      item.category.colorKey,
      brightness,
    );

    final hasNote = item.transaction.note.trim().isNotEmpty;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: KeeprSpacing.md,
        vertical: KeeprSpacing.xxs,
      ),
      leading: CircleAvatar(
        backgroundColor: CategoryCatalog.containerColorFor(
          item.category.colorKey,
          brightness,
        ),
        child: Icon(
          CategoryCatalog.iconFor(item.category.iconKey),
          color: catColor,
          size: 20,
        ),
      ),
      title: Text(
        hasNote ? item.transaction.note : item.category.name,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        hasNote
            ? '${item.category.name} • ${_shortDateTime.format(item.transaction.occurredAt)}'
            : _shortDateTime.format(item.transaction.occurredAt),
        style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        MoneyFormatter.format(
          -item.transaction.amountCents,
          currency,
          hideBalance: hideBalances,
        ),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      onTap: onTap,
    );
  }
}

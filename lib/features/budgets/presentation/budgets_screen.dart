import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/models/income_schedule.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/bill_date_logic.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/utils/installment_calculator.dart';
import '../../../core/widgets/keepr_color_swatch_picker.dart';
import '../../../core/widgets/keepr_widgets.dart';
import '../../dashboard/presentation/budget_check_sheet.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../settings/presentation/income_schedule_sheet.dart';
import 'overall_budget_dialog.dart';
import 'rebalance_sheet.dart';

/// Opens the Add/Edit Category or Recurring Bill bottom sheet from any screen.
Future<void> showCategoryEditorSheet(
  BuildContext context, {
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

/// Budgets & Upcoming / Scheduled Bills setup screen.
class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  final Set<int> _payingCategoryIds = {};
  final Set<int> _busyPlanIds = {};

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileStreamProvider).value;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final activeCycle = ref.watch(activeCycleProvider);
    final snapshotAsync = ref.watch(dashboardSnapshotProvider);
    final activePlans = ref.watch(activePlansProvider).value ?? const [];
    final incomeSchedule = IncomeSchedule.fromStorage(
      typeKey: profile?.incomeScheduleType,
      daysCsv: profile?.incomeScheduleDays,
      fallbackDay: profile?.paydayDayOfMonth ?? 1,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets & bills'),
        actions: [
          IconButton(
            tooltip: 'Check a buy',
            onPressed: () => showBudgetCheckSheet(
              context,
              onOpenBudgets: () => showOverallBudgetDialog(context, ref),
            ),
            icon: const Icon(Icons.fact_check_outlined),
          ),
          FilledButton.tonalIcon(
            onPressed: () => showCategoryEditorSheet(context),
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
              .toList(growable: false)
            ..sort((a, b) {
              final aDate =
                  a.category.nextDueDate ??
                  a.category.startDate ??
                  a.category.oneTimeDueDate;
              final bDate =
                  b.category.nextDueDate ??
                  b.category.startDate ??
                  b.category.oneTimeDueDate;
              if (aDate == null && bDate == null) return 0;
              if (aDate == null) return 1;
              if (bDate == null) return -1;
              return aDate.compareTo(bDate);
            });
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
              // Synced cycle toggle so Budgets always matches Home's active cycle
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

              // Prominent Over-Budget Warning Banner when bills or spending exceed budget
              if (snapshot.summary.isOverBudget ||
                  snapshot.summary.isPlannedOverBudget) ...[
                OverBudgetWarningBanner(
                  summary: snapshot.summary,
                  cycle: activeCycle,
                  currency: currency,
                  hideBalances: hideBalances,
                  actionLabel: 'Update budget',
                  onAction: () => showOverallBudgetDialog(context, ref),
                ),
                const SizedBox(height: KeeprSpacing.md),
              ],

              // 1. Overall budget (wallet card) on TOP
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => showOverallBudgetDialog(context, ref),
                  child: Padding(
                    padding: const EdgeInsets.all(KeeprSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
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
                            IconButton(
                              tooltip: hideBalances
                                  ? 'Show balances'
                                  : 'Hide balances',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => ref
                                  .read(databaseProvider)
                                  .toggleHideBalances(),
                              icon: Icon(
                                hideBalances
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 20,
                                color: context.keeprColors.textMuted,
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

              // 2. Compact Income / Payday schedule card right below wallet
              Card(
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: KeeprSpacing.md,
                    vertical: KeeprSpacing.xxs,
                  ),
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.event_repeat_rounded,
                      color:
                          Theme.of(context).colorScheme.onPrimaryContainer,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    'Payday: ${incomeSchedule.describe()}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    incomeSchedule.nextPaydaySummary(DateTime.now()),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.keeprColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showIncomeScheduleSheet(
                    context,
                    initial: incomeSchedule,
                  ),
                ),
              ),
              const SizedBox(height: KeeprSpacing.xl),

              // Upcoming & Scheduled Bills (never added to expenses until marked paid)
              KeeprSectionHeader(
                title: 'Upcoming & scheduled bills',
                subtitle: 'Future bills stay here until you mark them paid',
                trailing: TextButton(
                  onPressed: () =>
                      showCategoryEditorSheet(context, defaultRecurring: true),
                  child: const Text('Add bill'),
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              if (recurring.isEmpty)
                KeeprEmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No upcoming bills yet',
                  message:
                      'Add rent, utilities, or subscriptions with their first due date. Future bills stay neatly scheduled without deducting from this month.',
                  actionLabel: 'Add bill',
                  onAction: () =>
                      showCategoryEditorSheet(context, defaultRecurring: true),
                )
              else
                _BudgetCategoryCardList(
                  items: recurring,
                  allProgress: snapshot.allCategoryProgress,
                  activeCycle: activeCycle,
                  activePeriod: snapshot.period,
                  currency: currency,
                  hideBalances: hideBalances,
                  payingCategoryIds: _payingCategoryIds,
                  onEdit: (cat) =>
                      showCategoryEditorSheet(context, existing: cat),
                  onMarkBillPaid: (item) =>
                      _markBillPaid(context, item, currency),
                ),

              // Active Subscriptions & Installments (wired to watchActivePlans)
              if (activePlans.isNotEmpty) ...[
                const SizedBox(height: KeeprSpacing.xl),
                const KeeprSectionHeader(
                  title: 'Active subscriptions & installments',
                  subtitle: 'Recurring plans and split payments tracked offline',
                ),
                const SizedBox(height: KeeprSpacing.xs),
                _ActivePlansCard(
                  plans: activePlans,
                  currency: currency,
                  hideBalances: hideBalances,
                  busyPlanIds: _busyPlanIds,
                  onMarkPaid: (entry) =>
                      _markPlanPaid(context, entry, currency),
                  onPause: (entry) => _pausePlan(context, entry),
                ),
              ],
              const SizedBox(height: KeeprSpacing.xl),

              // Everyday flexible spending categories
              const KeeprSectionHeader(
                title: 'Everyday categories',
                subtitle: 'Tap any category to edit limits or color',
              ),
              const SizedBox(height: KeeprSpacing.xs),
              if (flexible.isEmpty)
                KeeprEmptyState(
                  icon: Icons.category_rounded,
                  title: 'No categories yet',
                  message: 'Create categories to track your everyday rhythm.',
                  actionLabel: 'Add category',
                  onAction: () => showCategoryEditorSheet(context),
                )
              else
                _BudgetCategoryCardList(
                  items: flexible,
                  allProgress: snapshot.allCategoryProgress,
                  activeCycle: activeCycle,
                  activePeriod: snapshot.period,
                  currency: currency,
                  hideBalances: hideBalances,
                  payingCategoryIds: _payingCategoryIds,
                  onEdit: (cat) =>
                      showCategoryEditorSheet(context, existing: cat),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _markBillPaid(
    BuildContext context,
    CategoryProgressItem item,
    CurrencyInfo currency,
  ) async {
    final cat = item.category;
    if (_payingCategoryIds.contains(cat.id)) return;
    final amountToPay = item.remainingCents > 0
        ? item.remainingCents
        : cat.budgetLimitCents;
    if (amountToPay <= 0) return;

    setState(() => _payingCategoryIds.add(cat.id));
    try {
      final paid = await ref.read(databaseProvider).markBillAsPaid(
            categoryId: cat.id,
            overrideAmountCents: amountToPay,
          );
      if (!context.mounted || !paid) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Marked ${cat.name} as paid (${MoneyFormatter.format(amountToPay, currency)}).',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _payingCategoryIds.remove(cat.id));
    }
  }

  Future<void> _markPlanPaid(
    BuildContext context,
    RecurringPlanWithCategory entry,
    CurrencyInfo currency,
  ) async {
    final plan = entry.plan;
    if (_busyPlanIds.contains(plan.id)) return;
    setState(() => _busyPlanIds.add(plan.id));
    try {
      final ok = await ref
          .read(databaseProvider)
          .markSubscriptionPlanPaid(planId: plan.id);
      if (!context.mounted || !ok) return;
      final label = plan.note.trim().isNotEmpty
          ? plan.note.trim()
          : entry.category.name;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Marked $label as paid (${MoneyFormatter.format(plan.amountCents, currency)}).',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyPlanIds.remove(plan.id));
    }
  }

  Future<void> _pausePlan(
    BuildContext context,
    RecurringPlanWithCategory entry,
  ) async {
    final plan = entry.plan;
    if (_busyPlanIds.contains(plan.id)) return;
    setState(() => _busyPlanIds.add(plan.id));
    try {
      await ref.read(databaseProvider).stopRecurringPlan(plan.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plan paused. Past entries remain in your history.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyPlanIds.remove(plan.id));
    }
  }
}

class _ActivePlansCard extends StatelessWidget {
  const _ActivePlansCard({
    required this.plans,
    required this.currency,
    required this.hideBalances,
    required this.busyPlanIds,
    required this.onMarkPaid,
    required this.onPause,
  });

  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');

  final List<RecurringPlanWithCategory> plans;
  final CurrencyInfo currency;
  final bool hideBalances;
  final Set<int> busyPlanIds;
  final ValueChanged<RecurringPlanWithCategory> onMarkPaid;
  final ValueChanged<RecurringPlanWithCategory> onPause;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: plans.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: KeeprSpacing.md,
          endIndent: KeeprSpacing.md,
          color: colors.borderSubtle,
        ),
        itemBuilder: (context, index) {
          final entry = plans[index];
          final plan = entry.plan;
          final cat = entry.category;
          final isSub = plan.planKind == 'subscription';
          final isBusy = busyPlanIds.contains(plan.id);
          final catColor = CategoryCatalog.resolveColor(
            colorKey: cat.colorKey,
            colorHex: cat.colorHex,
            brightness: brightness,
          );
          final title = plan.note.trim().isNotEmpty
              ? plan.note.trim()
              : cat.name;
          final cadence = SubscriptionCadence.fromStorageKey(plan.cadence);
          final dueDate = plan.nextDueDate ?? plan.startDate;
          final subtitle = isSub
              ? '${MoneyFormatter.format(plan.amountCents, currency, hideBalance: hideBalances)} / ${cadence.label.toLowerCase()} • Next ${_shortDate.format(dueDate)}'
              : '${MoneyFormatter.format(plan.amountCents, currency, hideBalance: hideBalances)}/mo • ${plan.totalInstallments ?? 1} installments';

          return Padding(
            padding: const EdgeInsets.all(KeeprSpacing.md),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: CategoryCatalog.resolveContainerColor(
                    colorKey: cat.colorKey,
                    colorHex: cat.colorHex,
                    brightness: brightness,
                  ),
                  child: Icon(
                    isSub
                        ? Icons.autorenew_rounded
                        : Icons.view_timeline_outlined,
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
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (isSub) ...[
                  FilledButton.tonal(
                    onPressed: isBusy ? null : () => onMarkPaid(entry),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.sm,
                      ),
                    ),
                    child: const Text('Mark paid'),
                  ),
                  const SizedBox(width: KeeprSpacing.xxs),
                ],
                IconButton(
                  tooltip: 'Pause plan',
                  onPressed: isBusy ? null : () => onPause(entry),
                  icon: Icon(
                    Icons.pause_circle_outline_rounded,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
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
    required this.activePeriod,
    required this.currency,
    required this.hideBalances,
    required this.payingCategoryIds,
    required this.onEdit,
    this.onMarkBillPaid,
  });

  final List<CategoryProgressItem> items;
  final List<CategoryProgressItem> allProgress;
  final BudgetCycle activeCycle;
  final CyclePeriod activePeriod;
  final CurrencyInfo currency;
  final bool hideBalances;
  final Set<int> payingCategoryIds;
  final ValueChanged<Category> onEdit;
  final ValueChanged<CategoryProgressItem>? onMarkBillPaid;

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
          final catColor = CategoryCatalog.resolveColor(
            colorKey: cat.colorKey,
            colorHex: cat.colorHex,
            brightness: brightness,
          );
          final ownCycle = BudgetCycle.fromStorageKey(cat.budgetCycle);

          final isOnceBill = cat.isRecurring && ownCycle == BudgetCycle.once;
          final effectiveDueDate =
              cat.nextDueDate ?? cat.startDate ?? cat.oneTimeDueDate;
          final isFutureCycle =
              cat.isRecurring &&
              BillDateLogic.isScheduledForFuturePeriod(
                startDate: cat.startDate,
                nextDueDate: cat.nextDueDate,
                period: activePeriod,
              );
          final isOnceCompleted =
              isOnceBill &&
              cat.nextDueDate == null &&
              cat.oneTimeDueDate == null;
          final subtitleParts = <String>[
            if (cat.budgetLimitCents > 0)
              isOnceBill
                  ? '${MoneyFormatter.format(cat.budgetLimitCents, currency, hideBalance: hideBalances)} • Once'
                  : '${MoneyFormatter.format(cat.budgetLimitCents, currency, hideBalance: hideBalances)} / ${ownCycle.label.toLowerCase()}'
            else
              'No limit set',
            if (isOnceCompleted)
              'Paid'
            else if (cat.isRecurring && effectiveDueDate != null)
              BillDateLogic.friendlyDueLabel(
                dueDate: effectiveDueDate,
                now: DateTime.now(),
              )
            else if (cat.isRecurring && cat.dueDayOfMonth != null)
              'Due day ${cat.dueDayOfMonth}',
            if (isFutureCycle) 'Next cycle',
            if (cat.isWatchlisted) 'Watchlist',
            if (cat.rolloverEnabled) 'Rollover',
          ];
          final canMarkPaid =
              onMarkBillPaid != null &&
              cat.isRecurring &&
              cat.budgetLimitCents > 0 &&
              !isOnceCompleted &&
              (isFutureCycle || item.remainingCents > 0 || effectiveDueDate != null);
          final isPaying = payingCategoryIds.contains(cat.id);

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
                        backgroundColor: CategoryCatalog.resolveContainerColor(
                          colorKey: cat.colorKey,
                          colorHex: cat.colorHex,
                          brightness: brightness,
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
                      else if (canMarkPaid)
                        FilledButton.tonal(
                          onPressed: isPaying
                              ? null
                              : () => onMarkBillPaid!(item),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: KeeprSpacing.sm,
                            ),
                          ),
                          child: const Text('Mark as Paid'),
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
  late String _colorHex;
  late BudgetCycle _budgetCycle;
  late bool _isRecurring;
  late DateTime _firstDueDate;
  late bool _isWatchlisted;
  late bool _rolloverEnabled;
  bool _isSaving = false;

  static final DateFormat _fullDateFormat = DateFormat('MMM d, yyyy');
  static const _quickDueDays = [1, 5, 10, 15, 20, 25, 30];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final currency = ref.read(currencyProvider);
    final now = DateTime.now();
    if (existing != null) {
      _nameController.text = existing.name;
      _limitController.text = MoneyFormatter.toEditableString(
        existing.budgetLimitCents,
        currency,
      );
      _iconKey = existing.iconKey;
      _colorKey = existing.colorKey;
      _colorHex =
          CategoryCatalog.normalizeHex(existing.colorHex) ??
          CategoryCatalog.defaultHexForKey(existing.colorKey);
      _budgetCycle = BudgetCycle.fromStorageKey(existing.budgetCycle);
      _isRecurring = existing.isRecurring;
      _firstDueDate =
          existing.nextDueDate ??
          existing.startDate ??
          existing.oneTimeDueDate ??
          (existing.dueDayOfMonth != null
              ? BillDateLogic.nextUpcomingDateForDay(
                  dayOfMonth: existing.dueDayOfMonth!,
                  now: now,
                )
              : BillDateLogic.dateOnly(now));
      _isWatchlisted = existing.isWatchlisted;
      _rolloverEnabled = existing.rolloverEnabled;
    } else {
      _iconKey = widget.defaultRecurring ? 'receipt' : 'category';
      _colorKey = widget.defaultRecurring ? 'amber' : 'sage';
      _colorHex = CategoryCatalog.defaultHexForKey(_colorKey);
      _budgetCycle = BudgetCycle.monthly;
      _isRecurring = widget.defaultRecurring;
      _firstDueDate = BillDateLogic.dateOnly(now);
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

      final effectiveCycle =
          !_isRecurring && _budgetCycle == BudgetCycle.once
          ? BudgetCycle.monthly
          : _budgetCycle;

      final dueDateOnly = BillDateLogic.dateOnly(_firstDueDate);

      if (_isEditing) {
        await db.updateCategory(
          id: widget.existing!.id,
          name: name,
          iconKey: _iconKey,
          colorKey: _colorKey,
          colorHex: _colorHex,
          budgetLimitCents: limitCents,
          budgetCycle: effectiveCycle,
          isRecurring: _isRecurring,
          dueDayOfMonth:
              _isRecurring && effectiveCycle != BudgetCycle.once
              ? dueDateOnly.day
              : null,
          startDate: _isRecurring ? dueDateOnly : null,
          nextDueDate: _isRecurring ? dueDateOnly : null,
          updateScheduleDates: true,
          oneTimeDueDate:
              _isRecurring && effectiveCycle == BudgetCycle.once
              ? dueDateOnly
              : null,
          isWatchlisted: _isWatchlisted,
          rolloverEnabled: _rolloverEnabled,
        );
      } else {
        await db.createCategory(
          name: name,
          iconKey: _iconKey,
          colorKey: _colorKey,
          colorHex: _colorHex,
          budgetLimitCents: limitCents,
          budgetCycle: effectiveCycle,
          isRecurring: _isRecurring,
          dueDayOfMonth:
              _isRecurring && effectiveCycle != BudgetCycle.once
              ? dueDateOnly.day
              : null,
          startDate: _isRecurring ? dueDateOnly : null,
          nextDueDate: _isRecurring ? dueDateOnly : null,
          oneTimeDueDate:
              _isRecurring && effectiveCycle == BudgetCycle.once
              ? dueDateOnly
              : null,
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final now = DateTime.now();
    final currentMonthPeriod = CycleCalculator.currentPeriod(
      cycle: BudgetCycle.monthly,
      now: now,
    );
    final startsInFutureCycle =
        _isRecurring &&
        BillDateLogic.isScheduledForFuturePeriod(
          startDate: _firstDueDate,
          nextDueDate: _firstDueDate,
          period: currentMonthPeriod,
        );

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
                      Row(
                        children: [
                          Text(
                            _isEditing
                                ? (_isRecurring ? 'Edit bill' : 'Edit category')
                                : (_isRecurring ? 'New bill' : 'New category'),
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
                        decoration: InputDecoration(
                          labelText: _isRecurring ? 'Bill name' : 'Category name',
                          hintText: _isRecurring
                              ? 'e.g. Rent, Internet, Electricity'
                              : 'e.g. Groceries, Coffee, Transport',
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
                          labelText: _isRecurring
                              ? 'Bill amount'
                              : 'Budget limit (optional)',
                          prefixText: '${currency.symbol} ',
                          hintText: currency.supportsDecimals ? '0.00' : '0',
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.md),
                      Text(
                        _isRecurring ? 'Frequency' : 'Limit cycle',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.xs),
                      SegmentedButton<BudgetCycle>(
                        showSelectedIcon: false,
                        segments: [
                          if (_isRecurring)
                            const ButtonSegment(
                              value: BudgetCycle.once,
                              label: Text('Once'),
                            ),
                          const ButtonSegment(
                            value: BudgetCycle.daily,
                            label: Text('Daily'),
                          ),
                          const ButtonSegment(
                            value: BudgetCycle.weekly,
                            label: Text('Weekly'),
                          ),
                          const ButtonSegment(
                            value: BudgetCycle.monthly,
                            label: Text('Monthly'),
                          ),
                        ],
                        selected: {
                          if (!_isRecurring && _budgetCycle == BudgetCycle.once)
                            BudgetCycle.monthly
                          else
                            _budgetCycle,
                        },
                        onSelectionChanged: (s) =>
                            setState(() => _budgetCycle = s.first),
                      ),
                      if (_isRecurring) ...[
                        const SizedBox(height: KeeprSpacing.md),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: KeeprSpacing.md,
                            vertical: KeeprSpacing.xxs,
                          ),
                          tileColor: colors.surfaceSubtle,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: const Icon(Icons.event_rounded),
                          title: Text(
                            _budgetCycle == BudgetCycle.once
                                ? 'Due on'
                                : 'First due date / Starts on',
                          ),
                          subtitle: Text(
                            _fullDateFormat.format(_firstDueDate),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: const Text('Change'),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _firstDueDate,
                              firstDate: DateTime(now.year - 2),
                              lastDate: DateTime(now.year + 10),
                            );
                            if (picked != null && mounted) {
                              setState(
                                () => _firstDueDate = BillDateLogic.dateOnly(
                                  picked,
                                ),
                              );
                            }
                          },
                        ),
                        if (_budgetCycle == BudgetCycle.monthly) ...[
                          const SizedBox(height: KeeprSpacing.xs),
                          Wrap(
                            spacing: KeeprSpacing.xs,
                            runSpacing: KeeprSpacing.xs,
                            children: [
                              for (final d in _quickDueDays)
                                ChoiceChip(
                                  label: Text('Day $d'),
                                  selected: _firstDueDate.day == d,
                                  onSelected: (_) {
                                    setState(() {
                                      _firstDueDate =
                                          BillDateLogic.nextUpcomingDateForDay(
                                            dayOfMonth: d,
                                            now: DateTime.now(),
                                          );
                                    });
                                  },
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: KeeprSpacing.xs),
                        Text(
                          startsInFutureCycle
                              ? 'Starts ${_fullDateFormat.format(_firstDueDate)} — stays in Upcoming and won\'t deduct from this month\'s budget.'
                              : _budgetCycle == BudgetCycle.once
                              ? 'Scheduled once for ${_fullDateFormat.format(_firstDueDate)}. Clears from Upcoming once marked paid.'
                              : 'Repeats ${_budgetCycle.label.toLowerCase()} starting ${_fullDateFormat.format(_firstDueDate)}. Stays in Upcoming until marked paid.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: startsInFutureCycle
                                ? theme.colorScheme.primary
                                : colors.textMuted,
                            fontWeight: startsInFutureCycle
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                      const SizedBox(height: KeeprSpacing.md),

                      // Color swatch selector placed above icons for quick access
                      Text(
                        'Color',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.xs),
                      KeeprColorSwatchPicker(
                        selectedHex: _colorHex,
                        onSelected: (preset) => setState(() {
                          _colorHex = preset.hex;
                          _colorKey = preset.colorKey;
                        }),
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
                                      ? CategoryCatalog.resolveContainerColor(
                                          colorKey: _colorKey,
                                          colorHex: _colorHex,
                                          brightness: brightness,
                                        )
                                      : colors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _iconKey == entry.key
                                        ? CategoryCatalog.resolveColor(
                                            colorKey: _colorKey,
                                            colorHex: _colorHex,
                                            brightness: brightness,
                                          )
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  entry.value,
                                  size: 20,
                                  color: _iconKey == entry.key
                                      ? CategoryCatalog.resolveColor(
                                          colorKey: _colorKey,
                                          colorHex: _colorHex,
                                          brightness: brightness,
                                        )
                                      : colors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: KeeprSpacing.md),

                      // Behavioral toggles
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Scheduled bill (Upcoming)'),
                        subtitle: const Text(
                          'Tracks due dates and waits until you mark it paid',
                        ),
                        value: _isRecurring,
                        onChanged: (v) => setState(() {
                          _isRecurring = v;
                          if (!v && _budgetCycle == BudgetCycle.once) {
                            _budgetCycle = BudgetCycle.monthly;
                          }
                        }),
                      ),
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
                    ],
                  ),
                ),
              ),

              // Sticky Save footer so changes save in 1 tap without scrolling
              Container(
                padding: const EdgeInsets.fromLTRB(
                  KeeprSpacing.xl,
                  KeeprSpacing.sm,
                  KeeprSpacing.xl,
                  KeeprSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  border: Border(top: BorderSide(color: colors.borderSubtle)),
                ),
                child: FilledButton(
                  onPressed: _isSaving ? null : () => _save(currency),
                  child: Text(
                    _isEditing
                        ? 'Save changes'
                        : (_isRecurring ? 'Save bill' : 'Create category'),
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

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
import '../../transactions/presentation/quick_add_sheet.dart';

/// Interactive monthly calendar card on Home.
///
/// Shows compact daily expense/income totals and lets users tap any day to log
/// an expense or income directly on that date.
class SpendingCalendarCard extends ConsumerWidget {
  const SpendingCalendarCard({super.key});

  static final DateFormat _monthTitle = DateFormat('MMMM yyyy');
  static const _dayLettersByWeekday = {
    DateTime.monday: 'M',
    DateTime.tuesday: 'T',
    DateTime.wednesday: 'W',
    DateTime.thursday: 'T',
    DateTime.friday: 'F',
    DateTime.saturday: 'S',
    DateTime.sunday: 'S',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final profile = ref.watch(profileStreamProvider).value;
    final monthStart = ref.watch(calendarMonthProvider);
    final monthTxs =
        ref.watch(calendarMonthTransactionsProvider).value ?? const [];

    final weekStartDay = (profile?.weekStartDay ?? DateTime.sunday).clamp(1, 7);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Aggregate daily expense & income totals for the displayed month.
    final expenseByDay = <int, int>{};
    final incomeByDay = <int, int>{};
    final txsByDay = <int, List<TransactionWithCategory>>{};
    var monthExpenseTotal = 0;
    var monthIncomeTotal = 0;

    for (final item in monthTxs) {
      final day = item.transaction.occurredAt.day;
      txsByDay.putIfAbsent(day, () => []).add(item);
      final type = TransactionType.fromStorageKey(item.transaction.entryType);
      if (type == TransactionType.income) {
        monthIncomeTotal += item.transaction.amountCents;
        incomeByDay.update(
          day,
          (v) => v + item.transaction.amountCents,
          ifAbsent: () => item.transaction.amountCents,
        );
      } else {
        monthExpenseTotal += item.transaction.amountCents;
        expenseByDay.update(
          day,
          (v) => v + item.transaction.amountCents,
          ifAbsent: () => item.transaction.amountCents,
        );
      }
    }

    final totalDays = CycleCalculator.daysInMonth(
      monthStart.year,
      monthStart.month,
    );
    final leadingBlanks = (monthStart.weekday - weekStartDay + 7) % 7;
    final cellCount = ((leadingBlanks + totalDays + 6) ~/ 7) * 7;

    final weekdayOrder = List<int>.generate(
      7,
      (i) => ((weekStartDay - 1 + i) % 7) + 1,
    );

    final isCurrentMonth =
        monthStart.year == today.year && monthStart.month == today.month;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KeeprSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top spending/income summary for the displayed month
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPENDING CALENDAR',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        MoneyFormatter.format(
                          monthExpenseTotal,
                          currency,
                          hideBalance: hideBalances,
                        ),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                if (monthIncomeTotal > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KeeprSpacing.sm,
                      vertical: KeeprSpacing.xxs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.positiveContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      hideBalances
                          ? '${MoneyFormatter.format(monthIncomeTotal, currency, hideBalance: true)} in'
                          : '${MoneyFormatter.format(monthIncomeTotal, currency, showPlusSign: true)} in',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.positive,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Month switcher bar (< December 2026 >)
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Previous month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(calendarMonthProvider.notifier).previousMonth(),
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                ),
                Expanded(
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: isCurrentMonth
                          ? null
                          : () => ref
                                .read(calendarMonthProvider.notifier)
                                .setMonth(today),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KeeprSpacing.xs,
                          vertical: KeeprSpacing.xxs,
                        ),
                        child: Text(
                          _monthTitle.format(monthStart),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Next month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(calendarMonthProvider.notifier).nextMonth(),
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.sm),

            // Weekday letters header
            Row(
              children: [
                for (final wd in weekdayOrder)
                  Expanded(
                    child: Center(
                      child: Text(
                        _dayLettersByWeekday[wd] ?? '',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.xs),

            // Day grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.86,
              ),
              itemBuilder: (context, index) {
                final dayNumber = index - leadingBlanks + 1;
                if (dayNumber < 1 || dayNumber > totalDays) {
                  return const SizedBox.shrink();
                }

                final date = DateTime(
                  monthStart.year,
                  monthStart.month,
                  dayNumber,
                );
                final isToday = date == today;
                final isFuture = date.isAfter(today);
                final expCents = expenseByDay[dayNumber] ?? 0;
                final incCents = incomeByDay[dayNumber] ?? 0;
                final dayTxs = txsByDay[dayNumber] ?? const [];

                final semanticsDate = DateFormat('MMMM d').format(date);
                final semanticsAmount = hideBalances
                    ? ''
                    : expCents > 0
                    ? ', spent ${MoneyFormatter.format(expCents, currency)}'
                    : incCents > 0
                    ? ', income ${MoneyFormatter.format(incCents, currency)}'
                    : '';

                return Semantics(
                  button: true,
                  label: '$semanticsDate$semanticsAmount',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (dayTxs.isEmpty) {
                        showQuickAddSheet(context, initialDate: date);
                      } else {
                        _showDayActivitySheet(
                          context,
                          date: date,
                          items: dayTxs,
                          currency: currency,
                          hideBalances: hideBalances,
                        );
                      }
                    },
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.2,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isToday
                              ? theme.colorScheme.primary.withValues(alpha: 0.1)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday
                              ? Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                )
                              : null,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isToday
                                    ? theme.colorScheme.primary
                                    : isFuture
                                    ? colors.textMuted.withValues(alpha: 0.55)
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (expCents > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      MoneyFormatter.formatCompact(
                                        -expCents,
                                        currency,
                                        hideBalance: hideBalances,
                                      ),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontSize: 10,
                                            height: 1.1,
                                            color: colors.softAlert,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                    if (incCents > 0) ...[
                                      const SizedBox(width: 2),
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: colors.positive,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            else if (incCents > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  MoneyFormatter.formatCompact(
                                    incCents,
                                    currency,
                                    hideBalance: hideBalances,
                                    showPlusSign: true,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    height: 1.1,
                                    color: colors.positive,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              )
                            else
                              const SizedBox(height: 11),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: KeeprSpacing.sm),

            // Legend + subtle tap hint
            Wrap(
              spacing: KeeprSpacing.md,
              runSpacing: KeeprSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _LegendDot(color: colors.softAlert, label: 'Expense'),
                _LegendDot(color: colors.positive, label: 'Income'),
                Text(
                  'Tap any day to add',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDayActivitySheet(
    BuildContext context, {
    required DateTime date,
    required List<TransactionWithCategory> items,
    required CurrencyInfo currency,
    required bool hideBalances,
  }) {
    final title = DateFormat('EEE, MMM d, yyyy').format(date);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = sheetContext.keeprColors;
        final brightness = theme.brightness;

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
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        showQuickAddSheet(context, initialDate: date);
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: KeeprSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: colors.borderSubtle),
                    itemBuilder: (_, index) {
                      final item = items[index];
                      final isIncome =
                          TransactionType.fromStorageKey(
                            item.transaction.entryType,
                          ) ==
                          TransactionType.income;
                      final hasNote = item.transaction.note.trim().isNotEmpty;
                      final iconColor = isIncome
                          ? colors.positive
                          : CategoryCatalog.resolveColor(
                              colorKey: item.category.colorKey,
                              colorHex: item.category.colorHex,
                              brightness: brightness,
                            );

                      final tx = item.transaction;
                      final String? planBadge =
                          tx.recurrenceKind == 'subscription'
                          ? 'Sub'
                          : tx.recurrenceKind == 'installment' &&
                                tx.installmentIndex != null &&
                                tx.installmentTotal != null
                          ? '${tx.installmentIndex}/${tx.installmentTotal}'
                          : null;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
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
                                : CategoryCatalog.iconFor(
                                    item.category.iconKey,
                                  ),
                            color: iconColor,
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (planBadge != null) ...[
                              const SizedBox(width: KeeprSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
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
                          isIncome ? 'Income' : item.category.name,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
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
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          showQuickAddSheet(context, existing: item);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: context.keeprColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../models/income_schedule.dart';
import '../theme/keepr_theme.dart';

/// Reusable schedule & custom dates selector supporting:
/// - Daily
/// - Weekly (1 or multiple weekdays, e.g. student Mon/Tue/Fri allowance)
/// - Monthly (starts on 1st or quick pick 15th / 25th / 30th)
/// - Custom (pick any 1, 2, 3, or more dates of the month, e.g. 15 & 30 or 5, 15 & 25)
class BudgetSchedulePicker extends StatelessWidget {
  const BudgetSchedulePicker({
    super.key,
    required this.schedule,
    required this.onChanged,
  });

  final IncomeSchedule schedule;
  final ValueChanged<IncomeSchedule> onChanged;

  static const _weekdays = [
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  void _selectType(IncomeScheduleType nextType) {
    final defaultDays = switch (nextType) {
      IncomeScheduleType.daily => const <int>[],
      IncomeScheduleType.weekly => const [DateTime.monday],
      IncomeScheduleType.monthly => const [1],
      IncomeScheduleType.semiMonthly => const [15, 30],
    };
    onChanged(IncomeSchedule(type: nextType, days: defaultDays));
  }

  void _toggleWeekday(int weekday) {
    final current = List<int>.from(schedule.days);
    if (current.contains(weekday)) {
      if (current.length == 1) return; // Always keep at least 1 active day.
      current.remove(weekday);
    } else {
      current.add(weekday);
      current.sort();
    }
    onChanged(IncomeSchedule(type: IncomeScheduleType.weekly, days: current));
  }

  void _toggleCustomMonthDay(int day) {
    final current = List<int>.from(schedule.days);
    if (current.contains(day)) {
      if (current.length == 1) return; // Always keep at least 1 date selected.
      current.remove(day);
    } else {
      current.add(day);
      current.sort();
    }
    onChanged(
      IncomeSchedule(type: IncomeScheduleType.semiMonthly, days: current),
    );
  }

  bool _matchesDays(List<int> target) {
    final current = schedule.days;
    if (current.length != target.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i] != target[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final type = schedule.type;
    final days = schedule.days;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 4-way budget frequency toggle: Daily | Weekly | Monthly | Custom
        SegmentedButton<IncomeScheduleType>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: IncomeScheduleType.daily,
              label: Text(
                'Daily',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: IncomeScheduleType.weekly,
              label: Text(
                'Weekly',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: IncomeScheduleType.monthly,
              label: Text(
                'Monthly',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: IncomeScheduleType.semiMonthly,
              label: Text(
                'Custom',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          selected: {type},
          onSelectionChanged: (selection) => _selectType(selection.first),
        ),

        if (type == IncomeScheduleType.weekly) ...[
          const SizedBox(height: KeeprSpacing.sm),
          Text(
            'Pick 1 or more days you get money (e.g. Mon, Tue & Fri)',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Wrap(
            spacing: KeeprSpacing.xs,
            runSpacing: KeeprSpacing.xs,
            children: [
              for (final (dayNum, label) in _weekdays)
                FilterChip(
                  key: Key('schedule_weekday_$dayNum'),
                  label: Text(label),
                  selected: days.contains(dayNum),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => _toggleWeekday(dayNum),
                ),
            ],
          ),
        ] else if (type == IncomeScheduleType.monthly) ...[
          const SizedBox(height: KeeprSpacing.sm),
          Text(
            'Starts on day of month',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Wrap(
            spacing: KeeprSpacing.xs,
            runSpacing: KeeprSpacing.xs,
            children: [
              for (final (day, label) in const [
                (1, '1st'),
                (15, '15th'),
                (25, '25th'),
                (30, '30th'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _matchesDays([day]),
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => onChanged(
                    IncomeSchedule(
                      type: IncomeScheduleType.monthly,
                      days: [day],
                    ),
                  ),
                ),
            ],
          ),
        ] else if (type == IncomeScheduleType.semiMonthly) ...[
          const SizedBox(height: KeeprSpacing.sm),
          Text(
            'Tap any date(s) each month (e.g. 15 & 30 or 5, 15 & 25)',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Wrap(
            spacing: KeeprSpacing.xs,
            runSpacing: KeeprSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('15 & 30'),
                selected: _matchesDays(const [15, 30]),
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onChanged(
                  const IncomeSchedule(
                    type: IncomeScheduleType.semiMonthly,
                    days: [15, 30],
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text('1 & 15'),
                selected: _matchesDays(const [1, 15]),
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onChanged(
                  const IncomeSchedule(
                    type: IncomeScheduleType.semiMonthly,
                    days: [1, 15],
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text('5 & 20'),
                selected: _matchesDays(const [5, 20]),
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onChanged(
                  const IncomeSchedule(
                    type: IncomeScheduleType.semiMonthly,
                    days: [5, 20],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: KeeprSpacing.xs),
          _MonthDayGrid(
            selectedDays: days,
            onToggleDay: _toggleCustomMonthDay,
          ),
        ],
      ],
    );
  }
}

class _MonthDayGrid extends StatelessWidget {
  const _MonthDayGrid({
    required this.selectedDays,
    required this.onToggleDay,
  });

  final List<int> selectedDays;
  final ValueChanged<int> onToggleDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var d = 1; d <= 31; d++)
          InkWell(
            key: Key('schedule_month_day_$d'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => onToggleDay(d),
            child: Container(
              width: 38,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selectedDays.contains(d)
                    ? theme.colorScheme.primary
                    : colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$d',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selectedDays.contains(d)
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                  fontWeight: selectedDays.contains(d)
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

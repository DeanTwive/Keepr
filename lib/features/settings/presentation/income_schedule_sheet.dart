import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/income_schedule.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';

/// Opens a clean bottom sheet for users to choose when their income arrives
/// (e.g. Every 15 & 30, Every 30, Every day, Every week, or custom dates).
Future<void> showIncomeScheduleSheet(
  BuildContext context, {
  required IncomeSchedule initial,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _IncomeScheduleSheet(initial: initial),
  );
}

class _IncomeScheduleSheet extends ConsumerStatefulWidget {
  const _IncomeScheduleSheet({required this.initial});

  final IncomeSchedule initial;

  @override
  ConsumerState<_IncomeScheduleSheet> createState() =>
      _IncomeScheduleSheetState();
}

class _IncomeScheduleSheetState extends ConsumerState<_IncomeScheduleSheet> {
  static const _weekdays = [
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  late IncomeScheduleType _type;
  late List<int> _days;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initial.type;
    _days = List<int>.from(widget.initial.days);
  }

  IncomeSchedule get _currentSchedule => IncomeSchedule(
    type: _type,
    days: List<int>.from(_days),
  );

  void _applyPreset(IncomeScheduleType type, List<int> days) {
    setState(() {
      _type = type;
      _days = List<int>.from(days);
    });
  }

  void _toggleDayOfMonth(int day) {
    setState(() {
      if (_type == IncomeScheduleType.monthly) {
        _days = [day];
        return;
      }
      // Semi-monthly: keep up to 2 distinct sorted days.
      if (_days.contains(day)) {
        if (_days.length > 1) {
          _days.remove(day);
        }
      } else {
        if (_days.length >= 2) {
          _days.removeAt(0);
        }
        _days.add(day);
        _days.sort();
      }
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final schedule = _currentSchedule;
      final primaryDay =
          (schedule.type == IncomeScheduleType.monthly ||
                  schedule.type == IncomeScheduleType.semiMonthly) &&
              schedule.days.isNotEmpty
          ? schedule.days.first
          : 1;
      await ref.read(databaseProvider).updateProfile(
            incomeScheduleType: schedule.type.storageKey,
            incomeScheduleDays: schedule.toDaysCsv(),
            paydayDayOfMonth: primaryDay,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final preview = _currentSchedule;

    return SafeArea(
      top: false,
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
              'Income / Payday schedule',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xxs),
            Text(
              'Choose when your income usually arrives.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
              ),
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Popular 1-tap presets
            Text(
              'Quick picks',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Wrap(
              spacing: KeeprSpacing.xs,
              runSpacing: KeeprSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('Every 15 & 30'),
                  selected:
                      _type == IncomeScheduleType.semiMonthly &&
                      _days.length == 2 &&
                      _days[0] == 15 &&
                      _days[1] == 30,
                  onSelected: (_) =>
                      _applyPreset(IncomeScheduleType.semiMonthly, [15, 30]),
                ),
                ChoiceChip(
                  label: const Text('Every 30'),
                  selected:
                      _type == IncomeScheduleType.monthly &&
                      _days.length == 1 &&
                      _days.first == 30,
                  onSelected: (_) =>
                      _applyPreset(IncomeScheduleType.monthly, [30]),
                ),
                ChoiceChip(
                  label: const Text('Every 1st'),
                  selected:
                      _type == IncomeScheduleType.monthly &&
                      _days.length == 1 &&
                      _days.first == 1,
                  onSelected: (_) =>
                      _applyPreset(IncomeScheduleType.monthly, [1]),
                ),
                ChoiceChip(
                  label: const Text('Every week'),
                  selected: _type == IncomeScheduleType.weekly,
                  onSelected: (_) => _applyPreset(
                    IncomeScheduleType.weekly,
                    [_type == IncomeScheduleType.weekly && _days.isNotEmpty
                        ? _days.first
                        : DateTime.friday],
                  ),
                ),
                ChoiceChip(
                  label: const Text('Every day'),
                  selected: _type == IncomeScheduleType.daily,
                  onSelected: (_) =>
                      _applyPreset(IncomeScheduleType.daily, const []),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Frequency selector
            Text(
              'Frequency',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            SegmentedButton<IncomeScheduleType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: IncomeScheduleType.daily,
                  label: Text('Daily'),
                ),
                ButtonSegment(
                  value: IncomeScheduleType.weekly,
                  label: Text('Weekly'),
                ),
                ButtonSegment(
                  value: IncomeScheduleType.semiMonthly,
                  label: Text('2x/mo'),
                ),
                ButtonSegment(
                  value: IncomeScheduleType.monthly,
                  label: Text('Monthly'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) {
                final next = s.first;
                setState(() {
                  _type = next;
                  _days = switch (next) {
                    IncomeScheduleType.daily => [],
                    IncomeScheduleType.weekly => [DateTime.friday],
                    IncomeScheduleType.semiMonthly => [15, 30],
                    IncomeScheduleType.monthly => [30],
                  };
                });
              },
            ),

            if (_type == IncomeScheduleType.weekly) ...[
              const SizedBox(height: KeeprSpacing.md),
              Text(
                'Payday weekday',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Wrap(
                spacing: KeeprSpacing.xs,
                runSpacing: KeeprSpacing.xs,
                children: [
                  for (final (dayNum, label) in _weekdays)
                    ChoiceChip(
                      label: Text(label),
                      selected: _days.isNotEmpty && _days.first == dayNum,
                      onSelected: (_) => setState(() => _days = [dayNum]),
                    ),
                ],
              ),
            ] else if (_type == IncomeScheduleType.monthly ||
                _type == IncomeScheduleType.semiMonthly) ...[
              const SizedBox(height: KeeprSpacing.md),
              Text(
                _type == IncomeScheduleType.semiMonthly
                    ? 'Pick 2 paydays of the month'
                    : 'Pick your payday of the month',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: KeeprSpacing.xs),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var d = 1; d <= 31; d++)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _toggleDayOfMonth(d),
                      child: Container(
                        width: 40,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _days.contains(d)
                              ? theme.colorScheme.primary
                              : colors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$d',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: _days.contains(d)
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                            fontWeight: _days.contains(d)
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: KeeprSpacing.md),

            // Live preview banner
            Container(
              padding: const EdgeInsets.all(KeeprSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: KeeprSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preview.describe(),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          preview.nextPaydaySummary(DateTime.now()),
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
            const SizedBox(height: KeeprSpacing.lg),

            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: const Text('Save income schedule'),
            ),
          ],
        ),
      ),
    );
  }
}

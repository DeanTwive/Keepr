import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/cycle_calculator.dart';
import '../../../core/widgets/keepr_widgets.dart';
import 'jar_dialogs.dart';

/// Offline Keep Jars (Named Savings Goals) with micro-milestones and clear
/// "+ Add money" actions.
class KeepJarsScreen extends ConsumerWidget {
  const KeepJarsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jarsAsync = ref.watch(jarsStreamProvider);
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keep Jars'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => showJarEditorSheet(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('New jar'),
          ),
          const SizedBox(width: KeeprSpacing.md),
        ],
      ),
      body: jarsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(KeeprSpacing.xl),
            child: KeeprEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load Keep Jars',
              message: '$err',
            ),
          ),
        ),
        data: (jars) {
          if (jars.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(KeeprSpacing.md),
              children: [
                KeeprEmptyState(
                  icon: Icons.savings_rounded,
                  title: 'Give your savings a name',
                  message:
                      'Named Keep Jars make future goals tangible—like an emergency cushion, a trip, or new gear.',
                  actionLabel: 'Create first Keep Jar',
                  onAction: () => showJarEditorSheet(context),
                ),
              ],
            );
          }

          final totalSavedCents = jars.fold<int>(
            0,
            (sum, jar) => sum + jar.savedCents,
          );
          final totalTargetCents = jars.fold<int>(
            0,
            (sum, jar) => sum + jar.targetCents,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              KeeprSpacing.md,
              KeeprSpacing.xs,
              KeeprSpacing.md,
              104,
            ),
            children: [
              // Calm total kept summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(KeeprSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total saved across ${jars.length} ${jars.length == 1 ? 'jar' : 'jars'}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: context.keeprColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.xxs),
                      Text(
                        MoneyFormatter.format(
                          totalSavedCents,
                          currency,
                          hideBalance: hideBalances,
                        ),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                      ),
                      const SizedBox(height: KeeprSpacing.xxs),
                      Text(
                        'Goal total: ${MoneyFormatter.format(totalTargetCents, currency, hideBalance: hideBalances)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.keeprColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: KeeprSpacing.md),
              for (final jar in jars) ...[
                _KeepJarCard(
                  jar: jar,
                  currency: currency,
                  hideBalances: hideBalances,
                  onAddMoney: () => showAddMoneyToJarSheet(context, jar: jar),
                  onEdit: () => showJarEditorSheet(context, existing: jar),
                ),
                const SizedBox(height: KeeprSpacing.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _KeepJarCard extends StatelessWidget {
  const _KeepJarCard({
    required this.jar,
    required this.currency,
    required this.hideBalances,
    required this.onAddMoney,
    required this.onEdit,
  });

  static final DateFormat _targetFormat = DateFormat('MMM d, yyyy');

  final KeepJar jar;
  final CurrencyInfo currency;
  final bool hideBalances;
  final VoidCallback onAddMoney;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final accent = CategoryCatalog.colorFor(jar.colorKey, brightness);

    final ratio = jar.targetCents > 0
        ? (jar.savedCents / jar.targetCents).clamp(0.0, 1.0)
        : 0.0;
    final percent = (ratio * 100).round();
    final remainingCents = (jar.targetCents - jar.savedCents).clamp(
      0,
      jar.targetCents,
    );

    final dailyHelperCents = CycleCalculator.calculateJarDailyHelperCents(
      targetCents: jar.targetCents,
      savedCents: jar.savedCents,
      targetDate: jar.targetDate,
      now: DateTime.now(),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KeeprSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 5,
                        backgroundColor: colors.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                      Icon(
                        CategoryCatalog.iconFor(jar.iconKey),
                        color: accent,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: KeeprSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jar.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${MoneyFormatter.format(jar.savedCents, currency, hideBalance: hideBalances)} saved of ${MoneyFormatter.format(jar.targetCents, currency, hideBalance: hideBalances)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  '$percent%',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.sm),

            // Endowed progress micro-milestones + pace helper
            Wrap(
              spacing: KeeprSpacing.xs,
              runSpacing: KeeprSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final milestone in [25, 50, 75, 100])
                  _MilestonePill(
                    label: '$milestone%',
                    reached: percent >= milestone,
                    accent: accent,
                  ),
                if (percent >= 100)
                  Text(
                    'Goal reached!',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.positive,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (dailyHelperCents > 0)
                  Text(
                    'Save ${MoneyFormatter.format(dailyHelperCents, currency, hideBalance: hideBalances)}/day',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (jar.targetDate != null)
                  Text(
                    'By ${_targetFormat.format(jar.targetDate!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  )
                else
                  Text(
                    '${MoneyFormatter.format(remainingCents, currency, hideBalance: hideBalances)} to go',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Clear, unmistakable bottom action bar: "+ Add money" + "Edit"
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onAddMoney,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add money'),
                  ),
                ),
                const SizedBox(width: KeeprSpacing.xs),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestonePill extends StatelessWidget {
  const _MilestonePill({
    required this.label,
    required this.reached,
    required this.accent,
  });

  final String label;
  final bool reached;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.keeprColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KeeprSpacing.xs,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: reached ? accent.withValues(alpha: 0.16) : colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: reached ? accent : colors.textMuted,
          fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/budget_cycle.dart';
import '../models/currency_info.dart';
import '../theme/keepr_theme.dart';
import '../utils/cycle_calculator.dart';

/// Official minimalist keepr brand mark loaded from bundled local assets.
class KeeprLogo extends StatelessWidget {
  const KeeprLogo({
    super.key,
    this.size = 36,
    this.borderRadius,
  });

  static const String assetPath = 'assets/images/keepr_logo.png';

  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.26);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (size * dpr).ceil().clamp(256, 1024);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        cacheWidth: cachePx,
        cacheHeight: cachePx,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        isAntiAlias: true,
        semanticLabel: 'keepr logo',
        errorBuilder: (context, _, _) => Container(
          width: size,
          height: size,
          color: KeeprTheme.defaultSeedColor,
          alignment: Alignment.center,
          child: Text(
            'k',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.58,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

/// Consistent section header with optional trailing action button.
class KeeprSectionHeader extends StatelessWidget {
  const KeeprSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.keeprColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Calm, zero-guilt empty state placeholder with an optional action button.
class KeeprEmptyState extends StatelessWidget {
  const KeeprEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(KeeprSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.onPrimaryContainer,
              size: 26,
            ),
          ),
          const SizedBox(height: KeeprSpacing.md),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.textMuted,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: KeeprSpacing.lg),
            FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Prominent, calm warning card shown whenever expenses or planned bills exceed
/// the user's configured budget.
class OverBudgetWarningBanner extends StatelessWidget {
  const OverBudgetWarningBanner({
    super.key,
    required this.summary,
    required this.cycle,
    required this.currency,
    required this.hideBalances,
    this.actionLabel,
    this.onAction,
  });

  final SafeToSpendSummary summary;
  final BudgetCycle cycle;
  final CurrencyInfo currency;
  final bool hideBalances;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (!summary.isOverBudget && !summary.isPlannedOverBudget) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = context.keeprColors;

    final String title;
    final String body;
    final budgetText = MoneyFormatter.format(
      summary.totalBudgetCents,
      currency,
      hideBalance: hideBalances,
    );

    if (summary.isOverBudget) {
      final overText = MoneyFormatter.format(
        summary.overBudgetByCents,
        currency,
        hideBalance: hideBalances,
      );
      title = 'Over budget by $overText';
      if (summary.isRecurringOverBudget && summary.totalSpentCents == 0) {
        final reservedText = MoneyFormatter.format(
          summary.recurringBillsBudgetCents + summary.jarBudgetReserveCents,
          currency,
          hideBalance: hideBalances,
        );
        final what = summary.jarBudgetReserveCents > 0 &&
                summary.recurringBillsBudgetCents > 0
            ? 'fixed bills and jar budgets'
            : summary.jarBudgetReserveCents > 0
            ? 'jar budgets'
            : 'fixed bills';
        body =
            'Your $what ($reservedText) are higher than your ${cycle.label.toLowerCase()} budget ($budgetText). Raise your budget or lower a limit.';
      } else if (summary.totalReservedCents > 0) {
        final spentText = MoneyFormatter.format(
          summary.totalSpentCents,
          currency,
          hideBalance: hideBalances,
        );
        final reservedText = MoneyFormatter.format(
          summary.totalReservedCents,
          currency,
          hideBalance: hideBalances,
        );
        body =
            'Your spending ($spentText) plus amounts set aside ($reservedText) exceed your $budgetText ${cycle.label.toLowerCase()} budget.';
      } else {
        final spentText = MoneyFormatter.format(
          summary.totalSpentCents,
          currency,
          hideBalance: hideBalances,
        );
        body =
            'You have spent $spentText, which is $overText above your $budgetText ${cycle.label.toLowerCase()} budget.';
      }
    } else {
      final plannedOverText = MoneyFormatter.format(
        summary.plannedOverByCents,
        currency,
        hideBalance: hideBalances,
      );
      final plannedText = MoneyFormatter.format(
        summary.plannedCategoryLimitsCents,
        currency,
        hideBalance: hideBalances,
      );
      title = 'Planned limits exceed budget by $plannedOverText';
      body =
          'Your category limits add up to $plannedText, above your $budgetText ${cycle.label.toLowerCase()} budget.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(KeeprSpacing.md),
      decoration: BoxDecoration(
        color: colors.softAlertContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.softAlert.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.softAlert.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: colors.softAlert,
              size: 22,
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
                    color: colors.softAlert,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    height: 1.4,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: KeeprSpacing.sm),
                  FilledButton.tonal(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.softAlert.withValues(alpha: 0.18),
                      foregroundColor: colors.softAlert,
                      minimumSize: const Size(48, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: KeeprSpacing.md,
                      ),
                    ),
                    child: Text(actionLabel!),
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

/// Modal bottom sheet to pick from all supported offline currencies.
Future<CurrencyInfo?> showCurrencyPickerSheet(
  BuildContext context, {
  required String selectedCode,
}) {
  return showModalBottomSheet<CurrencyInfo>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          final colors = context.keeprColors;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KeeprSpacing.xl,
                  KeeprSpacing.xs,
                  KeeprSpacing.xl,
                  KeeprSpacing.md,
                ),
                child: Row(
                  children: [
                    Text(
                      'Choose currency',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      KeeprSpacing.md,
                      0,
                      KeeprSpacing.md,
                      KeeprSpacing.xl,
                    ),
                  itemCount: CurrencyCatalog.supported.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: KeeprSpacing.xs),
                  itemBuilder: (context, index) {
                    final currency = CurrencyCatalog.supported[index];
                    final isSelected = currency.code == selectedCode;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : colors.borderSubtle,
                        ),
                      ),
                      tileColor: isSelected
                          ? Theme.of(context).colorScheme.primaryContainer
                                .withValues(alpha: 0.45)
                          : colors.surfaceElevated,
                      leading: CircleAvatar(
                        backgroundColor: colors.surfaceSubtle,
                        child: Text(
                          currency.symbol,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      title: Text(
                        currency.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        currency.supportsDecimals
                            ? currency.code
                            : '${currency.code} • Whole units',
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(currency),
                    );
                  },
                ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

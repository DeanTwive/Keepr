import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/budget_cycle.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/widgets/keepr_widgets.dart';

/// 100% offline settings, preferences, and local JSON backup screen (no sign-in).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _weekdayNames = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileStreamProvider).value;
    final currency = ref.watch(currencyProvider);
    final hideBalances = ref.watch(hideBalancesProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colors = context.keeprColors;

    final defaultCycle = BudgetCycle.fromStorageKey(profile?.defaultCycle);
    final weekStart = profile?.weekStartDay ?? DateTime.monday;
    final payday = profile?.paydayDayOfMonth ?? 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          KeeprSpacing.md,
          KeeprSpacing.xs,
          KeeprSpacing.md,
          104,
        ),
        children: [
          // Offline-first reassurance card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(KeeprSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: colors.positiveContainer,
                    child: Icon(
                      Icons.phone_android_rounded,
                      color: colors.positive,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '100% On-Device Storage',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: KeeprSpacing.xxs),
                        Text(
                          'No sign-in required. Every transaction, budget, and Keep Jar is stored privately inside SQLite on your phone.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colors.textMuted,
                                height: 1.4,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: KeeprSpacing.xl),

          // Preferences
          const KeeprSectionHeader(title: 'Preferences'),
          const SizedBox(height: KeeprSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Display name'),
                  subtitle: Text(
                    (profile?.name.trim().isNotEmpty ?? false)
                        ? profile!.name
                        : 'Not set',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editName(
                    context,
                    ref,
                    currentName: profile?.name ?? '',
                  ),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Currency'),
                  subtitle: Text('${currency.symbol} ${currency.name} (${currency.code})'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final picked = await showCurrencyPickerSheet(
                      context,
                      selectedCode: currency.code,
                    );
                    if (picked != null) {
                      await ref
                          .read(databaseProvider)
                          .updateProfile(currencyCode: picked.code);
                    }
                  },
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.calendar_view_week_outlined),
                  title: const Text('Default cycle'),
                  subtitle: Text(defaultCycle.label),
                  trailing: DropdownButton<BudgetCycle>(
                    value: defaultCycle,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: BudgetCycle.daily,
                        child: Text('Daily'),
                      ),
                      DropdownMenuItem(
                        value: BudgetCycle.weekly,
                        child: Text('Weekly'),
                      ),
                      DropdownMenuItem(
                        value: BudgetCycle.monthly,
                        child: Text('Monthly'),
                      ),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      await ref
                          .read(databaseProvider)
                          .updateProfile(defaultCycle: value);
                      ref
                          .read(selectedCycleOverrideProvider.notifier)
                          .resetToProfileDefault();
                    },
                  ),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.today_outlined),
                  title: const Text('Week starts on'),
                  trailing: DropdownButton<int>(
                    value: weekStart.clamp(1, 7),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final entry in _weekdayNames.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      await ref
                          .read(databaseProvider)
                          .updateProfile(weekStartDay: value);
                    },
                  ),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.event_repeat_outlined),
                  title: const Text('Monthly cycle start / payday'),
                  trailing: DropdownButton<int>(
                    value: payday.clamp(1, 31),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('Day $d')),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      await ref
                          .read(databaseProvider)
                          .updateProfile(paydayDayOfMonth: value);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: KeeprSpacing.xl),

          // Display & Privacy
          const KeeprSectionHeader(title: 'Display & privacy'),
          const SizedBox(height: KeeprSpacing.xs),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Hide balances'),
                  subtitle: const Text('Mask amounts in public spaces'),
                  value: hideBalances,
                  onChanged: (value) => ref
                      .read(databaseProvider)
                      .updateProfile(hideBalances: value),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                Padding(
                  padding: const EdgeInsets.all(KeeprSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Appearance',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: KeeprSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (s) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(s.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: KeeprSpacing.xl),

          // Offline backup & reset
          const KeeprSectionHeader(
            title: 'Local backup',
            subtitle: 'Export or restore your offline SQLite data as JSON',
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export JSON backup'),
                  subtitle: const Text('Copy full local snapshot to clipboard'),
                  onTap: () => _exportBackup(context, ref),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Restore from JSON backup'),
                  subtitle: const Text('Paste a previously exported backup'),
                  onTap: () => _importBackup(context, ref),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: Icon(
                    Icons.delete_sweep_outlined,
                    color: colors.softAlert,
                  ),
                  title: Text(
                    'Reset all on-device data',
                    style: TextStyle(color: colors.softAlert),
                  ),
                  subtitle: const Text(
                    'Clears transactions, budgets, and Keep Jars',
                  ),
                  onTap: () => _confirmReset(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref, {
    required String currentName,
  }) async {
    final controller = TextEditingController(text: currentName);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Display name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Your first name'),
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
      ),
    );

    if (saved == true) {
      await ref.read(databaseProvider).updateProfile(name: controller.text);
    }
    controller.dispose();
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final json = await ref.read(databaseProvider).exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Offline JSON backup copied to clipboard.'),
      ),
    );
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore JSON backup'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste your exported keepr JSON here',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      try {
        await ref.read(databaseProvider).importBackupJson(controller.text);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Local backup restored.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not restore backup: $e')),
          );
        }
      }
    }
    controller.dispose();
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset local data?'),
        content: const Text(
          'This removes all transactions, budgets, and Keep Jars stored on this phone. This cannot be undone unless you exported a JSON backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.keeprColors.softAlert,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(databaseProvider).resetAllLocalData();
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
    }
  }
}

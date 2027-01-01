import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_version.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/income_schedule.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/jar_photo_storage.dart';
import '../../../core/widgets/keepr_widgets.dart';
import '../../onboarding/providers/onboarding_flow_provider.dart';
import 'income_schedule_sheet.dart';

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
    final seedColor = ref.watch(themeSeedColorProvider);
    final colors = context.keeprColors;

    final isDefaultGreen =
        seedColor.toARGB32() == KeeprTheme.defaultColorValue;

    final defaultCycle = BudgetCycle.fromStorageKey(profile?.defaultCycle);
    final weekStart = profile?.weekStartDay ?? DateTime.monday;
    final incomeSchedule = IncomeSchedule.fromStorage(
      typeKey: profile?.incomeScheduleType,
      daysCsv: profile?.incomeScheduleDays,
      fallbackDay: profile?.paydayDayOfMonth ?? 1,
    );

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
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Private & saved on your device',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: KeeprSpacing.xxs),
                        Text(
                          'Your data stays privately on your phone and works completely offline — no account or internet needed. Whenever you want extra peace of mind, you can save a backup below.',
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

          // Display & Privacy (placed right near the top for quick theme switching)
          const KeeprSectionHeader(title: 'Display & theme'),
          const SizedBox(height: KeeprSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: seedColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                  title: const Text('Theme color'),
                  subtitle: Text(
                    isDefaultGreen
                        ? 'Keepr Green (Default)'
                        : 'Custom color (#${(seedColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()})',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showThemeColorSheet(context, ref, seedColor),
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
                          onSelectionChanged: (s) async {
                            final picked = s.first;
                            ref
                                .read(themeModeOverrideProvider.notifier)
                                .setThemeMode(picked);
                            await ref.read(databaseProvider).updateProfile(
                                  themeModeName: switch (picked) {
                                    ThemeMode.light => 'light',
                                    ThemeMode.dark => 'dark',
                                    ThemeMode.system => 'system',
                                  },
                                );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Hide balances'),
                  subtitle: const Text('Mask amounts in public spaces'),
                  value: hideBalances,
                  onChanged: (value) => ref
                      .read(databaseProvider)
                      .updateProfile(hideBalances: value),
                ),
              ],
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
                  title: const Text('Income / Payday schedule'),
                  subtitle: Text(
                    '${incomeSchedule.describe()} • ${incomeSchedule.nextPaydaySummary(DateTime.now())}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showIncomeScheduleSheet(
                    context,
                    initial: incomeSchedule,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: KeeprSpacing.xl),

          // Offline backup & reset
          const KeeprSectionHeader(
            title: 'Backup & restore',
            subtitle: 'Optional copy of your data for safekeeping',
          ),
          const SizedBox(height: KeeprSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Save a backup copy'),
                  subtitle: const Text(
                    'Copy your data to paste into Notes, Files, or Drive',
                  ),
                  onTap: () => _exportBackup(context, ref),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Restore from a backup'),
                  subtitle: const Text('Paste a previously saved backup copy'),
                  onTap: () => _importBackup(context, ref),
                ),
                Divider(height: 1, color: colors.borderSubtle),
                ListTile(
                  key: const Key('settings_replay_onboarding'),
                  leading: const Icon(Icons.replay_rounded),
                  title: const Text('Replay onboarding tour'),
                  subtitle: const Text(
                    'Walk through the welcome carousel, tour, and first-budget setup',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await ref
                        .read(databaseProvider)
                        .resetOnboardingForReplay();
                    ref
                        .read(onboardingStageProvider.notifier)
                        .startCarousel();
                  },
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
          const SizedBox(height: KeeprSpacing.xl),

          // App version footer
          Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(
                    text: '${AppVersion.appName} ${AppVersion.displayLabel}',
                  ),
                );
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Copied version (${AppVersion.displayLabel}).',
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.md,
                  vertical: KeeprSpacing.xs,
                ),
                child: Column(
                  children: [
                    const KeeprLogo(size: 34),
                    const SizedBox(height: KeeprSpacing.xs),
                    Text(
                      '${AppVersion.appName} ${AppVersion.displayLabel}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Offline-first • Keep Room',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.textMuted.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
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
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextPromptDialog(
        title: 'Display name',
        initialValue: currentName,
        hintText: 'Your first name',
        confirmLabel: 'Save',
        textCapitalization: TextCapitalization.words,
      ),
    );
    if (result != null) {
      await ref.read(databaseProvider).updateProfile(name: result);
    }
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final json = await ref.read(databaseProvider).exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Backup copy copied to your clipboard.'),
      ),
    );
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final pasted = await showDialog<String>(
      context: context,
      builder: (_) => const _TextPromptDialog(
        title: 'Restore from a backup',
        initialValue: '',
        hintText: 'Paste your saved keepr backup here',
        confirmLabel: 'Restore',
        maxLines: 6,
      ),
    );

    if (pasted != null && pasted.trim().isNotEmpty) {
      try {
        await ref.read(databaseProvider).importBackupJson(pasted);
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
  }

  Future<void> _showThemeColorSheet(
    BuildContext context,
    WidgetRef ref,
    Color currentColor,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ThemeColorPickerSheet(initialColor: currentColor),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset local data?'),
        content: const Text(
          'This removes all transactions, budgets, and Keep Jars stored on this device. This cannot be undone unless you saved a backup copy.',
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
      await JarPhotoStorage.clearAll();
      ref.read(selectedCycleOverrideProvider.notifier).resetToProfileDefault();
    }
  }
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.initialValue,
    required this.hintText,
    required this.confirmLabel,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
  });

  final String title;
  final String initialValue;
  final String hintText;
  final String confirmLabel;
  final int maxLines;
  final TextCapitalization textCapitalization;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: widget.maxLines,
        textCapitalization: widget.textCapitalization,
        decoration: InputDecoration(hintText: widget.hintText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ThemeColorPickerSheet extends ConsumerStatefulWidget {
  const _ThemeColorPickerSheet({required this.initialColor});

  final Color initialColor;

  @override
  ConsumerState<_ThemeColorPickerSheet> createState() =>
      _ThemeColorPickerSheetState();
}

class _ThemeColorPickerSheetState
    extends ConsumerState<_ThemeColorPickerSheet> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
  }

  Color get _selectedColor => _hsv.toColor();

  Future<void> _applyColor(Color color) async {
    await ref.read(databaseProvider).updateProfile(
          themeColorValue: color.toARGB32(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final selected = _selectedColor;
    final hex = (selected.toARGB32() & 0xFFFFFF)
        .toRadixString(16)
        .padLeft(6, '0')
        .toUpperCase();
    final isDefault = selected.toARGB32() == KeeprTheme.defaultColorValue;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Customize theme color',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!isDefault)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _hsv = HSVColor.fromColor(KeeprTheme.defaultSeedColor);
                      });
                      _applyColor(KeeprTheme.defaultSeedColor);
                    },
                    child: const Text('Reset green'),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.xxs),
            Text(
              'Pick a preset or tune any custom color you like. Saved locally on your phone.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
              ),
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Live color preview bar
            Container(
              padding: const EdgeInsets.all(KeeprSpacing.md),
              decoration: BoxDecoration(
                color: selected.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.25 : 0.14,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.palette_rounded,
                      color: CategoryCatalog.inkOn(selected),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: KeeprSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDefault ? 'Keepr Green (Default)' : 'Custom Accent',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '#$hex',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KeeprSpacing.md),

            // Curated quick presets
            Text(
              'Presets',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            Wrap(
              spacing: KeeprSpacing.sm,
              runSpacing: KeeprSpacing.sm,
              children: [
                for (final preset in KeeprTheme.presets)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      setState(() {
                        _hsv = HSVColor.fromColor(preset.color);
                      });
                      _applyColor(preset.color);
                    },
                    child: Tooltip(
                      message: preset.isDefault
                          ? '${preset.name} (Default)'
                          : preset.name,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: preset.color,
                          shape: BoxShape.circle,
                          border:
                              selected.toARGB32() == preset.color.toARGB32()
                              ? Border.all(
                                  color: theme.colorScheme.onSurface,
                                  width: 3,
                                )
                              : null,
                        ),
                        child:
                            selected.toARGB32() == preset.color.toARGB32()
                            ? Icon(
                                Icons.check_rounded,
                                color: CategoryCatalog.inkOn(preset.color),
                                size: 20,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: KeeprSpacing.lg),

            // Visual 2D Color Pad + Rainbow Hue Bar (tap or drag anywhere!)
            Text(
              'Tap or drag to pick any color',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: KeeprSpacing.xs),
            _VisualColorPad(
              hsv: _hsv,
              onChanged: (next) => setState(() => _hsv = next),
              onChangeEnd: () => _applyColor(_selectedColor),
            ),
            const SizedBox(height: KeeprSpacing.sm),
            _RainbowHueBar(
              hue: _hsv.hue,
              onChanged: (hue) => setState(() => _hsv = _hsv.withHue(hue)),
              onChangeEnd: () => _applyColor(_selectedColor),
            ),
            const SizedBox(height: KeeprSpacing.lg),
            FilledButton(
              onPressed: () async {
                await _applyColor(selected);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive 2D Saturation × Brightness color picker pad.
class _VisualColorPad extends StatelessWidget {
  const _VisualColorPad({
    required this.hsv,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final HSVColor hsv;
  final ValueChanged<HSVColor> onChanged;
  final VoidCallback onChangeEnd;

  void _updateFromLocalOffset(Offset pos, Size size) {
    final s = (pos.dx / size.width).clamp(0.05, 1.0);
    final v = (1.0 - (pos.dy / size.height)).clamp(0.18, 0.95);
    onChanged(hsv.withSaturation(s).withValue(v));
  }

  @override
  Widget build(BuildContext context) {
    final pureHueColor = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const height = 160.0;
        final size = Size(width, height);
        final thumbX = (hsv.saturation * width).clamp(12.0, width - 12.0);
        final thumbY = ((1.0 - hsv.value) * height).clamp(12.0, height - 12.0);

        return GestureDetector(
          onPanDown: (d) => _updateFromLocalOffset(d.localPosition, size),
          onPanUpdate: (d) => _updateFromLocalOffset(d.localPosition, size),
          onPanEnd: (_) => onChangeEnd(),
          onTapUp: (d) {
            _updateFromLocalOffset(d.localPosition, size);
            onChangeEnd();
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  // Base saturation gradient (white -> pure hue)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.white, pureHueColor],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                  // Vertical value/darkness overlay (transparent -> black)
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black],
                      ),
                    ),
                    child: SizedBox.expand(),
                  ),
                  // Draggable selection reticle
                  Positioned(
                    left: thumbX - 12,
                    top: thumbY - 12,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: hsv.toColor(),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black38,
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Interactive rainbow hue spectrum bar.
class _RainbowHueBar extends StatelessWidget {
  const _RainbowHueBar({
    required this.hue,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double hue;
  final ValueChanged<double> onChanged;
  final VoidCallback onChangeEnd;

  static const _rainbowColors = [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  void _updateFromX(double dx, double width) {
    final nextHue = ((dx / width).clamp(0.0, 1.0)) * 360.0;
    onChanged(nextHue);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const height = 28.0;
        final thumbX = ((hue / 360.0) * width).clamp(12.0, width - 12.0);

        return GestureDetector(
          onPanDown: (d) => _updateFromX(d.localPosition.dx, width),
          onPanUpdate: (d) => _updateFromX(d.localPosition.dx, width),
          onPanEnd: (_) => onChangeEnd(),
          onTapUp: (d) {
            _updateFromX(d.localPosition.dx, width);
            onChangeEnd();
          },
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: _rainbowColors),
                    ),
                    child: SizedBox(width: double.infinity, height: 18),
                  ),
                ),
                Positioned(
                  left: thumbX - 12,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: HSVColor.fromAHSV(1, hue, 1, 1).toColor(),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Colors.black38, blurRadius: 5),
                      ],
                    ),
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

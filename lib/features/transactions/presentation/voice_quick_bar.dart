import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/budget_cycle.dart';
import '../../../core/models/currency_info.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/voice_input_service.dart';
import '../../../core/theme/category_catalog.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/utils/voice_entry_parser.dart';
import '../../jars/presentation/milestone_celebration_dialog.dart';

/// How [VoiceQuickBar] behaves when the user taps "Go" or "+".
enum VoiceQuickBarMode {
  /// Used on the Home dashboard: saves directly to SQLite with Undo/milestone
  /// feedback, plus offers a "+" button to open the full Quick Add sheet.
  standalone,

  /// Used inside the Quick Add sheet: fills the sheet fields live and also
  /// lets the user tap "Go" to apply & save immediately.
  embedded,
}

/// Conversational AI-style voice + text entry bar for fast lazy logging.
///
/// Users can tap the mic and speak naturally (e.g., "Spent 150 on lunch",
/// "Got 15k salary", "Save 500 to Japan") or type directly. The bar parses
/// everything 100% offline, shows a clear preview, and lets the user tap
/// **Go** to add it immediately or **Speak again** to re-record.
class VoiceQuickBar extends ConsumerStatefulWidget {
  const VoiceQuickBar({
    super.key,
    this.mode = VoiceQuickBarMode.standalone,
    this.onOpenManualQuickAdd,
    this.onOpenDetailsWithParsed,
    this.onParsedUpdated,
    this.onDirectSaveFromEmbedded,
  });

  final VoiceQuickBarMode mode;

  /// Called when the leading "+" icon is tapped in [VoiceQuickBarMode.standalone].
  final VoidCallback? onOpenManualQuickAdd;

  /// Called when "Edit" is tapped in standalone mode so the user can fine-tune
  /// the parsed entry in [QuickAddSheet].
  final ValueChanged<ParsedVoiceEntry>? onOpenDetailsWithParsed;

  /// Called in [VoiceQuickBarMode.embedded] whenever the parsed entry changes
  /// so the parent Quick Add sheet can mirror the fields automatically.
  final ValueChanged<ParsedVoiceEntry>? onParsedUpdated;

  /// Called in [VoiceQuickBarMode.embedded] when the user taps "Go" to commit.
  final Future<void> Function(ParsedVoiceEntry entry)? onDirectSaveFromEmbedded;

  @override
  ConsumerState<VoiceQuickBar> createState() => _VoiceQuickBarState();
}

class _VoiceQuickBarState extends ConsumerState<VoiceQuickBar>
    with SingleTickerProviderStateMixin {
  static final DateFormat _shortDate = DateFormat('MMM d');

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late final AnimationController _pulseController;

  Timer? _recallDebounce;
  bool _isExpanded = false;
  bool _isListening = false;
  bool _isSaving = false;
  String? _statusMessage;

  ParsedEntryKind? _kindOverride;
  int? _categoryIdOverride;
  int? _jarIdOverride;
  int? _recalledCategoryId;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _recallDebounce?.cancel();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  void _onTextChanged(String text) {
    setState(() {
      _statusMessage = null;
      if (text.trim().isEmpty) {
        _kindOverride = null;
        _categoryIdOverride = null;
        _jarIdOverride = null;
        _recalledCategoryId = null;
      }
    });
    _scheduleOfflineRecall(text);
    _notifyEmbeddedParent();
  }

  void _scheduleOfflineRecall(String rawText) {
    _recallDebounce?.cancel();
    final trimmed = rawText.trim();
    if (trimmed.length < 3) return;
    _recallDebounce = Timer(const Duration(milliseconds: 220), () async {
      final currency = ref.read(currencyProvider);
      final categories = ref.read(activeCategoriesProvider).value ?? const [];
      final jars = ref.read(jarsStreamProvider).value ?? const [];
      final prelim = VoiceEntryParser.parse(
        trimmed,
        currency: currency,
        categories: categories,
        jars: jars,
      );
      if (prelim.note.length < 2) return;
      final recalled = await ref
          .read(databaseProvider)
          .recallCategoryForNote(prelim.note);
      if (!mounted || recalled == null) return;
      if (_recalledCategoryId != recalled) {
        setState(() => _recalledCategoryId = recalled);
        _notifyEmbeddedParent();
      }
    });
  }

  ParsedVoiceEntry _buildCurrentEntry(
    CurrencyInfo currency,
    List<Category> categories,
    List<KeepJar> jars,
  ) {
    final base = VoiceEntryParser.parse(
      _controller.text,
      currency: currency,
      categories: categories,
      jars: jars,
      recalledCategoryId: _recalledCategoryId,
    );
    final effectiveKind = _kindOverride ?? base.kind;
    int? effectiveCatId = _categoryIdOverride ?? base.matchedCategoryId;
    int? effectiveJarId = _jarIdOverride ?? base.matchedJarId;

    if (effectiveKind == ParsedEntryKind.save) {
      effectiveJarId ??= jars.isNotEmpty ? jars.first.id : null;
      effectiveCatId = null;
    } else if (effectiveKind == ParsedEntryKind.income) {
      Category? other;
      for (final c in categories) {
        if (c.name.toLowerCase() == 'other') {
          other = c;
          break;
        }
      }
      effectiveCatId =
          other?.id ?? (categories.isNotEmpty ? categories.first.id : null);
    } else {
      effectiveCatId ??= categories.isNotEmpty ? categories.first.id : null;
    }

    return base.copyWith(
      kind: effectiveKind,
      matchedCategoryId: effectiveCatId,
      matchedJarId: effectiveJarId,
    );
  }

  void _notifyEmbeddedParent() {
    if (widget.mode != VoiceQuickBarMode.embedded ||
        widget.onParsedUpdated == null) {
      return;
    }
    final currency = ref.read(currencyProvider);
    final categories = ref.read(activeCategoriesProvider).value ?? const [];
    final jars = ref.read(jarsStreamProvider).value ?? const [];
    final parsed = _buildCurrentEntry(currency, categories, jars);
    widget.onParsedUpdated?.call(parsed);
  }

  Future<void> _toggleMic() async {
    final service = ref.read(voiceInputServiceProvider);
    if (_isListening) {
      await service.stopListening();
      if (!mounted) return;
      _pulseController.stop();
      setState(() => _isListening = false);
      return;
    }
    await _startListening();
  }

  void _activateTextInput() {
    if (_isExpanded) {
      _focusNode.requestFocus();
      return;
    }
    setState(() {
      _isExpanded = true;
      _statusMessage = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  Future<void> _startListening({bool clearFirst = false}) async {
    final service = ref.read(voiceInputServiceProvider);
    if (clearFirst) {
      _controller.clear();
      _kindOverride = null;
      _categoryIdOverride = null;
      _jarIdOverride = null;
      _recalledCategoryId = null;
    }
    _focusNode.unfocus();
    setState(() {
      _isExpanded = true;
      _statusMessage = null;
      _isListening = true;
    });
    _pulseController.repeat(reverse: true);

    final started = await service.startListening(
      onResult: (words, isFinal) {
        if (!mounted) return;
        _controller.value = TextEditingValue(
          text: words,
          selection: TextSelection.collapsed(offset: words.length),
        );
        setState(() {
          _statusMessage = null;
          if (isFinal) {
            _isListening = false;
            _pulseController.stop();
          }
        });
        _scheduleOfflineRecall(words);
        _notifyEmbeddedParent();
      },
      onStatusChanged: (listening) {
        if (!mounted) return;
        if (!listening) {
          _pulseController.stop();
        }
        setState(() => _isListening = listening);
      },
      onError: (msg) {
        if (!mounted) return;
        _pulseController.stop();
        setState(() {
          _isListening = false;
          _statusMessage = msg;
        });
      },
    );

    if (!started && mounted) {
      _pulseController.stop();
      setState(() => _isListening = false);
    }
  }

  Future<void> _speakAgain() async {
    final service = ref.read(voiceInputServiceProvider);
    if (_isListening) {
      await service.cancel();
    }
    if (!mounted) return;
    await _startListening(clearFirst: true);
  }

  void _clear() {
    if (_isListening) {
      ref.read(voiceInputServiceProvider).cancel();
      _pulseController.stop();
    }
    _focusNode.unfocus();
    _controller.clear();
    setState(() {
      _isExpanded = false;
      _isListening = false;
      _statusMessage = null;
      _kindOverride = null;
      _categoryIdOverride = null;
      _jarIdOverride = null;
      _recalledCategoryId = null;
    });
  }

  Future<void> _commitEntry(
    ParsedVoiceEntry entry,
    List<Category> categories,
    List<KeepJar> jars,
    CurrencyInfo currency,
  ) async {
    if (_isSaving || !entry.hasAmount) return;

    if (_isListening) {
      await ref.read(voiceInputServiceProvider).stopListening();
      _pulseController.stop();
      if (mounted) setState(() => _isListening = false);
    }

    if (widget.mode == VoiceQuickBarMode.embedded &&
        widget.onDirectSaveFromEmbedded != null) {
      setState(() => _isSaving = true);
      try {
        await widget.onDirectSaveFromEmbedded!(entry);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    final db = ref.read(databaseProvider);
    final hideBalances = ref.read(hideBalancesProvider);

    setState(() => _isSaving = true);
    try {
      if (entry.kind == ParsedEntryKind.save) {
        final jarId = entry.matchedJarId;
        if (jarId == null) {
          setState(() {
            _statusMessage = 'Create a Keep Jar first on the Jars tab.';
          });
          return;
        }
        final result = await db.addToJar(
          jarId: jarId,
          deltaCents: entry.amountCents,
        );
        if (!mounted) return;
        _clear();
        if (result != null) {
          final formatted = MoneyFormatter.format(
            result.actualDeltaCents,
            currency,
            hideBalance: hideBalances,
          );
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('Saved $formatted to ${result.jar.name}!')),
          );
          if (result.newlyCelebratedMilestone != null && mounted) {
            await showJarMilestoneCelebration(
              context,
              jar: result.jar,
              milestonePercent: result.newlyCelebratedMilestone!,
              currency: currency,
              hideBalances: hideBalances,
            );
          }
        }
        return;
      }

      final isIncome = entry.kind == ParsedEntryKind.income;
      final categoryId = entry.matchedCategoryId;
      if (categoryId == null) return;

      final noteText = entry.note.trim().isEmpty && isIncome
          ? 'Income'
          : entry.note.trim();

      final newTxId = await db.addTransaction(
        categoryId: categoryId,
        amountCents: entry.amountCents,
        occurredAt: entry.occurredAt,
        note: noteText,
        entryType: isIncome ? TransactionType.income : TransactionType.expense,
      );

      if (!mounted) return;
      _clear();

      final formatted = MoneyFormatter.format(
        entry.amountCents,
        currency,
        hideBalance: hideBalances,
      );
      String categoryLabel = '';
      if (!isIncome) {
        for (final c in categories) {
          if (c.id == categoryId) {
            categoryLabel = ' • ${c.name}';
            break;
          }
        }
      }
      final prefix = isIncome ? 'Added +$formatted income' : 'Added -$formatted$categoryLabel';
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(prefix),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              db.deleteTransaction(newTxId);
            },
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickCategoryOrJar(
    ParsedVoiceEntry entry,
    List<Category> categories,
    List<KeepJar> jars,
  ) async {
    if (entry.kind == ParsedEntryKind.income) return;

    if (entry.kind == ParsedEntryKind.save) {
      if (jars.isEmpty) return;
      final picked = await showModalBottomSheet<int>(
        context: context,
        useSafeArea: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: KeeprSpacing.md),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KeeprSpacing.lg,
                  vertical: KeeprSpacing.xs,
                ),
                child: Text(
                  'Choose Keep Jar',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final jar in jars)
                ListTile(
                  leading: Icon(
                    CategoryCatalog.iconFor(jar.iconKey),
                    color: CategoryCatalog.colorFor(
                      jar.colorKey,
                      Theme.of(ctx).brightness,
                    ),
                  ),
                  title: Text(jar.name),
                  trailing: jar.id == entry.matchedJarId
                      ? Icon(
                          Icons.check_rounded,
                          color: Theme.of(ctx).colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(jar.id),
                ),
            ],
          ),
        ),
      );
      if (picked != null && mounted) {
        setState(() => _jarIdOverride = picked);
        _notifyEmbeddedParent();
      }
      return;
    }

    if (categories.isEmpty) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: KeeprSpacing.md),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KeeprSpacing.lg,
                vertical: KeeprSpacing.xs,
              ),
              child: Text(
                'Choose category',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final cat in categories)
              ListTile(
                leading: Icon(
                  CategoryCatalog.iconFor(cat.iconKey),
                  color: CategoryCatalog.resolveColor(
                    colorKey: cat.colorKey,
                    colorHex: cat.colorHex,
                    brightness: Theme.of(ctx).brightness,
                  ),
                ),
                title: Text(cat.name),
                trailing: cat.id == entry.matchedCategoryId
                    ? Icon(
                        Icons.check_rounded,
                        color: Theme.of(ctx).colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.of(ctx).pop(cat.id),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _categoryIdOverride = picked);
      _notifyEmbeddedParent();
    }
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff == -1) return 'Tomorrow';
    return _shortDate.format(day);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;
    final brightness = theme.brightness;
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(activeCategoriesProvider).value ?? const [];
    final jars = ref.watch(jarsStreamProvider).value ?? const [];

    final isEmbedded = widget.mode == VoiceQuickBarMode.embedded;
    final hasText = _controller.text.trim().isNotEmpty;
    final showInputField = _isExpanded || _isListening || hasText;
    final showPanel = _isListening || hasText || _statusMessage != null;
    final parsed = _buildCurrentEntry(currency, categories, jars);

    Category? matchedCategory;
    if (parsed.matchedCategoryId != null) {
      for (final c in categories) {
        if (c.id == parsed.matchedCategoryId) {
          matchedCategory = c;
          break;
        }
      }
    }
    KeepJar? matchedJar;
    if (parsed.matchedJarId != null) {
      for (final j in jars) {
        if (j.id == parsed.matchedJarId) {
          matchedJar = j;
          break;
        }
      }
    }

    final canSave =
        parsed.hasAmount &&
        !_isSaving &&
        switch (parsed.kind) {
          ParsedEntryKind.save => matchedJar != null,
          ParsedEntryKind.income => categories.isNotEmpty,
          ParsedEntryKind.expense => matchedCategory != null,
        };

    final hasNoAmountError = !_isListening && hasText && !parsed.hasAmount;
    final borderColor = hasNoAmountError
        ? colors.softAlert
        : _isListening || _focusNode.hasFocus
        ? theme.colorScheme.primary
        : colors.borderSubtle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // AI-style sleek pill prompt bar: [+] [Say or type...] [Mic]
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: borderColor,
              width: _isListening || _focusNode.hasFocus ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: KeeprSpacing.xs,
            vertical: KeeprSpacing.xs,
          ),
          child: Row(
            children: [
              if (widget.mode == VoiceQuickBarMode.standalone &&
                  widget.onOpenManualQuickAdd != null)
                IconButton(
                  tooltip: 'Open full Quick Add',
                  onPressed: widget.onOpenManualQuickAdd,
                  icon: Icon(
                    Icons.add_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(
                    left: KeeprSpacing.sm,
                    right: KeeprSpacing.xs,
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
              Expanded(
                child: showInputField
                    ? TextField(
                        key: const Key('voice_quick_bar_input'),
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.done,
                        minLines: 1,
                        maxLines: 2,
                        onChanged: _onTextChanged,
                        onSubmitted: (_) {
                          if (isEmbedded) {
                            _focusNode.unfocus();
                          } else if (canSave) {
                            _commitEntry(parsed, categories, jars, currency);
                          }
                        },
                        style: theme.textTheme.bodyMedium,
                        decoration: InputDecoration(
                          hintText: _isListening
                              ? 'Say "Expense…", "Income…", or "Save…"'
                              : 'Start with "Expense…", "Income…", or "Save…"',
                          hintStyle: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.textMuted,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: KeeprSpacing.xs,
                            vertical: KeeprSpacing.sm,
                          ),
                        ),
                      )
                    : InkWell(
                        key: const Key('voice_quick_bar_trigger'),
                        borderRadius: BorderRadius.circular(20),
                        onTap: _activateTextInput,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: KeeprSpacing.xs,
                            vertical: KeeprSpacing.sm,
                          ),
                          child: Text(
                            widget.mode == VoiceQuickBarMode.embedded
                                ? 'Say "Expense…", "Income…", or "Save…"'
                                : 'Say "Expense 150 lunch" or "Income 5k"',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
              ),
              if (showInputField && !_isListening)
                IconButton(
                  tooltip: 'Clear',
                  onPressed: _clear,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulse = _isListening ? _pulseController.value : 0.0;
                  return Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isListening
                          ? theme.colorScheme.primary.withValues(
                              alpha: 0.16 + (pulse * 0.18),
                            )
                          : Colors.transparent,
                    ),
                    child: child,
                  );
                },
                child: IconButton(
                  key: const Key('voice_quick_bar_mic_button'),
                  tooltip: _isListening ? 'Stop listening' : 'Speak entry',
                  onPressed: _toggleMic,
                  icon: Icon(
                    _isListening
                        ? Icons.stop_rounded
                        : Icons.mic_none_rounded,
                    color: _isListening
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Smooth expandable preview & "Go" / "Speak again" controls.
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !showPanel
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: KeeprSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.all(KeeprSpacing.md),
                    decoration: BoxDecoration(
                      color: hasNoAmountError
                          ? colors.softAlertContainer
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hasNoAmountError
                            ? colors.softAlert.withValues(alpha: 0.65)
                            : _isListening
                            ? theme.colorScheme.primary.withValues(alpha: 0.5)
                            : colors.borderSubtle,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isListening) ...[
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: KeeprSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Listening… start with a keyword:',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton(
                                onPressed: _toggleMic,
                                child: const Text('Done'),
                              ),
                            ],
                          ),
                          const SizedBox(height: KeeprSpacing.xs),
                          Wrap(
                            spacing: KeeprSpacing.xs,
                            runSpacing: KeeprSpacing.xs,
                            children: [
                              _CommandCueChip(
                                command: 'Expense',
                                example: '150 lunch',
                                colors: colors,
                              ),
                              _CommandCueChip(
                                command: 'Income',
                                example: '5k salary',
                                colors: colors,
                              ),
                              _CommandCueChip(
                                command: 'Save',
                                example: '500 jar',
                                colors: colors,
                              ),
                            ],
                          ),
                          if (hasText) const SizedBox(height: KeeprSpacing.sm),
                        ],
                        if (_statusMessage != null) ...[
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 16,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: KeeprSpacing.xs),
                              Expanded(
                                child: Text(
                                  _statusMessage!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (hasText) const SizedBox(height: KeeprSpacing.sm),
                        ],
                        if (hasNoAmountError) ...[
                          // Clear automatic error whenever speech/text has no number.
                          Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 20,
                                color: colors.softAlert,
                              ),
                              const SizedBox(width: KeeprSpacing.xs),
                              Expanded(
                                child: Text(
                                  'Error: no number detected — please try again.',
                                  key: const Key('voice_quick_bar_no_number_error'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.softAlert,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: KeeprSpacing.xs),
                              FilledButton.tonalIcon(
                                key: const Key('voice_quick_bar_speak_again'),
                                onPressed: _isSaving ? null : _speakAgain,
                                icon: const Icon(Icons.mic_rounded, size: 16),
                                label: const Text('Try again'),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: KeeprSpacing.sm,
                                  ),
                                  minimumSize: const Size(0, 38),
                                ),
                              ),
                            ],
                          ),
                        ] else if (hasText && isEmbedded) ...[
                          // Embedded inside Quick Add: the real form below IS the
                          // preview, so show only a calm status + "Speak again".
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: colors.positive,
                              ),
                              const SizedBox(width: KeeprSpacing.xs),
                              Expanded(
                                child: Text(
                                  'Filled below — edit anything or tap Save',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.textMuted,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: KeeprSpacing.xs),
                              TextButton.icon(
                                key: const Key('voice_quick_bar_speak_again'),
                                onPressed: _isSaving ? null : _speakAgain,
                                icon: const Icon(Icons.mic_rounded, size: 16),
                                label: const Text('Speak again'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: KeeprSpacing.xs,
                                  ),
                                  minimumSize: const Size(0, 36),
                                ),
                              ),
                            ],
                          ),
                        ] else if (hasText) ...[
                          // Standalone Home card: single self-contained preview + Go / Speak again.
                          Wrap(
                            spacing: KeeprSpacing.xs,
                            runSpacing: KeeprSpacing.xs,
                            children: [
                              _KindChip(
                                label: 'Expense',
                                selected:
                                    parsed.kind == ParsedEntryKind.expense,
                                onTap: () {
                                  setState(() {
                                    _kindOverride = ParsedEntryKind.expense;
                                  });
                                },
                              ),
                              _KindChip(
                                label: 'Income',
                                selected: parsed.kind == ParsedEntryKind.income,
                                onTap: () {
                                  setState(() {
                                    _kindOverride = ParsedEntryKind.income;
                                  });
                                },
                              ),
                              _KindChip(
                                label: 'Save',
                                selected: parsed.kind == ParsedEntryKind.save,
                                onTap: () {
                                  setState(() {
                                    _kindOverride = ParsedEntryKind.save;
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: KeeprSpacing.sm),

                          // Parsed amount + matched category/jar + note preview.
                          Container(
                            padding: const EdgeInsets.all(KeeprSpacing.sm),
                            decoration: BoxDecoration(
                              color: colors.surfaceSubtle,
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
                                        parsed.hasAmount
                                            ? '${parsed.kind == ParsedEntryKind.income ? '+' : parsed.kind == ParsedEntryKind.expense ? '-' : ''}${MoneyFormatter.format(parsed.amountCents, currency)}'
                                            : 'No amount detected yet',
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: !parsed.hasAmount
                                                  ? colors.textMuted
                                                  : parsed.kind ==
                                                        ParsedEntryKind.income
                                                  ? colors.positive
                                                  : parsed.kind ==
                                                        ParsedEntryKind.save
                                                  ? theme.colorScheme.primary
                                                  : theme.colorScheme.onSurface,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        parsed.kind == ParsedEntryKind.save &&
                                                jars.isEmpty
                                            ? 'Create a Keep Jar on the Jars tab first'
                                            : parsed.note.isNotEmpty
                                            ? '${parsed.note} • ${_dateLabel(parsed.occurredAt)}'
                                            : _dateLabel(parsed.occurredAt),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: colors.textMuted,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (parsed.kind == ParsedEntryKind.expense &&
                                    matchedCategory != null)
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 168,
                                      ),
                                      child: ActionChip(
                                        avatar: Icon(
                                          CategoryCatalog.iconFor(
                                            matchedCategory.iconKey,
                                          ),
                                          size: 16,
                                          color: CategoryCatalog.resolveColor(
                                            colorKey: matchedCategory.colorKey,
                                            colorHex: matchedCategory.colorHex,
                                            brightness: brightness,
                                          ),
                                        ),
                                        label: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                matchedCategory.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              size: 16,
                                              color: colors.textMuted,
                                            ),
                                          ],
                                        ),
                                        onPressed: () => _pickCategoryOrJar(
                                          parsed,
                                          categories,
                                          jars,
                                        ),
                                      ),
                                    ),
                                  )
                                else if (parsed.kind == ParsedEntryKind.save &&
                                    matchedJar != null)
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 168,
                                      ),
                                      child: ActionChip(
                                        avatar: Icon(
                                          CategoryCatalog.iconFor(
                                            matchedJar.iconKey,
                                          ),
                                          size: 16,
                                          color: CategoryCatalog.colorFor(
                                            matchedJar.colorKey,
                                            brightness,
                                          ),
                                        ),
                                        label: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                matchedJar.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              size: 16,
                                              color: colors.textMuted,
                                            ),
                                          ],
                                        ),
                                        onPressed: () => _pickCategoryOrJar(
                                          parsed,
                                          categories,
                                          jars,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: KeeprSpacing.sm),

                          // Clear "Speak again" + "Go" action row.
                          Row(
                            children: [
                              Flexible(
                                child: OutlinedButton.icon(
                                  key: const Key('voice_quick_bar_speak_again'),
                                  onPressed: _isSaving ? null : _speakAgain,
                                  icon: const Icon(Icons.mic_rounded, size: 18),
                                  label: const Text(
                                    'Speak again',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: KeeprSpacing.sm,
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.onOpenDetailsWithParsed != null) ...[
                                const SizedBox(width: KeeprSpacing.xxs),
                                IconButton(
                                  tooltip: 'Edit in Quick Add',
                                  onPressed: _isSaving
                                      ? null
                                      : () {
                                          widget.onOpenDetailsWithParsed!(
                                            parsed,
                                          );
                                          _clear();
                                        },
                                  icon: Icon(
                                    Icons.tune_rounded,
                                    size: 20,
                                    color: colors.textMuted,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 44,
                                  ),
                                ),
                              ],
                              const SizedBox(width: KeeprSpacing.xs),
                              Expanded(
                                child: FilledButton.icon(
                                  key: const Key('voice_quick_bar_go_button'),
                                  onPressed: canSave
                                      ? () => _commitEntry(
                                          parsed,
                                          categories,
                                          jars,
                                          currency,
                                        )
                                      : null,
                                  icon: Icon(
                                    _isSaving
                                        ? Icons.hourglass_top_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    switch (parsed.kind) {
                                      ParsedEntryKind.expense => 'Go • Add',
                                      ParsedEntryKind.income => 'Go • Income',
                                      ParsedEntryKind.save => 'Go • Save',
                                    },
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: KeeprSpacing.sm,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _CommandCueChip extends StatelessWidget {
  const _CommandCueChip({
    required this.command,
    required this.example,
    required this.colors,
  });

  final String command;
  final String example;
  final KeeprSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KeeprSpacing.sm,
        vertical: KeeprSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '"$command" ',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(
              text: example,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.textMuted,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/category_catalog.dart';
import '../theme/keepr_theme.dart';

/// Accessible 12-swatch preset color picker with 48x48dp touch targets.
class KeeprColorSwatchPicker extends StatelessWidget {
  const KeeprColorSwatchPicker({
    super.key,
    required this.selectedHex,
    required this.onSelected,
  });

  final String selectedHex;
  final ValueChanged<CategoryColorPreset> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final normalizedSelected =
        CategoryCatalog.normalizeHex(selectedHex) ??
        CategoryCatalog.colorPresets.first.hex;

    return Wrap(
      spacing: KeeprSpacing.xxs,
      runSpacing: KeeprSpacing.xxs,
      children: [
        for (final preset in CategoryCatalog.colorPresets)
          _SwatchItem(
            preset: preset,
            displayColor: CategoryCatalog.resolveColor(
              colorKey: preset.colorKey,
              colorHex: preset.hex,
              brightness: brightness,
            ),
            selected: preset.hex == normalizedSelected,
            ringColor: theme.colorScheme.onSurface,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(preset);
            },
          ),
      ],
    );
  }
}

class _SwatchItem extends StatelessWidget {
  const _SwatchItem({
    required this.preset,
    required this.displayColor,
    required this.selected,
    required this.ringColor,
    required this.onTap,
  });

  final CategoryColorPreset preset;
  final Color displayColor;
  final bool selected;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = CategoryCatalog.inkOn(displayColor);

    return Semantics(
      button: true,
      selected: selected,
      label: '${preset.name} color',
      child: Tooltip(
        message: preset.name,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? 40 : 34,
                height: selected ? 40 : 34,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: selected
                      ? Border.all(color: ringColor, width: 2.5)
                      : null,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: displayColor,
                    shape: BoxShape.circle,
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, size: 18, color: ink)
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

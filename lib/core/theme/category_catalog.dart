import 'package:flutter/material.dart';

/// Curated category color swatch with a stable `#RRGGBB` hex value and legacy key.
@immutable
class CategoryColorPreset {
  const CategoryColorPreset({
    required this.name,
    required this.colorKey,
    required this.hex,
  });

  final String name;
  final String colorKey;
  final String hex;
}

/// Semantic icon and color registry for categories and Keep Jars.
///
/// Uses static compile-time [IconData] references so Flutter icon tree-shaking
/// stays intact in release APKs.
abstract final class CategoryCatalog {
  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'coffee': Icons.local_cafe_rounded,
    'groceries': Icons.shopping_basket_rounded,
    'transport': Icons.directions_bus_rounded,
    'home': Icons.home_rounded,
    'receipt': Icons.receipt_long_rounded,
    'subscriptions': Icons.autorenew_rounded,
    'fun': Icons.celebration_rounded,
    'health': Icons.favorite_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'education': Icons.school_rounded,
    'gift': Icons.card_giftcard_rounded,
    'travel': Icons.flight_takeoff_rounded,
    'savings': Icons.savings_rounded,
    'shield': Icons.shield_rounded,
    'category': Icons.category_rounded,
  };

  static const List<String> colorKeys = [
    'sage',
    'teal',
    'slate',
    'amber',
    'terracotta',
    'plum',
    'coral',
    'stone',
  ];

  /// 12 calm, high-legibility preset category swatches saved as `#RRGGBB` in Drift.
  static const List<CategoryColorPreset> colorPresets = [
    CategoryColorPreset(name: 'Sage', colorKey: 'sage', hex: '#2D6A4F'),
    CategoryColorPreset(name: 'Teal', colorKey: 'teal', hex: '#0F766E'),
    CategoryColorPreset(name: 'Ocean', colorKey: 'slate', hex: '#1D6FA5'),
    CategoryColorPreset(name: 'Indigo', colorKey: 'indigo', hex: '#4F46E5'),
    CategoryColorPreset(name: 'Plum', colorKey: 'plum', hex: '#7E5299'),
    CategoryColorPreset(name: 'Rose', colorKey: 'rose', hex: '#BE4B6A'),
    CategoryColorPreset(name: 'Coral', colorKey: 'coral', hex: '#C05656'),
    CategoryColorPreset(
      name: 'Terracotta',
      colorKey: 'terracotta',
      hex: '#B45A47',
    ),
    CategoryColorPreset(name: 'Amber', colorKey: 'amber', hex: '#B45309'),
    CategoryColorPreset(name: 'Olive', colorKey: 'olive', hex: '#5D7A2F'),
    CategoryColorPreset(name: 'Cocoa', colorKey: 'cocoa', hex: '#7C5A43'),
    CategoryColorPreset(name: 'Stone', colorKey: 'stone', hex: '#5C6660'),
  ];

  static final RegExp _hexPattern = RegExp(r'^#[0-9a-fA-F]{6}$');

  static IconData iconFor(String key) =>
      icons[key] ?? Icons.category_rounded;

  /// Parses a strict `#RRGGBB` string into an opaque [Color], or null if invalid.
  static Color? parseHex(String? hex) {
    if (hex == null) return null;
    final trimmed = hex.trim();
    if (!_hexPattern.hasMatch(trimmed)) return null;
    final parsed = int.tryParse(trimmed.substring(1), radix: 16);
    if (parsed == null) return null;
    return Color(0xFF000000 | parsed);
  }

  /// Normalizes a hex string to uppercase `#RRGGBB`, or null if invalid.
  static String? normalizeHex(String? hex) {
    if (hex == null) return null;
    final trimmed = hex.trim().toUpperCase();
    return _hexPattern.hasMatch(trimmed) ? trimmed : null;
  }

  /// Maps a legacy [colorKey] to its matching preset `#RRGGBB` hex.
  static String defaultHexForKey(String colorKey) {
    for (final preset in colorPresets) {
      if (preset.colorKey == colorKey) return preset.hex;
    }
    return colorPresets.first.hex;
  }

  /// Returns an accessible foreground ink (white or deep ink) for a swatch fill.
  static Color inkOn(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF171918);
  }

  static Color colorFor(String key, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (key) {
      'sage' => isDark ? const Color(0xFF74C69D) : const Color(0xFF2D6A4F),
      'teal' => isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
      'slate' => isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D6FA5),
      'indigo' => isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
      'amber' => isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      'terracotta' =>
        isDark ? const Color(0xFFFDA4AF) : const Color(0xFFB45A47),
      'plum' => isDark ? const Color(0xFFD8B4FE) : const Color(0xFF7E5299),
      'rose' => isDark ? const Color(0xFFF9A8D4) : const Color(0xFFBE4B6A),
      'coral' => isDark ? const Color(0xFFFCA5A5) : const Color(0xFFC05656),
      'olive' => isDark ? const Color(0xFFBEF264) : const Color(0xFF5D7A2F),
      'cocoa' => isDark ? const Color(0xFFD6B59C) : const Color(0xFF7C5A43),
      _ => isDark ? const Color(0xFFB6C2BC) : const Color(0xFF5C6660),
    };
  }

  /// Resolves a category's display color, preferring persisted [colorHex] with
  /// automatic dark-mode contrast lift and safe fallback to [colorKey].
  static Color resolveColor({
    required String colorKey,
    String? colorHex,
    required Brightness brightness,
  }) {
    final parsed = parseHex(colorHex);
    if (parsed == null) {
      return colorFor(colorKey, brightness);
    }
    final hsl = HSLColor.fromColor(parsed);
    if (brightness == Brightness.dark) {
      return hsl
          .withLightness(hsl.lightness.clamp(0.66, 0.78))
          .withSaturation(hsl.saturation.clamp(0.0, 0.78))
          .toColor();
    }
    return hsl.withLightness(hsl.lightness.clamp(0.26, 0.46)).toColor();
  }

  static Color containerColorFor(String key, Brightness brightness) {
    return colorFor(key, brightness).withValues(
      alpha: brightness == Brightness.dark ? 0.2 : 0.13,
    );
  }

  /// Resolves a soft tinted badge container color matching [resolveColor].
  static Color resolveContainerColor({
    required String colorKey,
    String? colorHex,
    required Brightness brightness,
  }) {
    return resolveColor(
      colorKey: colorKey,
      colorHex: colorHex,
      brightness: brightness,
    ).withValues(alpha: brightness == Brightness.dark ? 0.22 : 0.14);
  }
}

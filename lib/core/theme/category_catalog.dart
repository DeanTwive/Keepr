import 'package:flutter/material.dart';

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

  static IconData iconFor(String key) =>
      icons[key] ?? Icons.category_rounded;

  static Color colorFor(String key, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (key) {
      'sage' => isDark ? const Color(0xFF74C69D) : const Color(0xFF2D6A4F),
      'teal' => isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
      'slate' => isDark ? const Color(0xFF93C5FD) : const Color(0xFF3B6690),
      'amber' => isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      'terracotta' =>
        isDark ? const Color(0xFFFDA4AF) : const Color(0xFFB45A47),
      'plum' => isDark ? const Color(0xFFD8B4FE) : const Color(0xFF7E5299),
      'coral' => isDark ? const Color(0xFFFCA5A5) : const Color(0xFFC05656),
      _ => isDark ? const Color(0xFFB6C2BC) : const Color(0xFF5C6660),
    };
  }

  static Color containerColorFor(String key, Brightness brightness) {
    return colorFor(key, brightness).withValues(
      alpha: brightness == Brightness.dark ? 0.2 : 0.13,
    );
  }
}

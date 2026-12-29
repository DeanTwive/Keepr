import 'package:flutter/material.dart';

/// Strict 4pt / 8pt spatial rhythm tokens.
abstract final class KeeprSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

/// Semantic color extension for calm financial feedback (zero harsh guilt reds).
@immutable
class KeeprSemanticColors extends ThemeExtension<KeeprSemanticColors> {
  const KeeprSemanticColors({
    required this.positive,
    required this.positiveContainer,
    required this.warning,
    required this.warningContainer,
    required this.softAlert,
    required this.softAlertContainer,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.textMuted,
  });

  final Color positive;
  final Color positiveContainer;
  final Color warning;
  final Color warningContainer;
  final Color softAlert;
  final Color softAlertContainer;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color textMuted;

  static const light = KeeprSemanticColors(
    positive: Color(0xFF2D6A4F),
    positiveContainer: Color(0xFFE3F2EA),
    warning: Color(0xFFB45309),
    warningContainer: Color(0xFFFEF3C7),
    softAlert: Color(0xFFB84A4A),
    softAlertContainer: Color(0xFFFCEAEA),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF0EFE9),
    borderSubtle: Color(0xFFE3E1D8),
    textMuted: Color(0xFF56605A),
  );

  static const dark = KeeprSemanticColors(
    positive: Color(0xFF74C69D),
    positiveContainer: Color(0xFF1B3328),
    warning: Color(0xFFFBBF24),
    warningContainer: Color(0xFF332914),
    softAlert: Color(0xFFE68A8A),
    softAlertContainer: Color(0xFF382020),
    surfaceElevated: Color(0xFF1B211E),
    surfaceSubtle: Color(0xFF242C28),
    borderSubtle: Color(0xFF2F3A35),
    textMuted: Color(0xFFA6B4AC),
  );

  /// Derives a cohesive, WCAG-AA safe tonal surface palette from any [seedColor]
  /// while keeping financial signals (positive, warning, softAlert) hue-invariant.
  static KeeprSemanticColors fromSeed(Color seedColor, Brightness brightness) {
    final tint = KeeprTheme.normalizedTint(seedColor, brightness);
    if (brightness == Brightness.light) {
      return KeeprSemanticColors(
        positive: light.positive,
        positiveContainer: light.positiveContainer,
        warning: light.warning,
        warningContainer: light.warningContainer,
        softAlert: light.softAlert,
        softAlertContainer: light.softAlertContainer,
        surfaceElevated: Color.alphaBlend(
          tint.withValues(alpha: 0.025),
          const Color(0xFFFFFFFF),
        ),
        surfaceSubtle: Color.alphaBlend(
          tint.withValues(alpha: 0.13),
          const Color(0xFFF3F2EE),
        ),
        borderSubtle: Color.alphaBlend(
          tint.withValues(alpha: 0.19),
          const Color(0xFFE5E3DC),
        ),
        textMuted: Color.alphaBlend(
          tint.withValues(alpha: 0.16),
          const Color(0xFF4F5552),
        ),
      );
    }

    return KeeprSemanticColors(
      positive: dark.positive,
      positiveContainer: dark.positiveContainer,
      warning: dark.warning,
      warningContainer: dark.warningContainer,
      softAlert: dark.softAlert,
      softAlertContainer: dark.softAlertContainer,
      surfaceElevated: Color.alphaBlend(
        tint.withValues(alpha: 0.13),
        const Color(0xFF191C1E),
      ),
      surfaceSubtle: Color.alphaBlend(
        tint.withValues(alpha: 0.17),
        const Color(0xFF212528),
      ),
      borderSubtle: Color.alphaBlend(
        tint.withValues(alpha: 0.24),
        const Color(0xFF2D3337),
      ),
      textMuted: Color.alphaBlend(
        tint.withValues(alpha: 0.14),
        const Color(0xFFA7B0AC),
      ),
    );
  }

  @override
  KeeprSemanticColors copyWith({
    Color? positive,
    Color? positiveContainer,
    Color? warning,
    Color? warningContainer,
    Color? softAlert,
    Color? softAlertContainer,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? textMuted,
  }) {
    return KeeprSemanticColors(
      positive: positive ?? this.positive,
      positiveContainer: positiveContainer ?? this.positiveContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      softAlert: softAlert ?? this.softAlert,
      softAlertContainer: softAlertContainer ?? this.softAlertContainer,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textMuted: textMuted ?? this.textMuted,
    );
  }

  @override
  KeeprSemanticColors lerp(
    covariant ThemeExtension<KeeprSemanticColors>? other,
    double t,
  ) {
    if (other is! KeeprSemanticColors) return this;
    return KeeprSemanticColors(
      positive: Color.lerp(positive, other.positive, t)!,
      positiveContainer:
          Color.lerp(positiveContainer, other.positiveContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      softAlert: Color.lerp(softAlert, other.softAlert, t)!,
      softAlertContainer:
          Color.lerp(softAlertContainer, other.softAlertContainer, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}

extension KeeprThemeContext on BuildContext {
  KeeprSemanticColors get keeprColors =>
      Theme.of(this).extension<KeeprSemanticColors>() ??
      KeeprSemanticColors.light;
}

/// Named preset theme color option.
class KeeprThemePreset {
  const KeeprThemePreset({
    required this.name,
    required this.color,
    this.isDefault = false,
  });

  final String name;
  final Color color;
  final bool isDefault;
}

/// Calm, minimalist Material 3 theme for keepr (light + first-class dark mode)
/// with cohesive whole-page custom color theming defaulting to signature sage green.
abstract final class KeeprTheme {
  static const int defaultColorValue = 0xFF2D6A4F;
  static const Color defaultSeedColor = Color(defaultColorValue);

  static const List<KeeprThemePreset> presets = [
    KeeprThemePreset(
      name: 'Keepr Green',
      color: Color(0xFF2D6A4F),
      isDefault: true,
    ),
    KeeprThemePreset(name: 'Ocean', color: Color(0xFF1D6FA5)),
    KeeprThemePreset(name: 'Indigo', color: Color(0xFF4F46E5)),
    KeeprThemePreset(name: 'Plum', color: Color(0xFF7E5299)),
    KeeprThemePreset(name: 'Rose', color: Color(0xFFBE4B6A)),
    KeeprThemePreset(name: 'Terracotta', color: Color(0xFFB45A47)),
    KeeprThemePreset(name: 'Amber', color: Color(0xFFB45309)),
    KeeprThemePreset(name: 'Teal', color: Color(0xFF0F766E)),
    KeeprThemePreset(name: 'Slate', color: Color(0xFF475569)),
  ];

  /// Sanitizes a persisted integer ARGB color so alpha is always opaque (`0xFF`).
  static Color sanitizeSeedColor(int? value) {
    if (value == null) return defaultSeedColor;
    final opaqueValue = 0xFF000000 | (value & 0x00FFFFFF);
    return Color(opaqueValue);
  }

  /// Normalizes any user-picked seed into a calm mid-tone tint for surface blending.
  static Color normalizedTint(Color seedColor, Brightness brightness) {
    final opaque = sanitizeSeedColor(seedColor.toARGB32());
    final hsl = HSLColor.fromColor(opaque);
    // Keep neutral greys/blacks/whites gently desaturated instead of inventing hue.
    final double sat = hsl.saturation < 0.08
        ? hsl.saturation
        : hsl.saturation.clamp(0.22, brightness == Brightness.light ? 0.55 : 0.48);
    final double lightness = brightness == Brightness.light ? 0.50 : 0.54;
    return hsl.withSaturation(sat).withLightness(lightness).toColor();
  }

  static ThemeData light({Color seedColor = defaultSeedColor}) {
    final safeSeed = sanitizeSeedColor(seedColor.toARGB32());
    if (safeSeed.toARGB32() == defaultColorValue) {
      const colorScheme = ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF2D6A4F),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFD8F3DC),
        onPrimaryContainer: Color(0xFF133828),
        secondary: Color(0xFF4A6B5D),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFE7EFEA),
        onSecondaryContainer: Color(0xFF1E332A),
        tertiary: Color(0xFF8C6239),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFF5E6D8),
        onTertiaryContainer: Color(0xFF3E2610),
        error: Color(0xFFB84A4A),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFCEAEA),
        onErrorContainer: Color(0xFF5A1D1D),
        surface: Color(0xFFF7F6F2),
        onSurface: Color(0xFF1A1F1C),
        surfaceContainerHighest: Color(0xFFEBE9E2),
        onSurfaceVariant: Color(0xFF525D57),
        outline: Color(0xFFC8C5BA),
        outlineVariant: Color(0xFFE3E1D8),
      );
      return _buildTheme(colorScheme, KeeprSemanticColors.light);
    }

    final seeded = ColorScheme.fromSeed(
      seedColor: safeSeed,
      brightness: Brightness.light,
    );
    final semantic = KeeprSemanticColors.fromSeed(safeSeed, Brightness.light);
    final tint = normalizedTint(safeSeed, Brightness.light);
    final scaffoldSurface = Color.alphaBlend(
      tint.withValues(alpha: 0.08),
      const Color(0xFFFAF9F6),
    );
    final onSurface = Color.alphaBlend(
      tint.withValues(alpha: 0.12),
      const Color(0xFF171918),
    );

    final colorScheme = seeded.copyWith(
      surface: scaffoldSurface,
      onSurface: onSurface,
      surfaceContainerHighest: semantic.surfaceSubtle,
      onSurfaceVariant: semantic.textMuted,
      outlineVariant: semantic.borderSubtle,
      error: const Color(0xFFB84A4A),
      onError: const Color(0xFFFFFFFF),
      errorContainer: const Color(0xFFFCEAEA),
      onErrorContainer: const Color(0xFF5A1D1D),
    );
    return _buildTheme(colorScheme, semantic);
  }

  static ThemeData dark({Color seedColor = defaultSeedColor}) {
    final safeSeed = sanitizeSeedColor(seedColor.toARGB32());
    if (safeSeed.toARGB32() == defaultColorValue) {
      const colorScheme = ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF74C69D),
        onPrimary: Color(0xFF0E291C),
        primaryContainer: Color(0xFF1E3F2E),
        onPrimaryContainer: Color(0xFFD8F3DC),
        secondary: Color(0xFF9CB8AA),
        onSecondary: Color(0xFF16271F),
        secondaryContainer: Color(0xFF24332C),
        onSecondaryContainer: Color(0xFFDCE9E2),
        tertiary: Color(0xFFDDB892),
        onTertiary: Color(0xFF2E1E0F),
        tertiaryContainer: Color(0xFF3F2D1D),
        onTertiaryContainer: Color(0xFFF5E6D8),
        error: Color(0xFFE68A8A),
        onError: Color(0xFF3F1313),
        errorContainer: Color(0xFF382020),
        onErrorContainer: Color(0xFFFCEAEA),
        surface: Color(0xFF131715),
        onSurface: Color(0xFFEFF3F0),
        surfaceContainerHighest: Color(0xFF242C28),
        onSurfaceVariant: Color(0xFFA6B4AC),
        outline: Color(0xFF425049),
        outlineVariant: Color(0xFF2B3530),
      );
      return _buildTheme(colorScheme, KeeprSemanticColors.dark);
    }

    final seeded = ColorScheme.fromSeed(
      seedColor: safeSeed,
      brightness: Brightness.dark,
    );
    final semantic = KeeprSemanticColors.fromSeed(safeSeed, Brightness.dark);
    final tint = normalizedTint(safeSeed, Brightness.dark);
    final scaffoldSurface = Color.alphaBlend(
      tint.withValues(alpha: 0.09),
      const Color(0xFF121415),
    );
    final onSurface = Color.alphaBlend(
      tint.withValues(alpha: 0.06),
      const Color(0xFFF1F3F2),
    );

    final colorScheme = seeded.copyWith(
      surface: scaffoldSurface,
      onSurface: onSurface,
      surfaceContainerHighest: semantic.surfaceSubtle,
      onSurfaceVariant: semantic.textMuted,
      outlineVariant: semantic.borderSubtle,
      error: const Color(0xFFE68A8A),
      onError: const Color(0xFF3F1313),
      errorContainer: const Color(0xFF382020),
      onErrorContainer: const Color(0xFFFCEAEA),
    );
    return _buildTheme(colorScheme, semantic);
  }

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    KeeprSemanticColors semantic,
  ) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      extensions: [semantic],
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: semantic.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: semantic.borderSubtle),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(BorderSide(color: semantic.borderSubtle)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.primaryContainer;
            }
            return semantic.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onPrimaryContainer;
            }
            return colorScheme.onSurface;
          }),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: semantic.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: KeeprSpacing.md,
          vertical: KeeprSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: semantic.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: semantic.borderSubtle),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: semantic.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

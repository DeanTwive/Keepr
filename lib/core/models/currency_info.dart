import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Immutable currency descriptor with zero-decimal awareness.
class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.name,
    required this.decimalDigits,
    required this.locale,
  });

  final String code;
  final String symbol;
  final String name;
  final int decimalDigits;
  final String locale;

  int get minorUnitsPerMajor => decimalDigits == 0 ? 1 : 100;
  bool get supportsDecimals => decimalDigits > 0;
}

/// Curated offline currency catalog covering major 2-decimal and 0-decimal currencies.
abstract final class CurrencyCatalog {
  static const List<CurrencyInfo> supported = [
    CurrencyInfo(
      code: 'PHP',
      symbol: '₱',
      name: 'Philippine Peso',
      decimalDigits: 2,
      locale: 'en_PH',
    ),
    CurrencyInfo(
      code: 'USD',
      symbol: '\$',
      name: 'US Dollar',
      decimalDigits: 2,
      locale: 'en_US',
    ),
    CurrencyInfo(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      decimalDigits: 2,
      locale: 'en_IE',
    ),
    CurrencyInfo(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      decimalDigits: 2,
      locale: 'en_GB',
    ),
    CurrencyInfo(
      code: 'SGD',
      symbol: 'S\$',
      name: 'Singapore Dollar',
      decimalDigits: 2,
      locale: 'en_SG',
    ),
    CurrencyInfo(
      code: 'AUD',
      symbol: 'A\$',
      name: 'Australian Dollar',
      decimalDigits: 2,
      locale: 'en_AU',
    ),
    CurrencyInfo(
      code: 'CAD',
      symbol: 'C\$',
      name: 'Canadian Dollar',
      decimalDigits: 2,
      locale: 'en_CA',
    ),
    CurrencyInfo(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      decimalDigits: 0,
      locale: 'ja_JP',
    ),
    CurrencyInfo(
      code: 'KRW',
      symbol: '₩',
      name: 'South Korean Won',
      decimalDigits: 0,
      locale: 'ko_KR',
    ),
    CurrencyInfo(
      code: 'TWD',
      symbol: 'NT\$',
      name: 'New Taiwan Dollar',
      decimalDigits: 0,
      locale: 'zh_TW',
    ),
    CurrencyInfo(
      code: 'VND',
      symbol: '₫',
      name: 'Vietnamese Dong',
      decimalDigits: 0,
      locale: 'vi_VN',
    ),
    CurrencyInfo(
      code: 'IDR',
      symbol: 'Rp',
      name: 'Indonesian Rupiah',
      decimalDigits: 0,
      locale: 'id_ID',
    ),
    CurrencyInfo(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      decimalDigits: 2,
      locale: 'en_IN',
    ),
    CurrencyInfo(
      code: 'MYR',
      symbol: 'RM',
      name: 'Malaysian Ringgit',
      decimalDigits: 2,
      locale: 'en_MY',
    ),
    CurrencyInfo(
      code: 'THB',
      symbol: '฿',
      name: 'Thai Baht',
      decimalDigits: 2,
      locale: 'th_TH',
    ),
  ];

  static final Map<String, CurrencyInfo> _byCode = {
    for (final c in supported) c.code: c,
  };

  static CurrencyInfo byCode(String code) {
    return _byCode[code.toUpperCase()] ?? supported.first;
  }
}

/// Strictly integer-cent money formatting and parsing utilities.
///
/// Never performs floating-point arithmetic on monetary storage values.
abstract final class MoneyFormatter {
  static final Map<String, NumberFormat> _wholeFormatCache = {};

  static NumberFormat _wholeFormatter(String locale) {
    return _wholeFormatCache.putIfAbsent(
      locale,
      () => NumberFormat.decimalPattern('en_US'),
    );
  }

  static String format(
    int minorUnits,
    CurrencyInfo currency, {
    bool hideBalance = false,
    bool showPlusSign = false,
    bool dropZeroDecimals = true,
  }) {
    if (hideBalance) {
      return '${currency.symbol}••••';
    }

    final isNegative = minorUnits < 0;
    final absMinor = minorUnits.abs();
    final sign = isNegative
        ? '−'
        : (showPlusSign && minorUnits > 0 ? '+' : '');

    final formatter = _wholeFormatter(currency.locale);

    if (currency.decimalDigits == 0) {
      return '$sign${currency.symbol}${formatter.format(absMinor)}';
    }

    final major = absMinor ~/ 100;
    final cents = absMinor % 100;
    final majorFormatted = formatter.format(major);

    if (dropZeroDecimals && cents == 0) {
      return '$sign${currency.symbol}$majorFormatted';
    }

    final centsPadded = cents.toString().padLeft(2, '0');
    return '$sign${currency.symbol}$majorFormatted.$centsPadded';
  }

  /// Ultra-compact amount string for tight spaces like calendar day cells
  /// (e.g. "-450", "-2k", "-1.5k", "+5k", "-0.5", "1.2M").
  ///
  /// When [hideBalance] is true, returns `'••'` with no sign leak.
  static String formatCompact(
    int minorUnits,
    CurrencyInfo currency, {
    bool hideBalance = false,
    bool showPlusSign = false,
  }) {
    if (hideBalance) return '••';
    if (minorUnits == 0) return '0';

    final prefix = minorUnits < 0
        ? '-'
        : (showPlusSign && minorUnits > 0 ? '+' : '');
    final absMinor = minorUnits.abs();
    final major = currency.supportsDecimals
        ? (absMinor / 100.0)
        : absMinor.toDouble();

    if (major >= 999950) {
      final m = major / 1000000.0;
      final formatted = m >= 10 ? m.round().toString() : _trimFixed(m, 1);
      return '$prefix${formatted}M';
    }
    if (major >= 999.5) {
      final k = major / 1000.0;
      final formatted = k >= 10 ? k.round().toString() : _trimFixed(k, 1);
      return '$prefix${formatted}k';
    }
    if (major < 1.0) {
      return '$prefix${_trimFixed(major, 2)}';
    }
    return '$prefix${major.round()}';
  }

  static String _trimFixed(double value, int decimals) {
    final fixed = value.toStringAsFixed(decimals);
    if (!fixed.contains('.')) return fixed;
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Parses a user-entered numeric string (e.g. "125.5", "1,200", "500") into
  /// integer minor units without using floating-point math.
  static int parseToMinorUnits(String raw, CurrencyInfo currency) {
    final cleaned = raw.replaceAll(',', '').trim();
    if (cleaned.isEmpty || cleaned == '.') return 0;

    final parts = cleaned.split('.');
    final wholeDigits = parts.first.replaceAll(RegExp(r'[^0-9]'), '');
    final wholeValue = wholeDigits.isEmpty ? 0 : int.tryParse(wholeDigits) ?? 0;

    if (!currency.supportsDecimals) {
      return wholeValue;
    }

    var fracValue = 0;
    if (parts.length > 1) {
      final fracDigits = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
      if (fracDigits.length == 1) {
        fracValue = (int.tryParse(fracDigits) ?? 0) * 10;
      } else if (fracDigits.length >= 2) {
        fracValue = int.tryParse(fracDigits.substring(0, 2)) ?? 0;
      }
    }

    return (wholeValue * 100) + fracValue;
  }

  /// Converts stored integer minor units back into an editable formatted string
  /// with thousands separators (e.g. 2000000 -> "20,000").
  static String toEditableString(int minorUnits, CurrencyInfo currency) {
    if (minorUnits <= 0) return '';
    final formatter = _wholeFormatter(currency.locale);
    if (!currency.supportsDecimals) {
      return formatter.format(minorUnits);
    }
    final major = minorUnits ~/ 100;
    final cents = minorUnits % 100;
    final majorFormatted = formatter.format(major);
    if (cents == 0) {
      return majorFormatted;
    }
    return '$majorFormatted.${cents.toString().padLeft(2, '0')}';
  }
}

/// Live [TextInputFormatter] that automatically formats numeric money inputs
/// with thousands commas (e.g. "20000" -> "20,000", "1000.5" -> "1,000.5")
/// while preserving cursor position and enforcing decimal rules.
class ThousandsAmountInputFormatter extends TextInputFormatter {
  ThousandsAmountInputFormatter({
    required this.allowDecimal,
    this.maxWholeDigits = 9,
  });

  final bool allowDecimal;
  final int maxWholeDigits;

  static final NumberFormat _wholeFormat = NumberFormat.decimalPattern('en_US');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawText = newValue.text;
    if (rawText.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Count meaningful characters (digits + first decimal point) before cursor.
    final rawCursor = newValue.selection.end.clamp(0, rawText.length);
    var meaningfulBeforeCursor = 0;
    var seenDotBeforeCursor = false;
    for (var i = 0; i < rawCursor; i++) {
      final ch = rawText[i];
      if (_isDigit(ch)) {
        meaningfulBeforeCursor++;
      } else if (allowDecimal && ch == '.' && !seenDotBeforeCursor) {
        seenDotBeforeCursor = true;
        meaningfulBeforeCursor++;
      }
    }

    // Sanitize into whole digits and optional decimal digits (max 2).
    final wholeBuf = StringBuffer();
    final fracBuf = StringBuffer();
    var hasDot = false;

    for (var i = 0; i < rawText.length; i++) {
      final ch = rawText[i];
      if (_isDigit(ch)) {
        if (hasDot) {
          if (fracBuf.length < 2) fracBuf.write(ch);
        } else {
          if (wholeBuf.length < maxWholeDigits) wholeBuf.write(ch);
        }
      } else if (allowDecimal && ch == '.' && !hasDot) {
        hasDot = true;
      }
    }

    var wholeStr = wholeBuf.toString();
    // Trim redundant leading zeros (keep single "0" when followed by decimal or alone).
    if (wholeStr.length > 1) {
      wholeStr = wholeStr.replaceFirst(RegExp(r'^0+'), '');
      if (wholeStr.isEmpty) wholeStr = '0';
    }
    if (wholeStr.isEmpty && hasDot) {
      wholeStr = '0';
    }

    final formattedWhole = wholeStr.isEmpty
        ? ''
        : _wholeFormat.format(int.parse(wholeStr));

    final formatted = hasDot
        ? '$formattedWhole.${fracBuf.toString()}'
        : formattedWhole;

    // Map meaningful character count back into formatted string cursor index.
    var newCursor = 0;
    var counted = 0;
    while (newCursor < formatted.length && counted < meaningfulBeforeCursor) {
      if (formatted[newCursor] != ',') {
        counted++;
      }
      newCursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: newCursor.clamp(0, formatted.length),
      ),
    );
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}

import '../database/app_database.dart';
import '../models/currency_info.dart';

/// Entry kind detected by the offline natural-language voice/text parser.
enum ParsedEntryKind { expense, income, save }

/// Structured result produced offline from a spoken or typed phrase such as:
/// - "Spent 150 on Jollibee lunch"
/// - "Got 15k salary"
/// - "Save 500 to Japan trip"
/// - "Paid 1,250 Meralco bill yesterday"
class ParsedVoiceEntry {
  const ParsedVoiceEntry({
    required this.rawText,
    required this.kind,
    required this.amountCents,
    required this.note,
    required this.occurredAt,
    this.matchedCategoryId,
    this.matchedJarId,
    this.matchedExplicitDate = false,
    this.matchedCommandPrefix = false,
    this.matchedExplicitCategory = false,
  });

  final String rawText;
  final ParsedEntryKind kind;
  final int amountCents;
  final String note;
  final DateTime occurredAt;
  final int? matchedCategoryId;
  final int? matchedJarId;
  final bool matchedExplicitDate;
  final bool matchedCommandPrefix;
  final bool matchedExplicitCategory;

  bool get hasAmount => amountCents > 0;

  ParsedVoiceEntry copyWith({
    String? rawText,
    ParsedEntryKind? kind,
    int? amountCents,
    String? note,
    DateTime? occurredAt,
    int? matchedCategoryId,
    int? matchedJarId,
    bool? matchedExplicitDate,
    bool? matchedCommandPrefix,
    bool? matchedExplicitCategory,
  }) {
    return ParsedVoiceEntry(
      rawText: rawText ?? this.rawText,
      kind: kind ?? this.kind,
      amountCents: amountCents ?? this.amountCents,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      matchedCategoryId: matchedCategoryId ?? this.matchedCategoryId,
      matchedJarId: matchedJarId ?? this.matchedJarId,
      matchedExplicitDate: matchedExplicitDate ?? this.matchedExplicitDate,
      matchedCommandPrefix: matchedCommandPrefix ?? this.matchedCommandPrefix,
      matchedExplicitCategory:
          matchedExplicitCategory ?? this.matchedExplicitCategory,
    );
  }
}

/// 100% offline, integer-cent-safe natural-language parser for voice and quick
/// conversational text logging in keepr.
///
/// Understands everyday English & casual Taglish phrases without any network
/// calls, API keys, or floating-point monetary arithmetic.
class VoiceEntryParser {
  const VoiceEntryParser._();

  static final RegExp _multiSpace = RegExp(r'\s+');
  static final RegExp _leadingCommandRegex = RegExp(
    r'^\s*(?:(?:hey|hi|ok|okay)\s+)?(?:keepr|keeper)?[\s,:-]*(?:(?:add|log|new|record)\s+)?(expenses?|spend|spent|gastos|income|incomes|earn|earned|save|saved|savings?|ipon|keep(?:\s+jar)?)\b[\s,:-]*',
    caseSensitive: false,
  );
  static final RegExp _daysAgoRegex = RegExp(
    r'\b(\d{1,2})\s+days?\s+ago\b',
    caseSensitive: false,
  );
  static final RegExp _monthDayRegex = RegExp(
    r'\b(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\s+(\d{1,2})(?:st|nd|rd|th)?\b',
    caseSensitive: false,
  );
  static final RegExp _leadingSignAmount = RegExp(
    r'(?:^|\s)([+-])\s*(?:[₱$€£¥₹]|php|usd|eur|gbp|jpy|krw|sgd|aud|cad|p)?\s*(\d[\d,]*(?:\.\d{1,2})?\s*[km]?\b)',
    caseSensitive: false,
  );
  static final RegExp _currencyPrefixedAmount = RegExp(
    r'(?:^|\s)(?:[₱$€£¥₹]|php|usd|eur|gbp|jpy|krw|sgd|aud|cad)\s*(\d[\d,]*(?:\.\d{1,2})?)([km])?(?=\s|$|[^\w.])',
    caseSensitive: false,
  );
  static final RegExp _currencySuffixedAmount = RegExp(
    r'(?:^|\s)(\d[\d,]*(?:\.\d{1,2})?)([km])?\s*(?:pesos?|peso|php|dollars?|bucks?|usd|eur|euros?|yen|won|baht|ringgit)\b',
    caseSensitive: false,
  );
  static final RegExp _plainNumberAmount = RegExp(
    r'(?:^|\s)(\d[\d,]*(?:\.\d{1,2})?)([km])?(?=\s|$|[^\w.])',
    caseSensitive: false,
  );

  static const Set<String> _incomeKeywords = {
    'salary',
    'sahod',
    'sweldo',
    'payday',
    'income',
    'earned',
    'earn',
    'received',
    'receive',
    'got',
    'bonus',
    'freelance',
    'commission',
    'refund',
    'allowance',
    'baon',
    'dividend',
    'sold',
    'benta',
    'kita',
    'payout',
    'reimbursement',
    'cashback',
  };

  static const List<String> _incomePhrases = [
    'got paid',
    'paid me',
    'side hustle',
    'extra income',
    'received money',
    'money in',
    'cash in',
  ];

  static const Set<String> _saveKeywords = {
    'save',
    'saved',
    'saving',
    'savings',
    'ipon',
    'jar',
    'deposit',
    'stash',
  };

  static const List<String> _savePhrases = [
    'set aside',
    'put in',
    'add to jar',
    'keep jar',
    'save to',
    'save for',
    'ipon sa',
    'ipon para',
  ];

  static const Set<String> _expenseKeywords = {
    'spent',
    'spend',
    'bought',
    'buy',
    'paid',
    'pay',
    'bumili',
    'bili',
    'bayad',
    'nagbayad',
    'gastos',
    'nagastos',
    'ordered',
    'order',
    'ate',
    'expense',
  };

  static const Set<String> _fillerWords = {
    'i',
    'just',
    'my',
    'the',
    'a',
    'an',
    'for',
    'on',
    'at',
    'to',
    'in',
    'into',
    'from',
    'of',
    'ng',
    'sa',
    'para',
    'ako',
    'spent',
    'spend',
    'bought',
    'buy',
    'paid',
    'pay',
    'bumili',
    'bili',
    'bayad',
    'nagbayad',
    'gastos',
    'nagastos',
    'got',
    'received',
    'receive',
    'earned',
    'earn',
    'save',
    'saved',
    'saving',
    'savings',
    'ipon',
    'put',
    'add',
    'added',
    'deposit',
    'keep',
    'jar',
    'expense',
    'income',
    'pesos',
    'peso',
    'php',
    'dollars',
    'dollar',
    'bucks',
    'usd',
    'eur',
    'euros',
    'yen',
    'won',
    'today',
    'ngayon',
    'yesterday',
    'kahapon',
    'tomorrow',
    'bukas',
    'last',
    'night',
    'kagabi',
    'worth',
    'cost',
  };

  /// Keyword groups mapped to default keepr category iconKeys / names.
  static const Map<String, List<String>> _categoryKeywordMap = {
    'coffee': [
      'coffee',
      'kape',
      'starbucks',
      'latte',
      'espresso',
      'cappuccino',
      'americano',
      'milktea',
      'milk tea',
      'boba',
      'cafe',
      'donut',
      'cake',
      'dessert',
      'ice cream',
      'treat',
      'treats',
      'pastry',
      'bakery',
    ],
    'restaurant': [
      'food',
      'lunch',
      'dinner',
      'breakfast',
      'brunch',
      'merienda',
      'snack',
      'snacks',
      'meal',
      'eat',
      'ate',
      'restaurant',
      'jollibee',
      'mcdo',
      'mcdonalds',
      'kfc',
      'chowking',
      'mang inasal',
      'pizza',
      'burger',
      'ramen',
      'sushi',
      'chicken',
      'rice',
      'ulam',
      'kain',
      'delivery',
      'grabfood',
      'foodpanda',
      'dining',
    ],
    'groceries': [
      'grocery',
      'groceries',
      'supermarket',
      'market',
      'palengke',
      'puregold',
      'robinsons',
      'snr',
      'landers',
      '7-eleven',
      '7 eleven',
      'alfamart',
      'ministop',
      'convenience',
      'vegetables',
      'fruits',
      'meat',
      'milk',
      'eggs',
      'bread',
      'pantry',
    ],
    'transport': [
      'transport',
      'grab',
      'uber',
      'angkas',
      'joyride',
      'moveit',
      'taxi',
      'cab',
      'jeep',
      'jeepney',
      'bus',
      'train',
      'mrt',
      'lrt',
      'commute',
      'fare',
      'pamasahe',
      'gas',
      'fuel',
      'petrol',
      'diesel',
      'parking',
      'toll',
      'easytrip',
      'autosweep',
      'flight',
      'ticket',
    ],
    'receipt': [
      'rent',
      'upa',
      'bill',
      'bills',
      'electric',
      'electricity',
      'meralco',
      'kuryente',
      'water',
      'maynilad',
      'tubig',
      'internet',
      'wifi',
      'pldt',
      'converge',
      'globe',
      'smart',
      'phone',
      'load',
      'postpaid',
      'utility',
      'utilities',
      'condo',
      'dues',
      'insurance',
      'tax',
      'tuition',
    ],
    'subscriptions': [
      'subscription',
      'subscriptions',
      'netflix',
      'spotify',
      'youtube',
      'disney',
      'icloud',
      'google one',
      'chatgpt',
      'gemini',
      'canva',
      'prime',
      'apple music',
      'membership',
    ],
    'health': [
      'health',
      'medicine',
      'meds',
      'gamot',
      'pharmacy',
      'mercury',
      'watsons',
      'doctor',
      'clinic',
      'hospital',
      'dentist',
      'dental',
      'checkup',
      'vitamins',
      'gym',
      'workout',
      'haircut',
      'salon',
      'barber',
      'skincare',
    ],
    'shopping': [
      'shop',
      'shopping',
      'shopee',
      'lazada',
      'tiktok shop',
      'amazon',
      'mall',
      'clothes',
      'shirt',
      'shoes',
      'bag',
      'gadget',
      'charger',
      'earphones',
      'gift',
    ],
  };

  static const Map<String, int> _wordUnits = {
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
  };

  static const Map<String, int> _wordTens = {
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
  };

  static const Map<String, int> _monthMap = {
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  static const Map<String, int> _weekdayMap = {
    'monday': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'friday': DateTime.friday,
    'saturday': DateTime.saturday,
    'sunday': DateTime.sunday,
  };

  /// Parses [input] into a structured [ParsedVoiceEntry] completely offline.
  static ParsedVoiceEntry parse(
    String input, {
    required CurrencyInfo currency,
    required List<Category> categories,
    required List<KeepJar> jars,
    DateTime? now,
    int? recalledCategoryId,
  }) {
    final referenceNow = now ?? DateTime.now();
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return ParsedVoiceEntry(
        rawText: '',
        kind: ParsedEntryKind.expense,
        amountCents: 0,
        note: '',
        occurredAt: referenceNow,
        matchedCategoryId: _fallbackExpenseCategoryId(categories),
      );
    }

    // 0. Alexa-style leading command word ("Expense, ...", "Income, ...", "Save, ...")
    // takes strict priority over ambiguous words later in the sentence.
    final commandExtract = _extractLeadingCommand(trimmed);
    final bodyText = commandExtract.remainingText;

    // 1. Extract date first so day numbers ("Jan 5", "2 days ago") are never
    // confused with monetary amounts.
    final dateExtract = _extractDate(bodyText, referenceNow);
    final textWithoutDate = dateExtract.remainingText;

    // 2. Extract leading sign + monetary amount in integer minor units.
    final amountExtract = _extractAmount(textWithoutDate, currency);

    // 3. Detect entry kind (Expense / Income / Save to Jar) and target jar.
    final matchedJar = _matchJar(bodyText, jars);
    final kind =
        commandExtract.kind ??
        _detectKind(
          rawLower: bodyText.toLowerCase(),
          leadingSign: amountExtract.leadingSign,
          hasMatchedJar: matchedJar != null,
          hasAnyJars: jars.isNotEmpty,
        );

    // 4. Build clean human-readable note.
    final note = _buildNote(
      remainingText: amountExtract.remainingText,
      kind: kind,
      matchedJar: matchedJar,
    );

    // 5. Match category for expenses (or "Other" for income).
    int? categoryId;
    int? jarId;
    var matchedExplicitCategory = false;
    if (kind == ParsedEntryKind.save) {
      jarId = matchedJar?.id ?? (jars.isNotEmpty ? jars.first.id : null);
    } else if (kind == ParsedEntryKind.income) {
      categoryId = _incomeCategoryId(categories);
    } else {
      final catMatch = _matchExpenseCategory(
        rawText: bodyText,
        cleanNote: note,
        categories: categories,
        recalledCategoryId: recalledCategoryId,
      );
      categoryId = catMatch.categoryId;
      matchedExplicitCategory = catMatch.isExplicit;
    }

    return ParsedVoiceEntry(
      rawText: trimmed,
      kind: kind,
      amountCents: amountExtract.amountCents,
      note: note,
      occurredAt: dateExtract.date,
      matchedCategoryId: categoryId,
      matchedJarId: jarId,
      matchedExplicitDate: dateExtract.matchedExplicitDate,
      matchedCommandPrefix: commandExtract.kind != null,
      matchedExplicitCategory: matchedExplicitCategory,
    );
  }

  static _CommandExtraction _extractLeadingCommand(String input) {
    final match = _leadingCommandRegex.firstMatch(input);
    if (match == null) {
      return _CommandExtraction(kind: null, remainingText: input);
    }
    final cmd = match.group(1)!.toLowerCase().trim();
    final ParsedEntryKind kind;
    if (cmd.startsWith('expense') ||
        cmd == 'spend' ||
        cmd == 'spent' ||
        cmd == 'gastos') {
      kind = ParsedEntryKind.expense;
    } else if (cmd.startsWith('income') || cmd == 'earn' || cmd == 'earned') {
      kind = ParsedEntryKind.income;
    } else {
      kind = ParsedEntryKind.save;
    }
    final remaining = input.substring(match.end).trim();
    return _CommandExtraction(kind: kind, remainingText: remaining);
  }

  static _DateExtraction _extractDate(String input, DateTime now) {
    final lower = input.toLowerCase();
    final today = DateTime(now.year, now.month, now.day, now.hour, now.minute);

    // "yesterday" / "kahapon" / "last night" / "kagabi"
    final yesterdayRegex = RegExp(
      r'\b(yesterday|kahapon|last\s+night|kagabi)\b',
      caseSensitive: false,
    );
    if (yesterdayRegex.hasMatch(lower)) {
      return _DateExtraction(
        date: today.subtract(const Duration(days: 1)),
        remainingText: input.replaceAll(yesterdayRegex, ' '),
        matchedExplicitDate: true,
      );
    }

    // "tomorrow" / "bukas"
    final tomorrowRegex = RegExp(
      r'\b(tomorrow|bukas)\b',
      caseSensitive: false,
    );
    if (tomorrowRegex.hasMatch(lower)) {
      return _DateExtraction(
        date: today.add(const Duration(days: 1)),
        remainingText: input.replaceAll(tomorrowRegex, ' '),
        matchedExplicitDate: true,
      );
    }

    // "today" / "ngayon"
    final todayRegex = RegExp(r'\b(today|ngayon)\b', caseSensitive: false);
    if (todayRegex.hasMatch(lower)) {
      return _DateExtraction(
        date: today,
        remainingText: input.replaceAll(todayRegex, ' '),
        matchedExplicitDate: true,
      );
    }

    // "2 days ago"
    final daysAgoMatch = _daysAgoRegex.firstMatch(input);
    if (daysAgoMatch != null) {
      final days = int.tryParse(daysAgoMatch.group(1) ?? '') ?? 0;
      if (days > 0 && days <= 90) {
        return _DateExtraction(
          date: today.subtract(Duration(days: days)),
          remainingText: input.replaceRange(
            daysAgoMatch.start,
            daysAgoMatch.end,
            ' ',
          ),
          matchedExplicitDate: true,
        );
      }
    }

    // "last monday" .. "last sunday"
    final lastWeekdayRegex = RegExp(
      r'\blast\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
      caseSensitive: false,
    );
    final weekdayMatch = lastWeekdayRegex.firstMatch(input);
    if (weekdayMatch != null) {
      final target = _weekdayMap[weekdayMatch.group(1)!.toLowerCase()];
      if (target != null) {
        var delta = (now.weekday - target) % 7;
        if (delta == 0) delta = 7;
        return _DateExtraction(
          date: today.subtract(Duration(days: delta)),
          remainingText: input.replaceRange(
            weekdayMatch.start,
            weekdayMatch.end,
            ' ',
          ),
          matchedExplicitDate: true,
        );
      }
    }

    // "Jan 5" / "December 30"
    final monthDayMatch = _monthDayRegex.firstMatch(input);
    if (monthDayMatch != null) {
      final month = _monthMap[monthDayMatch.group(1)!.toLowerCase()];
      final day = int.tryParse(monthDayMatch.group(2) ?? '');
      if (month != null && day != null && day >= 1 && day <= 31) {
        final daysInMonth = DateTime(now.year, month + 1, 0).day;
        final safeDay = day.clamp(1, daysInMonth);
        return _DateExtraction(
          date: DateTime(now.year, month, safeDay, now.hour, now.minute),
          remainingText: input.replaceRange(
            monthDayMatch.start,
            monthDayMatch.end,
            ' ',
          ),
          matchedExplicitDate: true,
        );
      }
    }

    return _DateExtraction(
      date: today,
      remainingText: input,
      matchedExplicitDate: false,
    );
  }

  static _AmountExtraction _extractAmount(String input, CurrencyInfo currency) {
    // Priority 1: explicit +/- signed amount ("+5000", "-150", "+₱2k")
    final signMatch = _leadingSignAmount.firstMatch(input);
    if (signMatch != null) {
      final sign = signMatch.group(1)!;
      final token = signMatch.group(2)!.replaceAll(_multiSpace, '');
      final cents = _parseNumericTokenToMinorUnits(token, currency);
      if (cents > 0) {
        return _AmountExtraction(
          amountCents: cents,
          leadingSign: sign,
          remainingText: input.replaceRange(signMatch.start, signMatch.end, ' '),
        );
      }
    }

    // Priority 2: currency-prefixed ("₱150", "$12.50", "PHP 1,500", "₱1.5k")
    final prefixMatch = _currencyPrefixedAmount.firstMatch(input);
    if (prefixMatch != null) {
      final numPart = prefixMatch.group(1)!;
      final suffix = prefixMatch.group(2) ?? '';
      final cents = _parseNumericTokenToMinorUnits('$numPart$suffix', currency);
      if (cents > 0) {
        return _AmountExtraction(
          amountCents: cents,
          remainingText: input.replaceRange(
            prefixMatch.start,
            prefixMatch.end,
            ' ',
          ),
        );
      }
    }

    // Priority 3: currency-suffixed ("150 pesos", "2k php", "25 dollars")
    final suffixMatch = _currencySuffixedAmount.firstMatch(input);
    if (suffixMatch != null) {
      final numPart = suffixMatch.group(1)!;
      final suffix = suffixMatch.group(2) ?? '';
      final cents = _parseNumericTokenToMinorUnits('$numPart$suffix', currency);
      if (cents > 0) {
        return _AmountExtraction(
          amountCents: cents,
          remainingText: input.replaceRange(
            suffixMatch.start,
            suffixMatch.end,
            ' ',
          ),
        );
      }
    }

    // Priority 4: standalone numeric token ("150 lunch", "coffee 185", "1.5k")
    // Skip numbers glued into brand names like "7-eleven" by checking boundaries.
    for (final match in _plainNumberAmount.allMatches(input)) {
      final start = match.start;
      final end = match.end;
      // Avoid matching the "7" in "7-eleven" or "7-11".
      if (end < input.length && input[end] == '-') continue;
      if (start > 0 && input[start - 1] == '-') continue;

      final numPart = match.group(1)!;
      final suffix = match.group(2) ?? '';
      final cents = _parseNumericTokenToMinorUnits('$numPart$suffix', currency);
      if (cents > 0) {
        return _AmountExtraction(
          amountCents: cents,
          remainingText: input.replaceRange(start, end, ' '),
        );
      }
    }

    // Priority 5: spoken English number words ("two hundred", "one thousand five hundred")
    final spokenExtract = _extractSpokenNumber(input, currency);
    if (spokenExtract != null) return spokenExtract;

    return _AmountExtraction(amountCents: 0, remainingText: input);
  }

  /// Pure integer-safe conversion for numeric tokens including `k`/`m` suffixes.
  static int _parseNumericTokenToMinorUnits(
    String rawToken,
    CurrencyInfo currency,
  ) {
    final cleaned = rawToken.replaceAll(',', '').trim().toLowerCase();
    if (cleaned.isEmpty) return 0;

    int shiftDigits = 0;
    String numberStr = cleaned;
    if (cleaned.endsWith('k')) {
      shiftDigits = 3;
      numberStr = cleaned.substring(0, cleaned.length - 1);
    } else if (cleaned.endsWith('m')) {
      shiftDigits = 6;
      numberStr = cleaned.substring(0, cleaned.length - 1);
    }

    if (shiftDigits == 0) {
      return MoneyFormatter.parseToMinorUnits(numberStr, currency);
    }

    // Shift decimal point right by [shiftDigits] using pure string manipulation
    // so "1.5k" -> "1500" with zero floating-point rounding drift.
    final parts = numberStr.split('.');
    if (parts.length > 2) return 0;
    final whole = parts[0].replaceAll(RegExp(r'[^0-9]'), '');
    final frac = parts.length == 2
        ? parts[1].replaceAll(RegExp(r'[^0-9]'), '')
        : '';
    if (whole.isEmpty && frac.isEmpty) return 0;

    String expanded;
    if (frac.length <= shiftDigits) {
      expanded = '$whole$frac${'0' * (shiftDigits - frac.length)}';
    } else {
      final intPart = '$whole${frac.substring(0, shiftDigits)}';
      final remFrac = frac.substring(shiftDigits);
      expanded = '$intPart.$remFrac';
    }
    return MoneyFormatter.parseToMinorUnits(expanded, currency);
  }

  static _AmountExtraction? _extractSpokenNumber(
    String input,
    CurrencyInfo currency,
  ) {
    final tokenRegex = RegExp(r'[A-Za-z]+');
    final matches = tokenRegex.allMatches(input).toList(growable: false);
    if (matches.isEmpty) return null;

    int bestStart = -1;
    int bestEnd = -1;
    int bestValue = 0;

    var i = 0;
    while (i < matches.length) {
      final startWord = matches[i].group(0)!.toLowerCase();
      if (!_isNumberWord(startWord)) {
        i++;
        continue;
      }

      var total = 0;
      var current = 0;
      var consumed = false;
      final runStartIdx = i;
      var runEndIdx = i;

      while (i < matches.length) {
        final w = matches[i].group(0)!.toLowerCase();
        if (w == 'and' && consumed) {
          i++;
          continue;
        }
        if (_wordUnits.containsKey(w)) {
          current += _wordUnits[w]!;
          consumed = true;
          runEndIdx = i;
          i++;
        } else if (_wordTens.containsKey(w)) {
          current += _wordTens[w]!;
          consumed = true;
          runEndIdx = i;
          i++;
        } else if (w == 'hundred') {
          current = (current == 0 ? 1 : current) * 100;
          consumed = true;
          runEndIdx = i;
          i++;
        } else if (w == 'thousand') {
          total += (current == 0 ? 1 : current) * 1000;
          current = 0;
          consumed = true;
          runEndIdx = i;
          i++;
        } else {
          break;
        }
      }

      final value = total + current;
      if (consumed && value > 0 && value > bestValue) {
        bestValue = value;
        bestStart = matches[runStartIdx].start;
        bestEnd = matches[runEndIdx].end;
      }
    }

    if (bestValue <= 0 || bestStart < 0) return null;
    final cents = MoneyFormatter.parseToMinorUnits('$bestValue', currency);
    if (cents <= 0) return null;

    return _AmountExtraction(
      amountCents: cents,
      remainingText: input.replaceRange(bestStart, bestEnd, ' '),
    );
  }

  static bool _isNumberWord(String word) {
    return _wordUnits.containsKey(word) ||
        _wordTens.containsKey(word) ||
        word == 'hundred' ||
        word == 'thousand';
  }

  static ParsedEntryKind _detectKind({
    required String rawLower,
    required String? leadingSign,
    required bool hasMatchedJar,
    required bool hasAnyJars,
  }) {
    if (leadingSign == '+') return ParsedEntryKind.income;
    if (leadingSign == '-') return ParsedEntryKind.expense;

    final words = RegExp(r'[a-z]+')
        .allMatches(rawLower)
        .map((m) => m.group(0)!)
        .toSet();

    final hasSaveCue =
        words.any(_saveKeywords.contains) ||
        _savePhrases.any(rawLower.contains);
    if (hasSaveCue && (hasAnyJars || hasMatchedJar)) {
      return ParsedEntryKind.save;
    }

    final hasIncomeCue =
        words.any(_incomeKeywords.contains) ||
        _incomePhrases.any(rawLower.contains);
    final hasExplicitExpenseCue = words.any(_expenseKeywords.contains);

    if (hasIncomeCue && !hasExplicitExpenseCue) {
      return ParsedEntryKind.income;
    }
    if (hasMatchedJar && !hasExplicitExpenseCue && !hasIncomeCue) {
      return ParsedEntryKind.save;
    }

    return ParsedEntryKind.expense;
  }

  static KeepJar? _matchJar(String rawText, List<KeepJar> jars) {
    if (jars.isEmpty) return null;
    final lower = rawText.toLowerCase();
    final inputWords = RegExp(r'[a-z0-9]+')
        .allMatches(lower)
        .map((m) => m.group(0)!)
        .where((w) => w.length >= 3 && !_fillerWords.contains(w))
        .toSet();

    KeepJar? best;
    var bestScore = 0;
    for (final jar in jars) {
      final nameLower = jar.name.trim().toLowerCase();
      if (nameLower.isEmpty) continue;
      if (lower.contains(nameLower)) {
        return jar;
      }
      final jarWords = RegExp(r'[a-z0-9]+')
          .allMatches(nameLower)
          .map((m) => m.group(0)!)
          .where((w) => w.length >= 3)
          .toSet();
      final overlap = jarWords.intersection(inputWords).length;
      if (overlap > bestScore) {
        bestScore = overlap;
        best = jar;
      }
    }
    return bestScore > 0 ? best : null;
  }

  static _CategoryMatch _matchExpenseCategory({
    required String rawText,
    required String cleanNote,
    required List<Category> categories,
    int? recalledCategoryId,
  }) {
    if (categories.isEmpty) {
      return const _CategoryMatch(categoryId: null, isExplicit: false);
    }
    final lower = rawText.toLowerCase();

    // 1. Direct match on user's own active category names (supports custom categories).
    for (final cat in categories) {
      final nameLower = cat.name.trim().toLowerCase();
      if (nameLower.length >= 3 && lower.contains(nameLower)) {
        return _CategoryMatch(categoryId: cat.id, isExplicit: true);
      }
      final nameParts = nameLower
          .split(RegExp(r'[^a-z0-9]+'))
          .where((p) => p.length >= 4 && p != 'other' && p != 'care');
      for (final part in nameParts) {
        if (RegExp('\\b${RegExp.escape(part)}\\b').hasMatch(lower)) {
          return _CategoryMatch(categoryId: cat.id, isExplicit: true);
        }
      }
    }

    // 2. Rich keyword-to-iconKey dictionary.
    for (final entry in _categoryKeywordMap.entries) {
      final iconKey = entry.key;
      final matchedKeyword = entry.value.any((kw) {
        if (kw.contains(' ') || kw.contains('-')) {
          return lower.contains(kw);
        }
        return RegExp('\\b${RegExp.escape(kw)}\\b').hasMatch(lower);
      });
      if (!matchedKeyword) continue;

      for (final cat in categories) {
        if (cat.iconKey.toLowerCase() == iconKey) {
          return _CategoryMatch(categoryId: cat.id, isExplicit: true);
        }
      }
      // Fallback: match by category name hint if user changed iconKey.
      for (final cat in categories) {
        if (cat.name.toLowerCase().contains(iconKey)) {
          return _CategoryMatch(categoryId: cat.id, isExplicit: true);
        }
      }
    }

    // 3. Offline SQLite smart recall from past transaction notes.
    if (recalledCategoryId != null &&
        categories.any((c) => c.id == recalledCategoryId)) {
      return _CategoryMatch(categoryId: recalledCategoryId, isExplicit: true);
    }

    // 4. Neutral fallback ("Other" / "General") so uncategorized phrases like
    // "spend 5,000" never get falsely tagged as "Food & Dining".
    return _CategoryMatch(
      categoryId: _fallbackExpenseCategoryId(categories),
      isExplicit: false,
    );
  }

  static int? _fallbackExpenseCategoryId(List<Category> categories) {
    if (categories.isEmpty) return null;
    for (final c in categories) {
      final name = c.name.trim().toLowerCase();
      if (name == 'other' || name == 'general') return c.id;
    }
    for (final c in categories) {
      if (!c.isRecurring) return c.id;
    }
    return categories.first.id;
  }

  static int? _incomeCategoryId(List<Category> categories) {
    if (categories.isEmpty) return null;
    for (final c in categories) {
      if (c.name.toLowerCase() == 'other') return c.id;
    }
    return categories.first.id;
  }

  static String _buildNote({
    required String remainingText,
    required ParsedEntryKind kind,
    required KeepJar? matchedJar,
  }) {
    // Strip currency symbols & stray punctuation.
    var cleaned = remainingText
        .replaceAll(RegExp(r'[₱$€£¥₹,+]'), ' ')
        .replaceAll(RegExp(r'(^|\s)[-–—](\s|$)'), ' ')
        .replaceAll(RegExp(r'[^\w\s&/-]'), ' ')
        .replaceAll(_multiSpace, ' ')
        .trim();

    if (cleaned.isEmpty) {
      return switch (kind) {
        ParsedEntryKind.income => 'Income',
        ParsedEntryKind.save => matchedJar?.name ?? 'Keep Jar',
        ParsedEntryKind.expense => '',
      };
    }

    final words = cleaned.split(' ');
    final kept = <String>[];
    for (final w in words) {
      final lower = w.toLowerCase();
      // Keep income source words like "Salary", "Bonus", "Freelance", "Refund".
      if (kind == ParsedEntryKind.income && _incomeKeywords.contains(lower)) {
        if (lower != 'got' &&
            lower != 'received' &&
            lower != 'receive' &&
            lower != 'earned' &&
            lower != 'earn' &&
            lower != 'income') {
          kept.add(w);
        }
        continue;
      }
      if (_fillerWords.contains(lower)) continue;
      kept.add(w);
    }

    final result = kept.join(' ').trim();
    if (result.isEmpty) {
      return switch (kind) {
        ParsedEntryKind.income => 'Income',
        ParsedEntryKind.save => matchedJar?.name ?? 'Keep Jar',
        ParsedEntryKind.expense => '',
      };
    }

    // Capitalize first letter cleanly without mangling brand names (e.g., "iPhone").
    return result[0].toUpperCase() + result.substring(1);
  }
}

class _CategoryMatch {
  const _CategoryMatch({
    required this.categoryId,
    required this.isExplicit,
  });

  final int? categoryId;
  final bool isExplicit;
}

class _CommandExtraction {
  const _CommandExtraction({
    required this.kind,
    required this.remainingText,
  });

  final ParsedEntryKind? kind;
  final String remainingText;
}

class _DateExtraction {
  const _DateExtraction({
    required this.date,
    required this.remainingText,
    required this.matchedExplicitDate,
  });

  final DateTime date;
  final String remainingText;
  final bool matchedExplicitDate;
}

class _AmountExtraction {
  const _AmountExtraction({
    required this.amountCents,
    required this.remainingText,
    this.leadingSign,
  });

  final int amountCents;
  final String remainingText;
  final String? leadingSign;
}

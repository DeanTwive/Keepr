import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/currency_info.dart';
import 'package:keepr/core/utils/voice_entry_parser.dart';

void main() {
  final now = DateTime(2027, 1, 2, 10, 30);
  final php = CurrencyCatalog.byCode('PHP');
  final jpy = CurrencyCatalog.byCode('JPY');

  List<Category> sampleCategories() => [
    const Category(
      id: 1,
      name: 'Food & Dining',
      iconKey: 'restaurant',
      colorKey: 'sage',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: false,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: true,
      isArchived: false,
      sortOrder: 0,
    ),
    const Category(
      id: 2,
      name: 'Coffee & Treats',
      iconKey: 'coffee',
      colorKey: 'terracotta',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: false,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: true,
      isArchived: false,
      sortOrder: 1,
    ),
    const Category(
      id: 3,
      name: 'Groceries',
      iconKey: 'groceries',
      colorKey: 'teal',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: false,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: false,
      isArchived: false,
      sortOrder: 2,
    ),
    const Category(
      id: 4,
      name: 'Transport',
      iconKey: 'transport',
      colorKey: 'slate',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: false,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: false,
      isArchived: false,
      sortOrder: 3,
    ),
    const Category(
      id: 5,
      name: 'Rent & Bills',
      iconKey: 'receipt',
      colorKey: 'amber',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: true,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: false,
      isArchived: false,
      sortOrder: 4,
    ),
    const Category(
      id: 6,
      name: 'Other',
      iconKey: 'category',
      colorKey: 'stone',
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      isRecurring: false,
      dueDayOfMonth: 1,
      rolloverEnabled: false,
      isWatchlisted: false,
      isArchived: false,
      sortOrder: 5,
    ),
  ];

  List<KeepJar> sampleJars() => [
    KeepJar(
      id: 10,
      name: 'Japan Trip',
      targetCents: 5000000,
      savedCents: 500000,
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      iconKey: 'travel',
      colorKey: 'teal',
      highestMilestoneCelebrated: 0,
      createdAt: now,
    ),
    KeepJar(
      id: 11,
      name: 'Emergency Fund',
      targetCents: 10000000,
      savedCents: 1000000,
      budgetLimitCents: 0,
      budgetCycle: 'monthly',
      iconKey: 'shield',
      colorKey: 'sage',
      highestMilestoneCelebrated: 0,
      createdAt: now,
    ),
  ];

  group('VoiceEntryParser (100% offline, integer-cent safe)', () {
    test('parses natural expense phrases with category and clean note', () {
      final parsed = VoiceEntryParser.parse(
        'Spent 150 on Jollibee lunch',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );

      expect(parsed.kind, ParsedEntryKind.expense);
      expect(parsed.amountCents, 15000);
      expect(parsed.matchedCategoryId, 1); // Food & Dining
      expect(parsed.note, 'Jollibee lunch');
      expect(parsed.occurredAt.day, now.day);
    });

    test('parses Taglish phrases and avoids 7-Eleven number collision', () {
      final coffee = VoiceEntryParser.parse(
        'Bumili ng 85 milk tea',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(coffee.kind, ParsedEntryKind.expense);
      expect(coffee.amountCents, 8500);
      expect(coffee.matchedCategoryId, 2); // Coffee & Treats

      final convenience = VoiceEntryParser.parse(
        '7-Eleven 95',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(convenience.amountCents, 9500);
      expect(convenience.matchedCategoryId, 3); // Groceries
    });

    test('parses k shorthand, commas, decimals, and dates cleanly', () {
      final bill = VoiceEntryParser.parse(
        'Paid 1,250.50 Meralco electric bill yesterday',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(bill.kind, ParsedEntryKind.expense);
      expect(bill.amountCents, 125050);
      expect(bill.matchedCategoryId, 5); // Rent & Bills
      expect(bill.occurredAt.day, 1);
      expect(bill.matchedExplicitDate, isTrue);

      final grab = VoiceEntryParser.parse(
        'Grab 1.5k 2 days ago',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(grab.amountCents, 150000);
      expect(grab.matchedCategoryId, 4); // Transport
      expect(grab.occurredAt.year, 2026);
      expect(grab.occurredAt.month, 12);
      expect(grab.occurredAt.day, 31);
    });

    test('parses spoken English number words', () {
      final parsed = VoiceEntryParser.parse(
        'Spent two hundred fifty on dinner',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(parsed.kind, ParsedEntryKind.expense);
      expect(parsed.amountCents, 25000);
      expect(parsed.matchedCategoryId, 1);
      expect(parsed.note, 'Dinner');
    });

    test('parses income phrases and leading + sign', () {
      final salary = VoiceEntryParser.parse(
        'Got 15k salary',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(salary.kind, ParsedEntryKind.income);
      expect(salary.amountCents, 1500000);
      expect(salary.note, 'Salary');

      final bonus = VoiceEntryParser.parse(
        '+3,500 bonus',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(bonus.kind, ParsedEntryKind.income);
      expect(bonus.amountCents, 350000);
      expect(bonus.note, 'Bonus');
    });

    test('parses Keep Jar savings and matches jar name', () {
      final save = VoiceEntryParser.parse(
        'Save 500 to Japan trip',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(save.kind, ParsedEntryKind.save);
      expect(save.amountCents, 50000);
      expect(save.matchedJarId, 10);

      final ipon = VoiceEntryParser.parse(
        'Ipon 1000 emergency',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(ipon.kind, ParsedEntryKind.save);
      expect(ipon.amountCents, 100000);
      expect(ipon.matchedJarId, 11);
    });

    test('handles zero-decimal currencies and offline note recall', () {
      final ramen = VoiceEntryParser.parse(
        '1500 ramen',
        currency: jpy,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(ramen.amountCents, 1500);
      expect(ramen.matchedCategoryId, 1);

      final recalled = VoiceEntryParser.parse(
        '200 Ace Hardware',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
        recalledCategoryId: 6,
      );
      expect(recalled.matchedCategoryId, 6);
    });

    test('Alexa-style leading Expense / Income / Save commands take strict priority', () {
      // "Expense" overrides income-like words like "allowance" or "gift".
      final exp = VoiceEntryParser.parse(
        'Expense, 300 allowance for kid',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(exp.kind, ParsedEntryKind.expense);
      expect(exp.matchedCommandPrefix, isTrue);
      expect(exp.amountCents, 30000);
      expect(exp.note, 'Allowance kid');

      // "Income" overrides expense-like verbs like "paid" or food words.
      final inc = VoiceEntryParser.parse(
        'Income, paid 5k client project',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(inc.kind, ParsedEntryKind.income);
      expect(inc.matchedCommandPrefix, isTrue);
      expect(inc.amountCents, 500000);
      expect(inc.note, 'Client project');

      // "Hey keepr, save 500 Japan Trip" works like a voice assistant wake command.
      final sav = VoiceEntryParser.parse(
        'Hey keepr, save 500 Japan Trip',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(sav.kind, ParsedEntryKind.save);
      expect(sav.matchedCommandPrefix, isTrue);
      expect(sav.amountCents, 50000);
      expect(sav.matchedJarId, 10);
    });

    test('uncategorized expense phrases default to neutral Other category', () {
      final uncategorized = VoiceEntryParser.parse(
        'spend \$5,000',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(uncategorized.kind, ParsedEntryKind.expense);
      expect(uncategorized.amountCents, 500000);
      expect(uncategorized.matchedCategoryId, 6); // Other (never Food & Dining)
      expect(uncategorized.matchedExplicitCategory, isFalse);

      final explicit = VoiceEntryParser.parse(
        'Expense 250 lunch',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(explicit.matchedCategoryId, 1); // Food & Dining
      expect(explicit.matchedExplicitCategory, isTrue);
    });

    test('returns hasAmount=false gracefully when no number is present', () {
      final parsed = VoiceEntryParser.parse(
        'Bought coffee at the mall',
        currency: php,
        categories: sampleCategories(),
        jars: sampleJars(),
        now: now,
      );
      expect(parsed.hasAmount, isFalse);
      expect(parsed.amountCents, 0);
    });
  });
}

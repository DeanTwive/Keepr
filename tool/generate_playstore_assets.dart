import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/database/app_database.dart';
import 'package:keepr/core/models/budget_cycle.dart';
import 'package:keepr/core/providers/app_providers.dart';
import 'package:keepr/core/theme/keepr_theme.dart';
import 'package:keepr/core/utils/installment_calculator.dart';
import 'package:keepr/features/budgets/presentation/budgets_screen.dart';
import 'package:keepr/features/dashboard/presentation/home_dashboard_screen.dart';
import 'package:keepr/features/shell/app_shell.dart';

/// Generates publication-ready Google Play Store PNG assets directly from the
/// real `keepr` Flutter app widgets (zero mocked UI, exact pixel dimensions):
/// - `playstore/graphics/app_icon_512.png` (512×512)
/// - `playstore/graphics/feature_graphic_1024x500.png` (1024×500)
/// - `playstore/screenshots/phone/01..07_*.png` (1080×1920 framed store promos)
/// - `playstore/screenshots/raw/01..07_*.png` (1080×1920 raw full-bleed screens)
///
/// Run with:
/// `flutter test tool/generate_playstore_assets.dart`
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadRealFonts();
    Directory('playstore/graphics').createSync(recursive: true);
    Directory('playstore/screenshots/phone').createSync(recursive: true);
    Directory('playstore/screenshots/raw').createSync(recursive: true);
  });

  testWidgets('generates Google Play Store icon, feature graphic, and 7 screenshots', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    try {
      await tester.runAsync(() async {
        await _seedShowcaseData(db);
      });

      // ---------------------------------------------------------------------
      // 1. App Icon (512 × 512 px @ 1x logical)
      // ---------------------------------------------------------------------
      await _renderGraphicToPng(
        tester,
        logicalSize: const Size(512, 512),
        pixelRatio: 1.0,
        outputPath: 'playstore/graphics/app_icon_512.png',
        child: const _KeeprAppIconArtwork(),
      );

      // ---------------------------------------------------------------------
      // 2. Feature Graphic (1024 × 500 px @ 1x logical)
      // ---------------------------------------------------------------------
      await _renderGraphicToPng(
        tester,
        logicalSize: const Size(1024, 500),
        pixelRatio: 1.0,
        outputPath: 'playstore/graphics/feature_graphic_1024x500.png',
        child: const _KeeprFeatureGraphicArtwork(),
      );

      // ---------------------------------------------------------------------
      // 3. Real Phone Screenshots (400 × 711.11 logical @ 2.7 DPR = 1080 × 1920)
      //    Matches modern 400dp+ Android phones for clean, uncramped cards.
      // ---------------------------------------------------------------------
      const phoneDpr = 2.7;
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = phoneDpr;
      tester.view.padding = const FakeViewPadding(top: 20 * phoneDpr, bottom: 0);
      tester.view.viewPadding = const FakeViewPadding(
        top: 20 * phoneDpr,
        bottom: 0,
      );
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
        tester.view.resetViewPadding();
      });

      final rawKey = GlobalKey();
      final framedKey = GlobalKey();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: RepaintBoundary(
            key: rawKey,
            child: const _RealFontKeeprApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Capture all 7 raw 1080×1920 PNGs while driving the live app, then
      // render all 7 framed Play Store promo cards cleanly at the end.
      final capturedRawShots = <({
        String fileName,
        Uint8List bytes,
        String badge,
        String headline,
        String subtitle,
        Color bgStart,
        Color bgEnd,
      })>[];

      Future<void> snap({
        required String fileName,
        required String badge,
        required String headline,
        required String subtitle,
        Color bgStart = const Color(0xFF1F4E3A),
        Color bgEnd = const Color(0xFF2D6A4F),
      }) async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final bytes = await _captureBoundaryPng(
          tester,
          rawKey,
          pixelRatio: phoneDpr,
        );
        await tester.runAsync(() async {
          await File('playstore/screenshots/raw/$fileName').writeAsBytes(bytes);
        });
        capturedRawShots.add((
          fileName: fileName,
          bytes: bytes,
          badge: badge,
          headline: headline,
          subtitle: subtitle,
          bgStart: bgStart,
          bgEnd: bgEnd,
        ));
      }

      // Shot 01: Home Keep Room (Safe to Spend Hero)
      await snap(
        fileName: '01_home_keep_room.png',
        badge: 'KEEP ROOM',
        headline: 'Know what’s safe\nto spend today',
        subtitle: 'One calm number after upcoming bills are set aside.',
      );

      // Shot 02: Interactive Spending Calendar (scroll so full month grid is centered)
      final homeScrollable = find
          .descendant(
            of: find.byType(HomeDashboardScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(homeScrollable).position.jumpTo(490);
      await tester.pumpAndSettle();
      await snap(
        fileName: '02_spending_calendar.png',
        badge: 'SPENDING CALENDAR',
        headline: 'See your month\nat a glance',
        subtitle: 'Clear − expenses and + income. Tap any day to log.',
      );

      // Scroll Home back to top before opening sheets.
      tester.state<ScrollableState>(homeScrollable).position.jumpTo(0);
      await tester.pumpAndSettle();

      // Shot 03: Check a Buy Affordability Verdict Sheet
      await tester.tap(find.text('Check a buy'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '2500');
      await tester.enterText(find.byType(TextField).at(1), 'Running shoes');
      await tester.pumpAndSettle();
      await snap(
        fileName: '06_check_a_buy.png',
        badge: 'CHECK A BUY',
        headline: 'Check if it fits\nbefore you buy',
        subtitle: 'Instant budget verdict without guesswork or guilt.',
        bgStart: const Color(0xFF1A4738),
        bgEnd: const Color(0xFF0F766E),
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Shot 04: Quick Add with Installment / Loan split preview
      await tester.tap(find.byTooltip('Quick add expense'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '6000');
      await tester.enterText(find.byType(TextField).at(1), 'Headphones');
      await tester.pumpAndSettle();
      final sheetScrollable = find.byType(SingleChildScrollView).last;
      await tester.drag(sheetScrollable, const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Repeat or split payment'));
      await tester.pumpAndSettle();
      await tester.drag(sheetScrollable, const Offset(0, -220));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Installment'));
      await tester.pumpAndSettle();
      await tester.drag(sheetScrollable, const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 mo'));
      await tester.pumpAndSettle();
      await tester.drag(sheetScrollable, const Offset(0, -100));
      await tester.pumpAndSettle();
      await snap(
        fileName: '03_quick_add.png',
        badge: 'QUICK ADD',
        headline: 'Log in seconds or\nsplit into months',
        subtitle: 'Expenses, income, subscriptions, and exact installments.',
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Shot 05: Budgets & Upcoming Scheduled Bills
      await tester.tap(find.text('Budgets'));
      await tester.pumpAndSettle();
      final budgetsScrollable = find
          .descendant(
            of: find.byType(BudgetsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(budgetsScrollable).position.jumpTo(230);
      await tester.pumpAndSettle();
      await snap(
        fileName: '04_budgets_upcoming_bills.png',
        badge: 'UPCOMING BILLS',
        headline: 'Future bills stay\nout of this month',
        subtitle: 'Schedule due dates and mark paid with a single tap.',
      );

      // Shot 06: Keep Jars & Savings Milestones
      await tester.tap(find.text('Jars'));
      await tester.pumpAndSettle();
      await snap(
        fileName: '05_keep_jars.png',
        badge: 'KEEP JARS',
        headline: 'Give your savings\na clear name',
        subtitle: 'Track goals, daily pace, and 25–100% milestones.',
      );

      // Shot 07: Custom Whole-Page Ocean Theme in Settings (100% Offline)
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await db.updateProfile(themeColorValue: 0xFF1D6FA5); // Ocean theme
      });
      await tester.pumpAndSettle();
      await snap(
        fileName: '07_custom_themes_offline.png',
        badge: '100% OFFLINE',
        headline: 'Make keepr yours\n— privately',
        subtitle: 'Whole-page custom themes. Zero accounts or tracking.',
        bgStart: const Color(0xFF154E78),
        bgEnd: const Color(0xFF1D6FA5),
      );

      // Render all 7 framed Play Store 1080×1920 marketing screenshots!
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = FakeViewPadding.zero;
      tester.view.viewPadding = FakeViewPadding.zero;
      for (final shot in capturedRawShots) {
        final memImage = MemoryImage(shot.bytes);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: _realFontTheme(),
            home: Scaffold(
              backgroundColor: Colors.transparent,
              body: RepaintBoundary(
                key: framedKey,
                child: _PlayStorePromoFrame(
                  badge: shot.badge,
                  headline: shot.headline,
                  subtitle: shot.subtitle,
                  bgStart: shot.bgStart,
                  bgEnd: shot.bgEnd,
                  screenshot: memImage,
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          final ctx = tester.element(find.byType(_PlayStorePromoFrame));
          await precacheImage(memImage, ctx);
        });
        await tester.pumpAndSettle();
        final framedBytes = await _captureBoundaryPng(
          tester,
          framedKey,
          pixelRatio: 3.0,
        );
        await tester.runAsync(() async {
          await File(
            'playstore/screenshots/phone/${shot.fileName}',
          ).writeAsBytes(framedBytes);
        });
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await tester.runAsync(() => db.close());
    }
  });
}

/// Loads real Roboto + Segoe UI (for `₱` currency symbol) + MaterialIcons from
/// the local Flutter SDK & Windows font directory so screenshots never render
/// Flutter test's default `Ahem` placeholder boxes.
Future<void> _loadRealFonts() async {
  const sdkFonts = r'C:\src\flutter\bin\cache\artifacts\material_fonts';

  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  await loadFamily('Roboto', [
    '$sdkFonts\\roboto-regular.ttf',
    '$sdkFonts\\roboto-medium.ttf',
    '$sdkFonts\\roboto-bold.ttf',
    '$sdkFonts\\roboto-black.ttf',
    '$sdkFonts\\roboto-light.ttf',
  ]);
  await loadFamily('SegoeUI', [
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\segoeuib.ttf',
    r'C:\Windows\Fonts\seguisb.ttf',
  ]);
  await loadFamily('MaterialIcons', [
    '$sdkFonts\\materialicons-regular.otf',
  ]);
}

ThemeData _realFontTheme([ThemeData? base]) {
  final target = base ?? KeeprTheme.light();
  const realButtonText = TextStyle(
    fontFamily: 'Roboto',
    fontFamilyFallback: ['SegoeUI'],
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  return target.copyWith(
    textTheme: target.textTheme.apply(
      fontFamily: 'Roboto',
      fontFamilyFallback: const ['SegoeUI'],
    ),
    primaryTextTheme: target.primaryTextTheme.apply(
      fontFamily: 'Roboto',
      fontFamilyFallback: const ['SegoeUI'],
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: target.filledButtonTheme.style?.copyWith(
        textStyle: const WidgetStatePropertyAll(realButtonText),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: target.outlinedButtonTheme.style?.copyWith(
        textStyle: const WidgetStatePropertyAll(realButtonText),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: realButtonText.copyWith(fontSize: 14),
      ),
    ),
  );
}

/// Wraps [AppShell] with real Roboto + SegoeUI fallback fonts for sharp PNGs.
class _RealFontKeeprApp extends ConsumerWidget {
  const _RealFontKeeprApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final seedColor = ref.watch(themeSeedColorProvider);
    return MaterialApp(
      title: 'keepr',
      debugShowCheckedModeBanner: false,
      theme: _realFontTheme(KeeprTheme.light(seedColor: seedColor)),
      darkTheme: _realFontTheme(KeeprTheme.dark(seedColor: seedColor)),
      themeMode: themeMode,
      home: const AppShell(),
    );
  }
}

Future<void> _seedShowcaseData(AppDatabase db) async {
  final now = DateTime.now();
  await db.completeOnboarding(
    name: 'Maya',
    currencyCode: 'PHP',
    defaultCycle: BudgetCycle.monthly,
    cycleBudgetCents: 2000000, // ₱20,000
  );
  await db.updateProfile(
    incomeScheduleType: 'semi_monthly',
    incomeScheduleDays: '15,30',
    paydayDayOfMonth: 1,
    themeModeName: 'light',
  );

  final cats = await db.watchActiveCategories().first;
  final food = cats.firstWhere((c) => c.name.contains('Food'));
  final coffee = cats.firstWhere((c) => c.name.contains('Coffee'));
  final groceries = cats.firstWhere((c) => c.name.contains('Groceries'));
  final transport = cats.firstWhere((c) => c.name.contains('Transport'));
  final rent = cats.firstWhere((c) => c.name.contains('Rent'));
  final subs = cats.firstWhere((c) => c.name.contains('Subscriptions'));

  // Configure realistic category limits & preset colors
  await db.updateCategory(
    id: food.id,
    name: food.name,
    iconKey: food.iconKey,
    colorKey: 'sage',
    colorHex: '#2D6A4F',
    budgetLimitCents: 500000,
    budgetCycle: BudgetCycle.monthly,
    isRecurring: false,
    dueDayOfMonth: null,
    isWatchlisted: true,
    rolloverEnabled: false,
  );
  await db.updateCategory(
    id: coffee.id,
    name: coffee.name,
    iconKey: coffee.iconKey,
    colorKey: 'terracotta',
    colorHex: '#B45A47',
    budgetLimitCents: 180000,
    budgetCycle: BudgetCycle.monthly,
    isRecurring: false,
    dueDayOfMonth: null,
    isWatchlisted: true,
    rolloverEnabled: false,
  );
  await db.updateCategory(
    id: groceries.id,
    name: groceries.name,
    iconKey: groceries.iconKey,
    colorKey: 'teal',
    colorHex: '#0F766E',
    budgetLimitCents: 450000,
    budgetCycle: BudgetCycle.monthly,
    isRecurring: false,
    dueDayOfMonth: null,
    isWatchlisted: true,
    rolloverEnabled: false,
  );

  // Upcoming bill for NEXT month (Jan 5) — showcases the new Next Cycle badge!
  final nextYear = now.month == 12 ? now.year + 1 : now.year;
  final nextMonth = now.month == 12 ? 1 : now.month + 1;
  final nextMonth5th = DateTime(nextYear, nextMonth, 5);
  await db.updateCategory(
    id: rent.id,
    name: 'Apartment Rent',
    iconKey: 'home',
    colorKey: 'amber',
    colorHex: '#B45309',
    budgetLimitCents: 650000,
    budgetCycle: BudgetCycle.monthly,
    isRecurring: true,
    dueDayOfMonth: 5,
    startDate: nextMonth5th,
    nextDueDate: nextMonth5th,
    updateScheduleDates: true,
    isWatchlisted: false,
    rolloverEnabled: false,
  );

  // Upcoming bill due in current cycle
  final dueSoon = DateTime(now.year, now.month, now.day);
  await db.updateCategory(
    id: subs.id,
    name: 'Fiber Internet',
    iconKey: 'receipt',
    colorKey: 'indigo',
    colorHex: '#4F46E5',
    budgetLimitCents: 169900,
    budgetCycle: BudgetCycle.monthly,
    isRecurring: true,
    dueDayOfMonth: dueSoon.day,
    startDate: dueSoon,
    nextDueDate: dueSoon,
    updateScheduleDates: true,
    isWatchlisted: false,
    rolloverEnabled: false,
  );

  // Active subscription plan in Upcoming
  await db.addSubscriptionExpense(
    categoryId: subs.id,
    amountCents: 24900,
    startDate: nextMonth5th,
    cadence: SubscriptionCadence.monthly,
    note: 'Music Streaming',
    now: now,
  );

  // Realistic transactions across the current month for a vibrant calendar
  DateTime dayOf(int day, [int hour = 12]) {
    final safe = day.clamp(1, now.day);
    return DateTime(now.year, now.month, safe, hour, 15);
  }

  await db.addTransaction(
    categoryId: food.id,
    amountCents: 24500,
    occurredAt: dayOf(now.day, 12),
    note: 'Lunch bowl',
  );
  await db.addTransaction(
    categoryId: coffee.id,
    amountCents: 16500,
    occurredAt: dayOf(now.day, 9),
    note: 'Iced Oat Latte',
  );
  await db.addTransaction(
    categoryId: groceries.id,
    amountCents: 145000,
    occurredAt: dayOf((now.day - 2).clamp(1, 28), 18),
    note: 'Weekly market run',
  );
  await db.addTransaction(
    categoryId: transport.id,
    amountCents: 32000,
    occurredAt: dayOf((now.day - 4).clamp(1, 28), 8),
    note: 'Commute pass',
  );
  await db.addTransaction(
    categoryId: food.id,
    amountCents: 58000,
    occurredAt: dayOf((now.day - 7).clamp(1, 28), 19),
    note: 'Dinner with friends',
  );
  await db.addTransaction(
    categoryId: food.id,
    amountCents: 350000,
    occurredAt: dayOf((now.day - 5).clamp(1, 28), 10),
    note: 'Freelance bonus',
    entryType: TransactionType.income,
  );

  // Realistic Keep Jars showing milestones (50%+, 75%+, and open-ended jar)
  await db.createJar(
    name: 'Japan Spring Trip',
    targetCents: 4000000, // ₱40,000
    savedCents: 2600000, // ₱26,000 (65% — 25% & 50% lit!)
    iconKey: 'travel',
    colorKey: 'teal',
    targetDate: now.add(const Duration(days: 120)),
  );
  await db.createJar(
    name: 'Emergency Cushion',
    targetCents: 2000000, // ₱20,000
    savedCents: 1600000, // ₱16,000 (80% — 25%, 50%, 75% lit!)
    iconKey: 'shield',
    colorKey: 'sage',
  );
  await db.createJar(
    name: 'New Laptop Fund',
    targetCents: 5000000,
    savedCents: 1250000, // 25% milestone
    iconKey: 'savings',
    colorKey: 'slate',
    targetDate: now.add(const Duration(days: 180)),
  );
}

Future<Uint8List> _captureBoundaryPng(
  WidgetTester tester,
  GlobalKey key, {
  required double pixelRatio,
}) async {
  late Uint8List bytes;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = data!.buffer.asUint8List();
    image.dispose();
  });
  return bytes;
}

Future<void> _renderGraphicToPng(
  WidgetTester tester, {
  required Size logicalSize,
  required double pixelRatio,
  required String outputPath,
  required Widget child,
}) async {
  tester.view.physicalSize = Size(
    logicalSize.width * pixelRatio,
    logicalSize.height * pixelRatio,
  );
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.padding = FakeViewPadding.zero;
  tester.view.viewPadding = FakeViewPadding.zero;

  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _realFontTheme(),
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: RepaintBoundary(key: key, child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final bytes = await _captureBoundaryPng(tester, key, pixelRatio: pixelRatio);
  await tester.runAsync(() async {
    await File(outputPath).writeAsBytes(bytes);
  });
}

/// Crisp 512×512 Google Play Store App Icon rendered cleanly in vector/Canvas.
class _KeeprAppIconArtwork extends StatelessWidget {
  const _KeeprAppIconArtwork();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 512,
      height: 512,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF347B5B), Color(0xFF23563F)],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft concentric breathing-room rings
          Container(
            width: 390,
            height: 390,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          Container(
            width: 292,
            height: 292,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFD8F3DC).withValues(alpha: 0.14),
            ),
          ),
          // Minimalist calm rounded emblem + lowercase "k" monogram & leaf accent
          Container(
            width: 224,
            height: 224,
            decoration: BoxDecoration(
              color: const Color(0xFFF7F6F2),
              borderRadius: BorderRadius.circular(64),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330B2318),
                  blurRadius: 36,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Text(
                  'k',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 146,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2D6A4F),
                    height: 1.0,
                    letterSpacing: -6,
                  ),
                ),
                Positioned(
                  right: 36,
                  top: 38,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFF74C69D),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp 1024×500 Google Play Store Feature Graphic.
class _KeeprFeatureGraphicArtwork extends StatelessWidget {
  const _KeeprFeatureGraphicArtwork();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1024,
      height: 500,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F4E3A), Color(0xFF2D6A4F), Color(0xFF397D5E)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -80,
            top: -80,
            child: Container(
              width: 440,
              height: 440,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD8F3DC).withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 48),
            child: Row(
              children: [
                // Left brand pitch
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8F3DC).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '100% OFFLINE • ZERO SIGN-IN',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            color: Color(0xFFD8F3DC),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'keepr',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2.4,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Keep Room. Keep the Rest.',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: Color(0xFFD8F3DC),
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Calm daily budgeting, upcoming bills & savings jars—stored privately on your phone.',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 18,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                // Right miniature Keep Room card visual
                Expanded(
                  flex: 5,
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F6F2),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x400A2218),
                          blurRadius: 32,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F2EA),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Left to spend this month',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  color: Color(0xFF2D6A4F),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Text(
                              '12d left',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                color: Color(0xFF56605A),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₱18,240',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontFamilyFallback: ['SegoeUI'],
                                color: Color(0xFF1A1F1C),
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.6,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'left',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                color: Color(0xFF2D6A4F),
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'About ₱1,520/day for the next 12 days.',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontFamilyFallback: ['SegoeUI'],
                            color: Color(0xFF56605A),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: const SizedBox(
                            height: 10,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 24,
                                  child: ColoredBox(color: Color(0xFF2D6A4F)),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: ColoredBox(color: Color(0xFFD97706)),
                                ),
                                Expanded(
                                  flex: 64,
                                  child: ColoredBox(color: Color(0xFFE7E6DF)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _miniPill('Daily', false),
                            _miniPill('Weekly', false),
                            _miniPill('Monthly', true),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _miniPill(String text, bool active) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0xFFD8F3DC) : const Color(0xFFF0EFE9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Roboto',
            color: active ? const Color(0xFF133828) : const Color(0xFF56605A),
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Sleek 360×640 logical (@3x = 1080×1920 px) Google Play Store promo frame
/// wrapping an authentic captured app screenshot inside a clean phone bezel.
class _PlayStorePromoFrame extends StatelessWidget {
  const _PlayStorePromoFrame({
    required this.badge,
    required this.headline,
    required this.subtitle,
    required this.bgStart,
    required this.bgEnd,
    required this.screenshot,
  });

  final String badge;
  final String headline;
  final String subtitle;
  final Color bgStart;
  final Color bgEnd;
  final ImageProvider screenshot;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      height: 640,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgStart, bgEnd],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontFamilyFallback: ['SegoeUI'],
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontFamilyFallback: ['SegoeUI'],
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 4, 26, 0),
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF141816),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x4D000000),
                      blurRadius: 24,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  child: Image(
                    image: screenshot,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    width: double.infinity,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

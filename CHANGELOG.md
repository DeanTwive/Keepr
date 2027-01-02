# Changelog

All notable changes to **keepr** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH+BUILD`).

## [0.7.1+8] - 2027-01-02

### Changed
- **Release Build & Versioning Enforcement**: Standardized automated lockstep version bumps (`pubspec.yaml`, `AppVersion`, `CHANGELOG.md`) and versioned single-APK release outputs (`keepr-v<version>+<build>.apk`).

## [0.7.0+7] - 2027-01-02

### Added
- **4-Stage Progressive Onboarding (`keepr.` / `by twive.`)**: Minimalist branded splash transitioning into a skippable 4-slide value carousel, live `GlobalKey` + `OverlayEntry` spotlight tour on the real Home screen, sequential skippable Name and First Budget sheets, live-preview budget setup, returning-user bypass, and **Replay onboarding tour** in Settings.
- **Flexible Budget Schedules (`Daily | Weekly | Monthly | Custom`)**: Multi-weekday allowances (e.g., student `Mon, Tue & Fri`) and multi-date custom monthly cycles (e.g., `15 & 30` or `5, 15 & 25`) with live period preview and automatic Home Safe-to-Spend syncing.
- **Offline Voice & Conversational Text Entry**: AI-style prompt bar on Home and unified inside Quick Add with on-device speech recognition (`speech_to_text`), Alexa-style leading commands (`"Expense…"`, `"Income…"`, `"Save…"`), neutral `Other` fallback category, and automatic no-number error recovery (`Try again`).
- **Official Minimalist Logo & Platform Icons**: Full-resolution `1024×1024` brand mark bundled in-app, Android adaptive launcher icons, iOS/Web icons, and density-matched light/dark squircle splash screens.

### Fixed
- **Idempotent SQLite Index Creation**: Switched Drift `onCreate`/`onUpgrade` index creation to `CREATE INDEX IF NOT EXISTS` so interrupted startups recover cleanly without `index already exists` errors.
- **Fast Non-Blocking Web SQLite & Zero-Jank Splash**: Switched Web Drift executor to dedicated per-tab IndexedDB (`unsafeIndexedDb`) and removed expensive startup blur/scale jank on `KeeprSplashScreen`.

### Changed
- **Compact Release APK Packaging**: Enabled native-library zip compression for standalone APKs (cutting APK size by >80%) while keeping Play Store `.aab` bundles uncompressed as recommended.

## [0.6.0+6] - 2026-12-30

### Fixed
- **Recurring Bill Future-Date Bug (Drift Schema v6)**: Added full `startDate` and `nextDueDate` (`DateTime`) fields to `Categories` and `nextDueDate` to `RecurringPlans` with safe migration & backfill. Adding a bill starting next month (e.g. Jan 5 on Dec 30) no longer deducts from the current month's budget or logs a premature expense.
- **Dialog Controller Disposal**: Refactored Settings text prompt dialogs into stateful widgets so `TextEditingController` disposes cleanly after exit animations.

### Added
- **Upcoming & Scheduled Bills vs. Paid Expenses**: Dedicated Upcoming bills and Active subscriptions & installments sections in Budgets with guarded 1-tap `Mark as Paid` (logs the real expense and advances `nextDueDate` with leap-year/month-end clamping) and `Pause` controls.
- **First Due Date Picker**: Full date picker + smart next-upcoming day chips in Add/Edit Bill so picking day 5 on Dec 30 automatically resolves to Jan 5, 2027.
- **Offline-First E2E Test Suite (`integration_test/`)**: Human-like end-to-end flows covering guest onboarding, Set budget routing, Quick Add cancel/reopen, cycle toggling, calendar `-` formatting, future-month recurring bill isolation, non-destructive category archiving, and whole-page theme switching.

### Changed
- **UX Routing & Tap-Count Polish (`A1`–`A10`)**: Sticky `Save` footers in Quick Add & Category Editor, direct tap-to-edit on Home categories (≤ 2 taps to edit color/limit), `Goal photo` promoted to top of Jar Editor + 1-tap camera shortcut in Jar History, synced cycle toggle on Budgets, clear `Set budget` AppBar label + tonal hero edit badge, income indicator dot on multi-activity calendar days, and `Display & theme` moved to the top of Settings.

## [0.5.0+5] - 2026-12-29

### Added
- **Keep Jars Gallery Photos**: Optional local cover photos picked from the device gallery, copied into app-private storage (`jar_photos/`), and stored as relative paths in Drift SQLite (schema v5).
- **Subscriptions & Installments in Quick Add**: Collapsed-by-default `"Repeat or split payment"` mode supporting recurring subscriptions (Weekly / Monthly / Yearly with idempotent startup materialization) and exact integer-cent installments/loans (`total ÷ N months`) with leap-year date clamping and row badges (`Sub`, `2/6`).
- **Keep Jar Savings Milestones**: Subtle celebratory feedback when a Keep Jar first crosses 25%, 50%, 75%, or 100%, with reduced-motion and Hide Balances support.
- **Category Color Swatch Picker**: 12 curated accessible presets saved as `colorHex` in Drift with automatic dark-mode contrast adaptation.
- **App Versioning**: Unified SemVer + build tracking (`AppVersion` synced with `pubspec.yaml`), backup version metadata, and Settings version footer.

### Changed
- **Whole-Page Theme Color**: Custom theme colors now tint `scaffoldBackgroundColor`, cards, app bars, dialogs, bottom sheets, segmented controls, and navigation pills cohesively across light and dark modes (WCAG 2.1 AA contrast verified) while preserving Keepr Green as the default.
- **Home Budget Navigation**: Added a persistent `Budget` button in the Home AppBar and tappable budget metric opening the shared Set Overall Budget dialog directly.
- **Calendar Expenses**: Compact calendar amounts now display leading `-` signs for expenses and `+` for income, with `FittedBox` scaling for narrow screens and clean `'••'` masking when Hide Balances is enabled.
- **Settings Storage Copy**: Rewritten in calm, everyday offline-first language without technical jargon.

## [0.4.0+4] - 2026-12-28

### Added
- Income / Payday schedule picker (Every 15 & 30, Monthly, Weekly, Daily).
- Keep Jar tap-to-view history and Reduce flow with required reason notes.
- Visual 2D color pad and rainbow hue bar for custom theme color picking.

## [0.3.0+3] - 2026-12-28

### Added
- Interactive Home Spending Calendar with day tap-to-add and day activity drawer.
- `Expense | Income | Save` toggle in Quick Add and `Once` due-date support for bills.
- Custom accent theme color support in Settings.

## [0.2.0+2] - 2026-12-27

### Added
- Over-budget warning banners and `"Check a buy"` affordability sheet.
- Native keyboard Quick Add with live thousands-comma formatting.

## [0.1.0+1] - 2026-12-27

### Added
- Initial 100% offline-first MVP with Riverpod + Drift (SQLite), Keep Room Home dashboard, Budgets & recurring bills, Keep Jars, and local backup/restore.

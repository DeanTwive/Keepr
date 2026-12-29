# Changelog

All notable changes to **keepr** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH+BUILD`).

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

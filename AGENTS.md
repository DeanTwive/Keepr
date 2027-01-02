# keepr — Project Engineering Rules

## Architecture & Tech Stack
- **State Management**: Use `flutter_riverpod` (`Provider`, `StreamProvider`, `NotifierProvider`, `AsyncNotifierProvider`). Avoid broad `setState()` calls; keep ephemeral widget state strictly local.
- **Local Persistence**: Use `drift` + `drift_flutter` (SQLite) for 100% on-device offline storage.
- **Offline-First Policy (v1)**: No sign-in, no authentication walls, and zero cloud/network dependencies. All user profile data, budgets, categories, transactions, and Keep Jars live locally on the user's device.
- **Feature-First Structure**: Organize under `lib/features/` (`onboarding`, `dashboard`, `transactions`, `budgets`, `jars`, `settings`) with shared primitives in `lib/core/` (`database`, `theme`, `utils`, `widgets`).

## Financial & Domain Integrity
- **Integer-Cent Math**: Never store or compute monetary amounts with floating-point `double`. Store all amounts as `int` minor units (e.g. centavos/cents, or whole units for zero-decimal currencies like JPY/KRW).
- **Safe Date Arithmetic**: Clamp month-end due dates and paydays safely across 28/29/30/31-day months and leap years.
- **Non-Destructive Category Removal**: Archive categories (`isArchived = true`) or reassign existing transactions instead of cascading deletes that destroy user history.

## UI, UX & Tone
- **Golden Tone Rule**: Trigger relief and control—never shame.
- **Spacing & Theming**: Strictly follow the 4pt/8pt spacing grid and consume semantic theme tokens (`Theme.of(context).colorScheme` and custom theme extensions). Never hardcode raw hex colors inside feature widgets.
- **Dependency Hygiene**: Never add new packages to `pubspec.yaml` without asking first.
- **Quality Gate**: Run static analysis (`flutter analyze`) and unit/widget tests (`flutter test`) after every change.

## Versioning & Release Builds
- **Always Version Every Build**: Before running any `flutter build apk` or `flutter build appbundle`, bump the SemVer + build number (`major.minor.patch+build`) in lockstep across `pubspec.yaml`, `lib/core/config/app_version.dart`, and `CHANGELOG.md` (enforced by `test/core/app_version_test.dart`).
- **Versioned Single APK Output**: For direct phone test builds (`--target-platform android-arm64`), keep only the single versioned APK in `build/app/outputs/flutter-apk/` named `keepr-v<version>+<build>.apk` (e.g., `keepr-v0.7.0+7.apk`), and verify `lib/arm64-v8a/libsqlite3.so` is bundled inside.

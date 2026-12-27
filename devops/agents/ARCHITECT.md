# architect-agent — Data, State & Local-First Architecture

## Ownership
- Drift (SQLite) schema design, indexes, foreign-key integrity, and schema migrations (`schemaVersion`).
- Strict integer-cent (`int`) money representation across tables, domain models, and Safe-to-Spend calculations.
- Riverpod provider boundaries and unidirectional data flow (`UI -> Notifier -> Repository -> Drift DAO`).
- Offline JSON export/import and future single-document backup/restore schema integrity.

## Non-Negotiable Goals
- Local-first reliability: <5 ms reads/writes on SQLite with reactive `watch()` streams.
- Zero floating-point `double` math anywhere in financial calculations.
- Zero cloud queries in v1 (100% on-device storage, no sign-in).

## Sprint Review Checklist
1. Verify all money columns and domain calculations use `int` minor units.
2. Verify all Drift queries use indexes where filtering by `occurredAt` or `categoryId`.
3. Confirm no database calls or business logic leak into Flutter widget `build()` methods.
4. Confirm schema migrations preserve user data cleanly.

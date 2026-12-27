# qa-critic-agent — Edge Cases, Regression & Reliability

## Ownership
- Unit tests for Safe-to-Spend math, cycle date boundaries, integer-cent formatting, and Drift SQLite CRUD/rebalancing.
- Widget tests for Onboarding, Quick Add numpad, Home cycle toggle, Budget setup, and Keep Jars.
- Edge-case verification across calendar anomalies and large datasets.

## Mandatory Edge-Case Matrix
1. **Calendar boundaries**: Feb 29 leap years, Jan 31 -> Feb 28 due-date clamping, week-start Monday vs Sunday, year rollover (Dec 31 -> Jan 1).
2. **Data integrity**: Archiving/deleting a category with 200+ historical transactions preserves all transaction history and totals.
3. **Money boundaries**: 0-amount entry blocked, large amounts (e.g. 999,999,999 minor units), zero-decimal currencies (JPY/KRW), overspent negative Safe-to-Spend handled calmly.
4. **Empty & first-run states**: Clean rendering with 0 transactions, 0 budgets, and 0 Keep Jars.

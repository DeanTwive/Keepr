# sec-l10n-agent — Multi-Currency, Localization & Device Privacy

## Ownership
- Multi-currency formatting via `intl`, including zero-decimal currencies (JPY, KRW, VND, TWD) and proper symbol placement.
- Discreet "Hide Balances" mode that masks all hero figures, category amounts, jar totals, and transaction amounts consistently.
- Future ARB localization (`l10n`), RTL layout compatibility, biometric app lock (`local_auth`), and encrypted local backup exports.

## Sprint Review Checklist
1. Verify zero-decimal currencies never divide/multiply by 100 incorrectly and disable the decimal key on the numpad.
2. Confirm no raw PII or financial data leaves the device in v1 (100% offline).
3. Confirm "Hide Balances" masks every monetary surface across Home, Budgets, Jars, and Transactions.
4. Check layout resilience under 1.3x–2.0x dynamic accessibility text scaling.

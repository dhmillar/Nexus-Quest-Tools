# NQT 1.5.2603 — Flight timer boarding reconciliation

- Reconcile ordinary native taxi route information that becomes available only at the first confirmed boarding event, using the same selected route and validated departure/destination receipt.
- Known flight durations continue to come from the bundled Forever measured database. Exact legs are summed only when positively confirmed; incomplete or conflicting native data does not produce a fabricated duration.
- Confirm incomplete and TBD flight identity before recording an elapsed duration, rechecking every retained ordinary native slot against current boarding evidence. Do not learn from an ambiguous, withdrawn, or contradictory route.
- No routing, Gatherer, Smart Debuff, or database source changes in this release. Existing 263 workbook rows (251 known, 12 TBD) retained. All three bundled add-on folders versioned together.
- Offline validation exercises actual addon entrypoints/native event adapters, not a live game session.

## Nexus Quest Tools 1.5.2341 — Forever

- Pet bar: preserve existing companion-category and optional named-pet distance ownership records when the native settings cannot be read. On a later normal refresh, restore only the exact value previously owned by NQT; honor a newer external edit. No new range or setting behavior.
- Hunter ammunition vendor: retain the player's Not now dismissal when ammunition or class information is temporarily unavailable. A confirmed refill, change of ammunition, departure from the vendor, or explicit disable still retires the dismissal. Pinning remains a manual action.

Offline validation: 1,080 pet-setting lifecycle checks (360 failed on the preceding release), 371 retained pet-bar assertions, 800 vendor-dismissal checks (80 failed on the preceding release), 64 retained vendor assertions, 117,358 packaged route/Journey assertions across 14 applicable suites. All 136 Lua 5.1 modules compiled; 161 files verified, deterministic archive and reversible three-file patch. No actual WoW client or SavedVariables accessed.

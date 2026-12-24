# Nexus Quest Tools 1.5.2333

## Nexus Quest priority tracking
- Fixed a numbered quest-chain member missing permanently when the exact native quest identity is available before the full quest-log snapshot has hydrated. The existing priority HUD now retries failed model reconciliation on bounded backoff using fresh ordinary native evidence.
- The member returns to its original numbered chain when the log settles, without changing priorities, stock quest watches, selected map pins, or navigation ownership.
- Settled priority rosters keep the existing four-ID idle read limit and no unnecessary full log scans; hidden, disabled, wrong-character, unreadable and combat-locked views still do not trigger recovery.

## Kill-to-Level Counter
- Two or more rapid same-type kills can now contribute their distinct native XP notifications even when both visible deaths happen before the first notification, or the later target disappears before its health update.
- Each observed death receipt is consumed once. Matching is limited to recent ordinary target-type evidence and readable distinct native line IDs; ambiguous same-name creatures of different types, duplicates and unavailable context cannot add samples. The counter retains its two-label square/circle appearance and resize behavior.

## Verification
1,131 offline assertions: 423 priority HUD, 363 kill calibration/layout and safety, and 345 packaged routing checks. All 136 Lua 5.1 modules compile; deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

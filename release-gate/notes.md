# Nexus Quest Tools 1.5.2335

## Druid Smart Shift
- Compact equivalent native conditions to accommodate longer localized shapeshift names within WoW's 255-byte macro limit.
- Retains the exact Aquatic/preferred alternation, Bear/Cat combat alternation, Travel/preferred outdoor alternation, and native next-cast tooltip. No spell is cast by addon code.
- If a fully known learned-form bar cannot fit the macro limit, the existing owned character macro is temporarily made inert outside combat instead of retaining stale stance indices. It becomes usable again when an ordinary valid body is available; no new idle macro is created.

## Clam shortcut
- Prevents the one-click clam action when a loaded merchant, bank, trading or other interaction surface cannot positively confirm it is hidden, or the native cursor state is unavailable.
- Rechecks the same native carried-bag API and exact slot identity before the hardware-click action, including changes during the census. A retired bag reader cannot authorize use of a stale slot.
- When the previous visible clam's bag source is temporarily unavailable, retain the dimmed icon with an unknown count and no armed item action. Normal readable inventory refresh restores the actual item icon/count and one-clam-per-click action. Combat protection and existing quest-start notifications remain unchanged.

## Verification
16,644 offline assertions: 16,122 Druid macro conditional/byte-limit, 177 clam behavior/interaction and stale-source guard checks, and 345 packaged routing checks. All 136 Lua 5.1 files compile; deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

# Nexus Quest Tools 1.5.2337

## Level Guide / Journey
- Corrects a cross-chart stale mirror: failed or session-disabled held quests now carry the same current-census exclusion across all area copies. Best Areas no longer counts an unavailable quest as confirmed work or includes its XP because another chart retained an older state.
- Healthy offers still remain discoverable when the quest log is full, and failed saved steps remain reviewable. A new healthy census clears the exclusion. No native action, route, or acceptance authority is added.

## Flight timer accuracy
- A ride detected through positive taxi state without a verified departure timestamp still gets its ordinary countdown or elapsed timer, but the countdown is marked estimated and the late start cannot overwrite an accurate learned route duration.
- Known departure receipts still record measured rides. Early landing, speed changes, incomplete rides, and existing hook safety remain guarded. The exact current Forever 71542/71619 contracts apply; legacy behavior is unchanged.

## Verification
125,415 focused offline assertions: 4,216 cross-area model and caller checks, 3,840 flight learning/display checks, 1 retained late-native-failure caller check, and 117,358 final package assertions over 14 recovered applicable route/Journey tests at exact baseline parity. Historic baseline-broken fixtures were not counted as passing. All 136 Lua 5.1 modules compile; deterministic 161-file ZIP, three-file reversible patch. No actual WoW client or SavedVariables access.

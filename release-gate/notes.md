# Nexus Quest Tools 1.5.2336

## Level Guide / Journey accuracy
- Prevents a failed or unavailable held quest from ranking as actionable work or inflating the verified XP for a leveling area. If the same quest appears in multiple zones or dungeon mirrors, a confirmed failed/unavailable flag cannot be ignored by the duplicate.
- Passes the fresh native failed-quest state into the Journey ranking, so a quest that fails after the prior guide snapshot cannot remain ahead of real actionable work. The failed step stays reviewable, does not consume a pickup slot, and cannot be promoted into the authored sequence or route.
- Existing ordinary, completed, unknown and dungeon opt-in rules remain unchanged.

## Group escort confirmation
- Distinguishes positive group/raid membership, positively confirmed solo status, and temporarily unreadable membership. A known group/escort or uncataloged offer no longer bypasses confirmation when the native group state or quest-detail window cannot be verified.
- Positive ordinary solo status still uses the native accept behavior; ordinary known non-escort quests retain native behavior. When group state settles, the player's next explicit click can display the confirmation.
- Existing signed escort/group-event catalog and native party acceptance remain unchanged.

## Verification
134,123 assertions over the focused offline gates: 16,728 escort catalog/confirmation checks, 37 Journey red-green and safety checks, and 117,358 final packaged assertions across 14 recovered repository route/Journey fixtures, with exact baseline assertion-count parity. Historical fixtures with pre-existing baseline failure were not counted as passing. All 136 Lua 5.1 files compile; deterministic 161-file ZIP and reversible four-file patch. No actual WoW client or SavedVariables access.

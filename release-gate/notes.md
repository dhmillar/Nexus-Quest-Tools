# Nexus Quest Tools 1.5.2316

## Level Guide and Quest Search
- An exact current source estimate of zero XP on a personally held quest now remains an **estimated zero**, not an invented positive reward from unrelated quest averages. It stays actionable so chain or contact progress is not lost; positive native XP and same-quest observations still take precedence. Quick/Experience strategies no longer assign positive XP ranking weight to that nominal zero.
- Re-enabled current Forever build 71619's character-scoped Quest Search reward census, with fresh owner, level, race, class and quest identity checks. Reported native rewards and held estimates remain distinct from inactive catalog references. Stale or conflicting scope, hidden or duplicate rows and unsupported builds are not promoted to available XP.
- Completed the verified QuestXP source table for all 100 quest levels while retaining the level-60 player cap. The one currently source-verified below-cap quest whose quest level is 62, Rift Away, can now have a 10,550 XP nominal reference at character level 58 or 59. No new availability, travel or route is inferred.

## Native tracker compatibility
- Current Forever still uses a shared stock quest/scenario aura layout. The defensive path now fails closed for current and unknown modern builds: no stock visibility or shared-layout mutation, no insecure tracker click wrappers, and only specifically unprotected owned quest opacity outside combat. Native context menu actions remain available.
- Disabling NQT during combat retains any owned opacity-restoration receipt until combat ends. External opacity changes while disabled win; no orphaned or stale native tracker opacity.

## Verification
- 1,397,358 exact current and reference quest/level/scope comparisons; 857 actual offline held quest, Quest Search, native tracker and retained portrait assertions. All 136 Lua 5.1 scripts compiled; deterministic reversible 161-member archive. Actual WoW client testing was not performed.

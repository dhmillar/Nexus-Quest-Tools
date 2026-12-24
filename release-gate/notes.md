# Nexus Quest Tools 1.5.2321

## Level Guide: verified hand-in previews
- Restored missing read-only capital hand-in itinerary tabs on Forever 71542 and 71619. Six exact capital chart IDs, native identities and parent-continent relationships are corroborated by the build-specific UiMap records. A native Type 2 or Type 3 city chart now works when its ordinary identity agrees, and conflicting named-city records are withheld.
- In the recorded current-build courier fixtures, Letter to Stormpike and Delivering Closure now expose a deliberate Hand-in map action for Ironforge and Stormwind, even when the native city chart uses Type 2. No map opens automatically and no waypoint, quest tracking, route geometry, or travel authority changes.
- Restored Steps recipient labels for six independently corroborated 71619 quest templates and fifteen prior 71542 templates (including Fiora Longears, Alanndarian Nightsong, Lieutenant Doren, and Thundris Windweaver). Exact native title/quest identity, faction/class/level, existing signed hand-in records, current objective and source AreaTable/UiMapAssignment data support each named locality. Missing or contradictory evidence remains unverified.
- For the confirmed Fiora Longears offer in Wetlands, Steps now identifies the recipient in Dustwallow Marsh and the deliberate Hand-in map button opens that area's chart, without implying a ready reward or walking route.

## Verification
- 1,415 offline checks including controlled baseline results: 497 exact capital chart/legacy/unknown guards, 64 courier UI and stale controls, 493 exact named hand-in scope/identity guards, 16 actual Steps/hand-in preview checks, 345 packaged routing checks. All 136 Lua 5.1 modules compiled; deterministic reversible 161-file archive. No actual WoW client or SavedVariables access.

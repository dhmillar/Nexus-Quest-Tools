# Nexus Quest Tools 1.5.2372 — WoW Forever

## Level Guide and quest XP
- Adds 430 distinct source-signed quest IDs (464 → 894) and 238 outdoor Quest Search prerequisite/graph edges (422 → 660) compared with the exact previous release. No previously signed quest ID or graph edge was removed. This is exact source-backed added coverage, not a claim that the entire live quest catalog is complete.
- Expanded source-backed quest chains and prerequisites across outdoor zones and dungeon-related quests. Eligibility now distinguishes known faction/level, optional breadcrumbs, paid prerequisites, native active/ready/failed states, repeatable zero-XP quests, and contradictory or stale history.
- Fixed quest XP and timing that could be counted twice across shared objectives or alternative stages; feasible chains use remaining work, actual carried quantities, and positive current quest-log identity. Ineligible or unavailable quests do not inflate the recommended now-rate.
- Improved documented NPC/objective and turn-in attribution, especially multi-zone/dungeon handoffs and native-ready quests. Unknown travel, uncertain shared-spawn/drop workloads, or unsupported group work do not get invented fixed durations.
- Guide, preview, local review and map state update when lawful native bag/quest/paid progression changes. No automated quest completion or item use.

## Routing and transport
- Added conservative source-graph connectivity guard and layered terrain connectivity index with reproducible source outputs. Reject disconnected/wrong-floor route requests before expensive solve; a connected label is not itself a route proof.
- Corrected native route ownership and map transitions, preserving exact selected/automatic target and remaining route on real movement instead of clearing/re-solving unnecessarily. Stale selected quest/pin/provider or physical travel evidence retired an actual pending solve after one callback rather than 61 in the controlled offline case; regular short jumps and valid movement retain the private job until grounded, without unverified geometry. Intermediate geographic chart sections require positive same-world reciprocal projection; stale or contradicted geometry is hidden, and positively recovered geometry reuses the private route where appropriate.
- Improved local endpoint and dry boarding approach selection on documented ferries/bridges and cross-map nearby transport. Native relocation drives next guidance; no presumed boarding/arrival or invented exact ETA.
- Added source-backed Zephras transport endpoints and proper lane/height checks.
- Optional first-flight guidance can feed a required ferry when known directed flight timing and both local walk approaches are positively supported. Skip flight keeps the required ferry path. For same-world targets with unknown direct-ground solve, a known directed first-flight connection is recommended only when conservative flight/local-walk model is strictly below the mathematical walking lower bound; actual source-backed examples include Sun Rock Retreat, Camp Mojache, Bloodvenom Post, Zoram’gar Outpost and Splintertree Post. No automatic travel or claimed global optimum; actual native dismount triggers onward route. Definite source separation prevents wrong-floor cave routes where the source terrain cannot connect.
- Package connector-safe chunked graph files load only the exact one representation; loader ordering, source topology, and equivalence are verified.

## Addon-wide stability and UI
- Addressed native secret/unavailable data and rejected refresh/timer callbacks across character panels, item levels/locks, XP/kill estimates, quest items/start reminders, trainers, targeting, smart buff, nearby services, dungeon finder and party progress. Last accepted readable values and exact current identity govern restore/retry; no protected action bypass.
- Friendly nameplate and vendor marker work is more stable in dense scenes while preserving visible quest symbols and existing stock UI. Exact native ownership, geometry and legal restoration prevent stale or duplicate effects; repeated layout/native reads are reduced in controlled crowd tests.
- Gatherer census and marker retry now preserve exact owned results through a bounded partial census and restart after valid native state is available. Invalid/contradictory owners withdraw rather than incorrectly reuse marks.
- Corpse and threat labels recover without stale native repaint/false interrupts, and the manual NEXT hint now handles a larger native visible census, exact plate identity and positive effective visibility.
- Restored documented native party-prefix result and lawful, ordinary native chat permission gates; pausing from the minimap immediately discards queued pre-pause progress and retires the existing secure starter/clam prompt. Existing click-based behavior remains manual.
- Added a bounded current-build native tooltip source for 36 exact objective/actor rows over 21 quests (34 typed monster identities and 2 quest-item associations); no old-data cap lift or unsupported kill/drop-rate claims.
- Nearby services search preserves the last accepted text when native reads are temporarily unavailable; explicit clear still works. Existing Dungeon Finder contact remains a player-click action only; native restrictions, identity and result are checked.

## Integrated offline test results
- 349 exact final-source test fixtures and 252,912 assertions passed: 322 addon-wide/native (41,304), 14 Level Guide (169,480), 13 routing (42,128). Separate earlier and independent review totals are not added to these numbers.
- Estimates remain model-based where applicable; unsupported data is not represented as exact time/availability.

## Verification
- 412 exact file paths, 371 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

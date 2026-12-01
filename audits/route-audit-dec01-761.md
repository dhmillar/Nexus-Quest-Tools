# NQT .761 routing checkpoint — audit only

**Exact prior**: NQT 1.5.760, SHA256 3D06705CF5CA4407113D0D38CEB37FAF4E0035A3E04CD4B799488833ACBA831C; client WoW Forever 1.60.1.71139. No new route or fallback is proposed from this batch.

| Cohort | Directions | Established in current replay | Held |
|---|---:|---:|---:|
| Hinterlands #7850 / #7861 / #98203 | 114 | 0 | 114 |
| Darkshore, Dustwallow and Tanaris | 20 | 0 | 20 |
| Stormwind and Orgrimmar exact local cohorts | 24 | 0 | 24 |
| Riverglades | 117 | 8 exact Powderfuse approaches in both modes | 109 |
| Elwynn #99130 selected surveyed approaches | 14 | 14 exact manual pins; 12 same tracked target, 2 shorter legitimate alternate objective choices | 0 |
| **Total sampled directional cases** | **289** | **22** | **267** |

All 267 were held for missing or ambiguous endpoint floor evidence. This does not establish the ground is impassable. The eight Powderfuse comparisons suggest no material reduction, approximate difference between live path length and strict terrain alternatives stayed within 7.5 yards. Two Elwynn typed selections are not failures: their valid alternate has a shorter rendered path than the independently requested pin. No route is counted twice by modality. These counts do not claim coverage of a whole map or game.

## Existing recurring-report evidence

- Tanaris→Un'Goro: a prior exact fixture positively exercises existing dry cross-zone waypoints in both directions and faction contexts, on two map surfaces; failed southern exterior/cave/late-chart cases stay fail-closed, retaining the exact manual pin. The user's report did not provide a new reproducible pin origin/destination pair.
- Cave opening without a route: existing seven focused production fixture replays and five independently throwing native API controls passed in the previous check. A renderer-present but no-path state isn't in itself a reported crash; it leaves the map usable.
- Hinterlands and Feralas: recorded current map-level reports guide priority, not case precision. No new screenshot/point with trusted world-floor pair is present in the blueprint. Do not choose one of multiple floors because an NPC or quest-credit event had the same map XY.

## Capture that unblocks the next patch

- For a missing or looping pin: record exact start and target chart IDs and visible normalized XY, current world/instance/floor or coordinates where readable, faction, whether indoors/swimming/flying, and manual vs service/guide/quest origin. Report whether either map is visible and which zoom/chart it shows, straight fallback setting, and whether a route existed before opening. If the real route loops, capture traversed dry path in both directions for comparison.
- If opening the map throws: capture the full BugSack stack (first relevant error, file and line) with addon/build version and the steps from last valid state. Note native vs replacement map and if route or pin was active. This identifies what to force in the replay rather than adding blank-map fallbacks.
- If a cave is involved: get the exact approach at the entrance plus inside/outside route traces on the same client build, including map and floor/Z positions when permitted. A paired reciprocal floor/terrain proof and unobstructed headroom are needed before a connector; no straight-line substitute.
- Reuse actual callers and both renderers, old-red/new-green, chart/floor/faction/neighbor checks and unchanged working recipients before a candidate release.

Keep unknown-world and faction guards unchanged. This audit did not modify the routing engine or its signed paths.


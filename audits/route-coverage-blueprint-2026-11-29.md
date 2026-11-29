# NQT route coverage blueprint: Tanaris and regional seams

This audit separates a missing quest location from an unsolved or unsafe route. Topology samples are not live-client results and are not a percentage of all routes in the game.

## What the audit found

| Scope | Evidence | Next work |
| --- | --- | --- |
| All observed quest legs, v1.5.448 | 2,192 quest IDs with at least one recorded stage. 244 have a candidate start-to-objective pair on the same verified dry component; 256 have a candidate objective-to-turn-in pair. These are coarse connectivity checks, not completed routes. | Attach the audit to every release and join it against the full bundled quest catalog. Add playable IDs that have no observation yet to the gap list. |
| Missing observed stages | Of the 2,192 IDs, 220 have no recorded start, 1,176 no recorded objective location, and 275 no recorded turn-in. Some quests have nonspatial stages, so these counts are research queues, not defects. | Label each stage as confirmed, missing, or not applicable with evidence. Preserve routeable alternates. |
| Tanaris local site replay, v1.5.447 | 134 scoped quests and 233 distinct known coordinates. In 522 site/faction replays, 472 found an eligible quest route and 50 did not. 248 successful replays chose a different valid site. Testing each exact sampled site separately produced 256 exact routes, 186 verified nearby approaches, and 80 off-mesh results. | Separate route-to-any-valid-site from exact-site and exact-pin success in the acceptance tests. Most caller failures are tied to points with multiple possible floors. |
| Outdoor caves | The same Tanaris position routed for quest 2605 outdoors but was suppressed before reaching the planner when the client reported indoors. Real instance gating is separate. Quest 10 has three known locations, but the same coordinates overlap dry indoor floors and surface layers with no verified objective height. | Record cave entrance, correct floor, and exact where-possible coordinates independently. Route to a verified entrance only when its relationship to the quest is known; don't draw a line through a roof or pick a floor from 2D coordinates. |
| Tanaris–Un'Goro seam | Before the gateway patch, 214 representative dry-ground requests across the two zones returned unreachable; 24 flagged endpoint controls returned off-mesh. One representative pin matches the reported distance within about one yard. | The exact-build, collision-checked regional gateway restored 138 of 214 dry-ground replays. 50 still require a different verified connection and 26 reached the existing search budget. The near-2,579-yard pin drew a roughly 4,440-yard walk on both maps, in both directions and factions. This fixes the verified pass, not all destinations in either zone. |

## Repeatable acceptance plan

1. Use the bundled terrain and same-build recorded observations. Audit all known start, objective, turn-in and waypoint inputs. Keep faction and quest phase distinct. Record unknown map, no usable position, unknown floor, no candidate, off-mesh, disconnected, search budget and path-rendering failure separately.
2. Reproduce through the actual quest/waypoint caller, not just a terrain graph. Validate both directions at each seam, the stock map and minimap, two factions where applicable, a site requiring a different floor and a known blocked destination.
3. Prioritize connected-looking dry routes that are incorrectly rejected. Require exact build, collision/headroom evidence, safe reciprocal walk links, no guessed cross-water or fall segment, checked faction hazards, bounded search and no existing routes lost.
4. For cave work, distinguish indoor detection from an actual instance. Add entrances and supported floor transitions one site at a time. Test entering, exiting, same-floor movement, overlapping floors, a plain 2D pin, and opening the map without a route.
5. Compare performance with Shortest Path Forever only using the same real endpoints and restrictions: route found, exact destination reached, walk length, unreasonable detours, flight/ferry handoff, compute time and movement stability. No claim of parity or superiority until the comparison is measured.
6. Release only source-specific changes that pass the regression set. Keep a gap ledger after each batch; resolved means the correct route is drawn and stays active on both maps, not merely that a straight line or distance number appeared.

The observed-stage preflight can be rerun with `node tools/audit-nqtdb-route-legs.cjs <observations-directory> NQT <report.json>`. Lua planner replays are separate and use `tools/exercise-nqtdb-route-legs.lua`. Terrain and observation attribution is in the addon notices.


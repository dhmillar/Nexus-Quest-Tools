# NQT route coverage blueprint: Tanaris and regional seams

This audit separates a missing quest location from an unsolved or unsafe route. Topology samples are not live-client results and are not a percentage of all routes in the game.

Latest scoped follow-up: [Feralas guarded dry bypass](feralas-alliance-dry-bypass-606.md), [Far-south Tanaris exact-build recheck](tanaris-south-267-audit-602.md), [Hinterlands east-shelf routes](hinterlands-shelf-proof-601.md), [Feralas alternate dry entrance](feralas-exact-alternate-pin-600.md), [Tanaris–Un'Goro boundary replay](tanaris-ungoro-boundary-confidence-599.md), and [quest source reconciliation](quest-source-confidence-599.md). The newer replay reports supersede earlier headline counts for their respective cohorts only.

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


## v1.5.456 delivery

- The tracked-pin engine now connects the independently certified pirate-coast and volcanic-ash approaches to the existing regional pass. It can also use the proven Eastern Crystal Pylon link. In the scoped matrix, all 142 previously solved rows were retained at no greater path length and 56 more solved. The 214 representative dry-ground rows are now 194 solved, 20 unproven far-south cases. An additional 24 difficult endpoint controls and 2 interior controls are tracked separately. Thirty dry rows went from unreachable to solved; another 26 previously reached the search budget. No direct bearing was substituted.
- Added verified active objective approaches for Revenge of Gann, The Fall of Ameth'Aran, Easy Strider Living, Cuergo's Gold and Expedition Salvation. Each site needs matching unfinished quest objective evidence. These are new verified legs, not proof of every leg for those quests.
- The held-quest resolver now rejects native pins explicitly marked as starts or turn-ins while the quest is in progress. A current objective marker and legacy markers without a stage flag still work, and tested kill-objective sites are no longer preempted.


## Parallel catalog pass

The four shards are quest ID modulo four, not geographic guesses. That keeps a quest with multiple zones in exactly one ownership ledger while allowing a shared terrain graph. The inventory validator checked all 5,600 bundled IDs exactly once: 1,296 / 1,504 / 1,441 / 1,359. Twelve additional IDs were recorded as candidates, not added to the playable denominator without confirmation.

Inventory completion does not mean route completion. Each quest has independent rows for start, objectives and turn-in, plus exact identity, availability, faction, usable chart and floor, and route evidence. The map-pin workstream has its own matrix so its successes cannot hide missing quest coverage. **Do not report a single route-coverage percentage** until no eligible stage is missing a required test, and all excluded stages have evidence explaining why they are not applicable.

Validate the shard files with `node tools/check-quest-route-shards.cjs NQT q0.jsonl q1.jsonl q2.jsonl q3.tsv`. This rejects missing catalog IDs, duplicate IDs and cross-shard assignments; it treats noncatalog IDs as evidence candidates only.


## v1.5.465 route and macro follow-through

- Native pins: the 188-case chart replay restores both Alliance Tirisfal/Silverpine budget failures on a verified 8,819.701-yard dry detour, without changing the other 186 results. The separate 164-case Feralas sample gains 88 working native-pin requests (76 regional Horde and 12 cross-chart in both factions). Camp Mojache prevents 20 additional Alliance runs on the current signed graph; an independent guard-cut traversal found zero legitimate exits to those tested sites with that guard intact. This does not imply that all possible origins or future terrain builds are covered.
- Map open: no active or invalid route must not create a canvas just to hide it. Interrupted canvas setup stays hidden and the first later valid route retries cleanly. Verify missing/invalid paths, interiors, hidden hosts, fallback disabled, transit, projection recovery and native pin cancellation.
- Quest macro census: rescanned all 5,600 bundled quests and native facts. The 1,021 distinct kill/creature pairs resolved 902 names and 894 portraits. The 4,449 item/quest pairs resolved 1,350 creature target sets with 1,340 portraits, including the five Muisek quests (3123–3127). The Muisek item is a corpse-use objective, not a percentage drop. The exact required creatures are now selectable on the active objective. The current-caption sample covers 261 records, 137 with macro targets, 131 with portraits, 53 classified noncombat interactions and 71 still unclassified; proxy counts are a subset, not additive.
- The [macro gap ledger](quest-macro-gaps-2026-11-29.tsv) lists every audited pair without confirmed portrait art. 127 kill pairs and 3,109 item pairs need verification or classification. No-name item rows are **not** all bugs: first identify corpses, item use, vendor purchases, objects, hand-ins, and true mob drops. Examples in Feralas: Shay's Bell is a chest/escort tool, not a kill target; review Mirrorscale and WANTED: Ohk'zi as separate unresolved sources, and require live availability evidence for cataloged Feralas Mission records before treating them as active game content.
- Quest-route backlog remains distinct: Old Rot-Chum's collection/return, Kaijo's exact target and Farholde connection, Camp Mojache to Natural Materials, and pickup quests 4081 and 95885 have isolated evidence but incomplete routes. Breaking the Keystone and The Missing Scholar have staged verified legs; include them only after portable regression on the release candidate.

## v1.5.466 route follow-through

- Fifteen independently verified dry connectors restored all 120 scoped local Winterspring and Hyjal native-pin replays, with the earlier 188 cross-chart results unchanged. The separate Darkshore–Felwood plateau survey exhausted its 2,737 reciprocal ground cells without reaching a different group. Leave that crossing unsupported.
- Breaking the Keystone (#652): verified the unfinished Rod of Order objective without a native marker. Actual planner replays cover a 1,070.39-yard walk in each direction between the signed field site and exact real turn-in. Other quests and other origins remain separate.

## v1.5.468 route follow-through

- Replayed 1,252 controlled objective/return requests against v1.5.467 and the candidate. Exact, phase-specific origin connectors restore 24 standalone routes (15 outbound, nine return) and 27 native controls; every one of the 383 earlier successes keeps its full geometry and cumulative distance. Existing pin relays are independent. Wrong build, faction hazard, floor/height, quest phase, taxi and native pins remain excluded.
- Added dry approaches for the exact object offers for #4081 and #95120. Both preserved their original guide and map pins; the standalone planner found 11.26-yard and 106.78-yard verified approaches in the tested scenes. #95885 remains off-mesh on the signed floor evidence.

### v1.5.477: Silverpine and Feralas local pin recovery

Four verified reciprocal dry links in Forever build 71139 close isolated terrain pockets: two in Silverpine and two in central Feralas. The 40 targeted replay cases now find a walking path on both map renderers and preserve the exact selected waypoint. The same replay failed before the data change. The staged baseline comparison left 592 existing route replays unchanged. On the release source, the shared world map, minimap, surveyed pin seams, Tanaris/Un'Goro, and Feralas suites passed, including wrong-floor, cliff, unavailable projection, and hostile-area controls.

This does not add an Arathi/Hinterlands, Alterac/Silverpine, or Mulgore/Feralas mainland shortcut and does not cover unmapped cave floors. It is independent of OpenMap's in-combat pin input error.

### v1.5.478: Verified quest objectives and return legs

- #552 and #4292: standalone objective and return paths traced in both directions without Blizzard objective points.
- #496, objective 2: exact outbound to the witnessed location; return verified to the safe approach at Lydon, not an exact endpoint.
- #94615 and #96255: matched exact objective identity and verified walkable objective approaches. Negative controls reject unrelated or already completed objectives; no inferred cave floor or invented shortcut.

These are five verified objective fixes, not a complete census of all routes for those quests. The replay exercises the actual quest resolver and standalone walking engine and uses simulated client inputs.

### v1.5.479: Additional exact route targets

- New tested objective points for #98, #470, #736, #744, #778, #1058, #3128, #5155, #82084, #92446 and #92466. Tests require the matching unfinished objective and preserve other objective slots. Field-only coverage for #744, #3128 and #82084 does not certify their hand-ins or other inter-zone legs.
- #4381 and #4385 now have an exact Northern Crystal Pylon return at 238.57 yards in the controlled path for both factions. The fallback is not used for those quests' outbound objectives.
- No geometry was added for unresolved multi-floor cave endpoints, blocked off-mesh sites, or mobile NPCs with unresolved positions.

### v1.5.480: Tanaris exterior and Un'Goro rim

Six more build-71139 dry walking links, including a separately verified Tanaris mainland to Un'Goro rim seam. They restore 52 map-pin replays (28 Tanaris exterior and 24 cross-zone rim) on both map renderers without changing the clicked pins. Existing tested passes, blocked cliffs, noisy positions, instances, and unknown cave floors remain covered by regressions. This is not an indoor cave link.

Separate objective data restores tested walks for quests #38, #633, #94897, #79362 and #79366. Verify only the indicated unfinished stages, and preserve the route refusal where the live objective does not match or the game gives no usable terrain data.

#744: a separate verified Horde city walk reaches the correct hand-in in Thunder Bluff. The Mulgore field-to-city lift remains unverified.

### v1.5.481: Held quest coverage

- Added tested objective routing for #38 (three additional ingredients), #342 (two pages), #126, #630, #921, #4505, #8554, #93747 (three distinct objectives), and #95611. For the two targeted-use quests #921 and #4505, the result is a verified nearby approach and requires the correct quest item in the bag. Historical coordinates use recorded credit/source matches and stable objective IDs, not new observations on the current build.
- Added a narrowly verified Horde turn-in for #5724 in Thunder Bluff. Only this quest may use the vetted nearby observation cluster for the exact same actor, chart, and faction. Stock markers remain higher priority. Other floors and moving or conflicting actors remain excluded.

### v1.5.482: Ratchet and Alterac objectives

Miner's Fortune (#896) now has verified dry objective routing from a recorded Ratchet origin to the Venture Co. Overseer area (2,410.77 yards in that replay). The Wharfmaster turn-in is still off the walking mesh; its existing waypoint is unchanged. Elixir of Suffering (#496, slot 2) can reach the verified Alterac collection point locally in 27.18 yards. The earlier Hillsbrad route and safe readied turn-in approach still pass unchanged.

### v1.5.483: Verified hand-in approach and field routes

- #873 reaches a verified dry hand-in approach (46.40 yards from the test origin, stopping 16.26 yards from the original NPC pin). The adapter is scoped to the exact quest, hand-in phase, actor, chart, faction rules and build 71139. Original pin stays intact. The staged paired replay preserved the geometry of all 989 prior successful routes.
- #93430 and #95378 gain exact field objective routes. #6127 and #1535 keep exact water-sample pins and can lead to verified dry approaches; an approach does not imply the objective is already reached. #92684 adds a roaming-actor label but still requires live position for a route.
- Scrimshank cave egress is not shipped. Offline geometry distinguishes the safe deep corridor from an overlapping upper floor. The available stock 2D chart cannot distinguish those floors, and the client has not been verified to expose trustworthy live Z.

### v1.5.484: Swamp of Sorrows lowland contour coverage

Seven independently verified walkable ground connectors restore 44 previously unreachable native-pin test cases and shorten 12 existing paths by 19.75 to 217.32 yards. The exact original map pin stays in place and the line draws on both map surfaces. The staged comparison kept all 480 prior cases unchanged. Wet-floor, cliff, hostile, older-build, instance and projection checks remain in place.

### v1.5.485: Additional quest stages and dry approaches

- Solver-tested kill objectives for #408, #5156, #92516 and #93362. Three return replays passed for #5156 and #92516; the #408 hand-in remains off the mesh. #93362 uses an observed kill-credit position, not a claimed current spawn.
- #4383 and #567 now preserve and route toward their verified Western Crystal Pylon and Horde wanted board anchors, respectively. Walking stops on a nearby dry approach; that does not count as arrival at the original object.

### v1.5.486: Verified Mulgore and Felwood objective sites

New walking destinations for Mazzranache (#766, three verified collection slots) and A Husband's Last Battle (#6162, one). Coverage is for the stated objective sites and scoped replay origins, not the full surrounding regions.

### v1.5.487: Northern Mulgore to Stonetalon detour reduction

For one narrowly scoped pair of 71139 endpoint cells, signed dry corridor evidence shortens the verified native-pin route from 5,539.250 to 2,413.622 yards (56.4%). Both directions and factions retain their exact selected pins on both maps. If the shorter route is blocked by a faction rule, the prior legal route remains. In the staged 536-row A/B, 532 outcomes are unchanged and four intended cases improve. No wider chart coverage or indoor cave support is implied.

### v1.5.488: Wetlands and Loch Modan native-pin links

Nine build-71139 outdoor walking links restore 70 of 72 scoped pin replays through both renderers while preserving their exact pins. Two hostile-faction Menethil Harbor cases remain blocked. The staged A/B kept all 536 previous outcomes unchanged. This does not establish zone-wide coverage.

### v1.5.489: Azshara native-pin links

Seven verified outdoor links restore 56 of 60 scoped pin replays across both map layers. Four hostile Valormok approaches remain blocked. All 608 earlier replays stayed unchanged. Several sampled coastal pockets still have no verified connector to the main graph.

### v1.5.490: Hinterlands coast and all-chart quest replay

The southeast coast and mainland were separated in the coarse terrain graph. A build-71139 signed 45.833-yard hillside passage connects them in both directions, for pin and normal quest routing. The targeted replay verifies both actual map renderers and ordinary quest route-provider calls. Forty sampled cliff crossings remain blocked; this is not zone-wide route completion.

The initial Hinterlands audit ran 98 selected quest and origin pairs for 24 quest IDs in each of two modes (native marker and standalone). Both modes produced the same outcomes: 25 exact paths to the sampled site, 3 paths to another valid site, 6 verified nearby approaches and 64 failures. Of the failures, 61 refused the stated origin (masked, transit-only, or too far from the certified centerline) and 3 failed at the destination. Neither a POI nor a successful route to a different site certifies that exact site or player origin.

**Broader caller regression:** Replayed 1,000 independently sampled pairs (500 geographically indexed legs under both faction settings) for 269 quest IDs across 36 charts. Used the packaged quest resolver and walking planner with simulated map/quest APIs, not live eligibility. Of 1,000 standalone cases, 409 reached the sampled site, 236 found a different site, 40 reached a nearby approach, 85 were blocked by faction hazards and 230 had no usable quest destination. In 151 of the 230, injecting the sampled native marker yielded a route. These are triage leads, not 151 confirmed missing records: some test the wrong faction, or use a roaming finisher or old observation. This baseline is a dry-connected sample and must not replace the separate off-mesh, pin, or live-renderer tests.

To repeat: run the observed-stage preflight above; take its connected rows and append a mandatory faction column (Alliance, Horde or both as separate rows). Set NQT_ROUTE_CHARTS to an independently checked, build-matched chart TSV, NQT_ENTRY_LEGS to the fixture TSV, and NQT_ENTRY_REPORT to the destination TSV before running tools/replay-nqtdb-quest-caller.lua. Its report labels separately exact sampled sites, alternatives, approaches and refusals. Use node tools/report-nqtdb-quest-replay.cjs REPO fixtures.tsv baseline.tsv [candidate.tsv] to group and compare identical fixture orders. Inputs and reports are offline test data, not shipped in the addon.

Wider pin testing recovered all 40 cross-component requests, retaining 48 working and 40 geographically blocked controls. Separately, eleven exact witnessed starting footprints for quest IDs 7830, 7850, and 7862 now pass in both native and standalone modes. These confirm the old field origin refusals at those particular coordinates, not the whole region. Wrong-height observations are rejected; independently unresolved Revantusk turn-in endpoints were not changed.

### v1.5.491: Final Death and broader routing priorities

- Final Death (#92592) gets a verified post-trigger encounter destination and exact return. Both directions solve at 575.96 yards; the encounter coordinates require the matching held, unfinished corpse-objective record. The encounter route does not guess a location for the earlier Bone Pile interaction.
- Existing live finisher paths for Gann Stonespire and Aamelia Windfield pass new identity and disappearance controls. They are roaming NPCs; missing positions must not be filled in with a static hand-in.
- Separate native-pin audit: 284 supported replay cases across 38 charts, with 166 routes, 84 disconnected requests, 32 hostile controls and two budget limits. Eight other validated charts lack paired evidence. The next zone priorities are Stranglethorn Vale, Riverglades, Mount Hyjal, Durotar, and Thousand Needles. This audit is separate from the 1,000 quest-stage replay.

### v1.5.492: Stranglethorn shoreline and three quest destinations

- Extended the existing verified shoreline connection to additional exact dry origin and destination scopes. In the targeted 120-case pin replay, all 68 previously failing routes now render on both maps; 24 prior successes, 24 faction exclusions and four disconnected island cases are unchanged. The 284-case chart census moved from 166 to 170 routed, with four intended fixes and zero prior losses. Run tools/replay-nqtdb-native-pin-census.lua with NQT_AUDIT_OUTPUT pointing to an existing output directory to rerun that fixed census.
- A Grand Adventure (#92708) now routes to Ayessa for dialogue without offering her as a kill target. Testing an Enemy's Strength (#5723) has a faction-checked standalone Rahauro hand-in (91.43 yards from the proven origin).
- The Green Hills of Stranglethorn: Chapter II (#340) gains two independently witnessed page sites. Page 14 routes to and from Barnil in the fixture; Page 10 gained a local walk, but the return from that camp still fails. The other two pages and any drop percentages are outside this change.

### v1.5.493: Riverglades bypass and additional collection routes

- Verified a 502.083-yard dry bank connector for the Riverglades graph split. Restored 78 scoped pin requests on both renderers, and independently tested normal quest route estimation and walking on the same 78 cases. Fourteen hostile controls are unchanged. Two previously unreachable Horde rows are recovered in the 284-case census; the other 282 are byte-identical.
- Redridge Goulash (#92) gains verified collection sites for both ingredients. Crystals of Power (#4284) gains seven verified sites across three color objectives. Chef Breanna and J.D. Collie still have off-mesh turn-in destinations in the fixtures; blue crystals are not part of this update.

### Latest Shortest Path Forever data comparison

NQT currently ships a standalone dry projection of GPL-3.0-or-later upstream v1.50.1 terrain (see the route data notice for exact terms). Verified all 63 installed Nav files byte-for-blob against upstream v1.51.1, commit 02701558e105a57de191dbf7f0e23c76c5434bbc; then converted all three worlds and rebuilt their topology/landmark caches in isolation. The existing conversion adds no dry steps and removes 112 directed edges and 12 walkable cells. Eight previous pin outcomes in Durotar and Stonetalon lose their route using the same reduced representation. The two separate Riverglades fixes are not a result of that conversion. The blind replacement is not shipped.

This result is a test of NQT's reduced import, not a test of the upstream app. The route-relevant upstream changes include the entrance graph, floor handling, and path selection; those are not represented by the current dry conversion. Replay identical endpoints through the full upstream path input and examine proven floor/entrance data before replacing working routes. Data attributable to separate projects must retain its provenance and applicable license. No runtime dependency on the other addon was introduced.

### v1.5.494: Shortest Path Forever 1.51.1 data refresh without the route regression

- The dry import loss above was caused by scan-order renumbering, not by a missing segment at the affected signed links. The upgraded offline importer verifies all 63 pinned source blobs and preserves fixed component identities from the prior graph when topology permits. A true split or merge never collapses separate components. The latest compatible dry terrain for all three worlds and regenerated indexes are now bundled inside NQT; no other addon must be installed or enabled.
- All 284 native-pin fixtures and 2,000 caller results (1,000 paired native/standalone cases) are byte-identical after stable-label migration. This retains all eight Durotar and Stonetalon passes lost in the initial import. Audit of the 151 previously shipped contour records found their existing anchor masks, heights and component requirements preserved.
- Lower Mount Hyjal gains two separately signed dry connections. Forty affected pin cases pass on both map layers. Four attempts to cross a separate 285-yard ridge remain blocked; a similar projected location is not evidence of a walkable path.
- The full upstream router solves the four critical directions with independent heights, but its initial Durotar return used a directed drop and not all exported edges pass NQT's reciprocal, dry checks. Those paths were not copied. Scrimshank replay also returned very different routes from the same XY when height was omitted versus the actual deep floor. The cave remains gated pending a verified live floor discriminator or a reliable movement-conditioned implementation.

### v1.5.495: Thousand Needles lower ravine

Verified a 156.25-yard reciprocal lower-ravine connection on the current outdoor chart. Twenty formerly unreachable pin fixtures now draw on both maps without moving the selected pin. The 284 previous broad replay outcomes are unchanged. Four plateau/lift controls still fail as intended; the evidence does not support a dry connection across the elevation break.

### v1.5.496: Scrimshank outdoor staging

For the held, unfinished Scrimshank Redemption quest (#10), the 71139 solver can route to a verified outdoor staging point in Tanaris. The original quest objective remains unchanged. Both map layers show the staging route only; the line disappears upon reaching that point, with no quest-arrival or pin-clear event. No route is drawn from the point through the cave. Verified that another active pin takes precedence, wrong objective and chart inputs are rejected, and prior pin census results are unchanged.

The confirmed nearby cave mouth still has multiple exposed layers at the same XY, so it is not a safe replacement goal. The Great Lift likewise has independently dry nearby approaches but same-XY stops 129 yards apart; boarding/exit seams and reliable floor identity are not yet established. Revantusk tests confirm twelve existing approaches across native and standalone calls, with 58 remaining off-mesh outcomes. No unsupported routes were added for those cases.

### v1.5.497: Feralas inner ridge and Winterfall Shaman

A 422.917-yard reciprocal contour restores 96 previously failing Feralas pin cases drawn on both maps. All 164 prior Feralas guarded and coastal results stay unchanged. The direct contour works for both factions; the separate two-hop relay stays Horde-only. Six corresponding failures are fixed in the broader 284-case pin census; the other 278 rows are identical. The new offline release gate requires explicit review for restored cases and rejects regressions, geometry changes, and hostile-case changes.

Winterfall Activity (#8464) now finds a walking destination for the missing Winterfall Shaman objective when held and unfinished. Tested both ways from Salfa at 3,156.39 yards. The other two objective slots and native waypoint priority are unchanged.

### v1.5.499: quest log and routing audit refresh

See the [full quest-log and routing gap review](quest-route-gap-review-2026-11-29.md) for the measured baseline, Shortest Path Forever comparison, priority lanes and acceptance criteria. This supersedes the historical headline counts without discarding earlier scoped evidence.

- Fixed stale world-map route art on map-style changes and drawing when the native map viewport has no intersection with the map canvas. Opening or returning to a valid view can still render the route. All 284 native-pin fixtures and 2,000 paired caller outcomes stayed byte-identical.
- Added the Treasure Hunting Pirate portrait for Cuergo's Gold (#2882), and verified object-source labels for Bad Medicine (#204) and Cook in the Cage (#97047). No drop rates, paths, marker coordinates or targeting behavior were changed by those quest data edits.
- Added a 54-result Tanaris/Un'Goro turn-in regression (34 routed, 20 withheld). Added Zephras controls covering verified Horde turn-ins, wrong-faction exclusion, and exact live identification of a moving Aamelia Windfield. Neither test represents full zone coverage.

### v1.5.498 baseline: standalone quest and routing gap review

See the [quest log and routing gap review](quest-route-gap-review-2026-11-29.md) for current scope, methods, detailed Shortest Path Forever comparison, ranked work and release gates. This is not a Level Guide feature audit.

- **Rank Quest:** 5,600 bundled quest IDs; the evidence union has 5,644, including 44 native-only candidates pending availability classification. Exact Questie-off runtime lookup finds 902 names and 894 portraits over 1,021 nominal kill pairs; 1,350 named combat/capture sources and 1,340 portraits over 4,449 collection pairs. The independent 261 live-caption snapshot leaves 70 unclassified, not 70 known missing mobs. The drop UI has 4,448 distinct quest/item pairs in its own cohort: 381 solo suffixes, 363 grouped, 1,313 gain the optional Classic fallback in solo, 2,753 no audited suffix. Lack of a suffix isn't necessarily a missing rate; verify whether the objective is actually random loot.
- **Active quests:** exact .498 on the existing 1,000 paired dry-connected quest fixtures (269 quest IDs / 36 charts): standalone 415 exact, 236 alternate, 40 verified approach, 224 missing matched destinations, 85 faction refusals. Injected native: 836 exact, 162 refused as hostile, two budget limits. The 145 native-exact/standalone-missing cases are investigation leads, not 145 established data bugs. A separate Tanaris/Un'Goro ready-turn-in audit found 17/27 verified paths in each mode; do not combine its denominator with that corpus.
- **Map pins and Shortest Path Forever:** 178 routes, 72 unreachable, 32 expected hostile refusals and two budget cases in 284 exact NQT outdoor replays. In a matched offline SPF 1.51.1 height-aware run, only 43 unreachable rows and two budget rows have an upstream route without recorded wet cost, not automatically safe or live-discriminable. Keep physical floors, known entrance/transport transitions, faction rules and both actual renderers as separate gates. The 46/51 independently validated outdoor chart candidates are not a game-wide route pass count.
- **First checked fixes after the baseline:** stale world-map captions between map hosts and clipped hosts drawing full-canvas routes; one exact Cuergo pirate portrait and two exact Kurzen object-source labels. Scope does not alter routing geometry or drop rates. All 284 pin and 2,000 paired quest-caller rows unchanged in the next tested candidate; 13 scoped regression suites passed.



### Current continuation: v1.5.536

| Lane | Verified progress | Remaining acceptance gate |
| --- | --- | --- |
| Native map pins | [Hinterlands](blueprint-progress-535.md) restored eight exact dry shelf cases; [Silverpine](blueprint-progress-536.md) shortens one exact shoreline pin pair in both directions and factions. Existing independently sampled pin replays stay intact. | Hinterlands eastern pocket has no verified dry exit in the signed local search, and the Silverpine mainland corridor is a separate unresolved case. Do not conflate either with the repaired local links. |
| Quest tracking and two-map route rendering | [Arathi typed loot](blueprint-progress-531.md), [Hinterlands loot](blueprint-progress-533.md) and [Redridge hand-in](blueprint-progress-534.md) have isolated verified cases. [The no-route transition](blueprint-progress-532.md) no longer touches the world-map canvas when it cannot draw. | Live readable height near the Redridge lower floor and comparable correct floor proofs for remaining caves and overlapping surfaces; a valid 2D pin alone does not establish coverage. Continue separately for starts, active objectives, and hand-ins. |
| Quest objectives | [Cold held quest items](blueprint-progress-533.md), [custom loot targets](blueprint-progress-534.md), and [dungeon loot targets](blueprint-progress-535.md) now resolve for their exact quest/item pairs with Questie disabled. | Unverified actors, art and rates remain separate. Keep item use, object loot, vendor purchase, and random drop inventory distinct before classifying a missing percentage or portrait. |
| Level Guide integration | [Manual selection](blueprint-progress-533.md) replaces only a Journey-owned temporary pickup route. [Cross-zone ready turn-ins](blueprint-progress-535.md) show in the current-area plan; [quest-log capacity](blueprint-progress-536.md) constrains verified pickup ranks. | Recheck against a live character with existing saved Journey data, explicit native pins, partial chains and unknown quest eligibility. Proof of planning is not proof of a walking route. |

Counts above belong to their own controlled cohorts. No aggregate route-coverage percentage is established.

### Missing-tile follow-up, 1.5.606

The 41 archived coordinates labeled `noDryTile` are on **two** omitted dry tiles, not 41 missing tiles: world 0 (-24, 1), Stranglethorn quests 705, 1107, 95770 and 95773; world 1 (-1, -11), Durotar quest 825. The current terrain review reproduced the water-side coarse classification for every sample. Of these, 11 Stranglethorn fine-grid points also contain a terrain or model span below the swim surface; those spans are 36.969–98.732 yards below the surface and are not outdoor footing. The Durotar fine point has only blocked or swimming spans. This closes the dry-tile triage, not underwater routing or separate quest placement. No walk connector was added for these points.


### Arathi–Hinterlands exact pin recovery (1.5.608)

Twelve new cross-zone and four local Arathi replays drew on both maps with the selected pin unchanged. These are four proven exact pairs, not arbitrary chart coverage. The existing 284-case native-pin census was byte-identical, and the unsupported shelf and offshore endpoints remain excluded. See [route evidence and QA](arathi-hinterlands-native-pins-608.md).

### Two verified local Arathi pocket links (1.5.609)

The eight previously blank local cases (two exact pairs, two directions and two factions) now draw on both maps. The older 16 Arathi and Hinterlands cases remain unchanged. See [local pocket evidence](arathi-two-native-pockets-609.md).

### Northern Tanaris to Thousand Needles (1.5.610)

Sixteen exact cases now draw where both maps were blank: eight across the northern boundary and eight local pin cases. Both factions and directions are verified without moving the pin. The southern shelf toward Un'Goro is distinct and still open. See [north-boundary evidence and QA](tanaris-needles-native-pins.md).

### Seven local Un'Goro links (1.5.611)

Twenty-eight exact native cases across both directions and factions now draw on both maps. In southern Tanaris, the expanded layer-aware search still found no dry exit to the mainland; the possible swim is not shipped as a walking route. See [route evidence](ungoro-native-dry-links-611.md).

### Hillsbrad-Hinterlands seam and local links (1.5.612)

One cross-zone and ten local exact pairs restore 44 cases across both factions and directions, with both maps drawing and the selected pin unchanged. The older 284-case replay results remain unchanged, and eastern shelf and unsupported wall candidates remain separately held. See [route evidence](hillsbrad-hinterlands-pin-seam-612.md).

### Loch Modan-Badlands seam and nearby links (1.5.613)

Thirteen exact pairs restore 52 minimap and world-map cases covering both directions and factions. No global Badlands enablement or unproved Wetlands-Loch transition. See [route evidence](loch-badlands-wetlands-native-pins-613.md).

### Kalimdor inland mountain links (1.5.614)

Two Desolace-Shen'dralas dry mountain crossings and 26 local links restore 112 exact blank cases across both maps, factions and directions. No broad terrain admission or swim. See [route evidence](kalimdor-inland-native-pin-links-614.md).

### Southern Eastern Kingdoms exact dry pin links (1.5.615)

Twelve exact cross-zone paths and 26 local ones restore 152 previously blank both-map cases over both directions and factions. Deadwind and other unproved charts remain excluded. See [route evidence](southern-eastern-kingdoms-native-pins-615.md).

### Kalimdor marsh and highland links (1.5.616)

A Dustwallow-Barrens dry ridge crossing and 35 local links restore 144 exact cases on both maps, in both directions and for both factions. No general chart enablement or unverified wet/interior links. See [route evidence](kalimdor-marsh-highlands-native-pins-616.md).


### Northern Kalimdor exact dry pin links (1.5.617)

A Moonglade-Winterspring hillside shortcut and 44 local links restore 180 exact cases across both maps, directions, and factions. Held candidates include Darnassus chart assignments, wall crossings, and an existing Horde-hostile pair. See [route evidence](northern-kalimdor-native-pins-617.md).


### Tanaris–Un'Goro pin and map-open regression (1.5.618)

The verified dry crossing and a genuine disconnected start now share dedicated map-open regression coverage. The bounded 240-request inventory is not a coverage claim. Five distinct off-mesh targets remain held; the strongest candidate still violates the layer guard. See [Tanaris pin evidence](tanaris-map-open-lifecycle-618.md).


### Pirate Hats Ahoy! in Steamwheedle Port (1.5.618)

A short verified exterior approach restores 24 tested hand-in workflows (48 zone/continent rendering runs) without moving the Haughty Modiste quest marker or interfering with native and service pins. Stacked indoor Stoley and Bilgewhizzle locations remain held. See [terrain and route evidence](tanaris-haughty-modiste-hand-in-618.md).


### Waypoint clear ownership and stacked arrivals (1.5.619)

Two real fail-first waypoint lifecycle cases now have dedicated tests: an OpenMap-only pin can be removed explicitly, and a native pin in a known stacked cell no longer clears on XY alone without travel proof. These tests do not promote a layered destination into a walking route. See [pin lifecycle evidence](waypoint-clear-layer-619.md).


### Verified Feralas and Hinterlands objectives (1.5.619)

Two scoped held-objective anchors now produce the same terrain paths as the native objective POIs across 42 zone/continent render cases even without a native POI. No new guessed patrol, faction relaxation, stacked hand-in, or water route. See [actual quest route replay](feralas-hexx-remaining-objective-routes-619.md).


### Exact Highvale and fishing quests; two additional border corridors (1.5.620)

Highvale Ranger gains only its exact Horde objective route; the other three Highvale rows stay unchanged. Nat Pagle gets two corroborated dry approaches, not a swim or false arrival. Burning Steppes–Redridge and Dun Morogh–Wetlands gain five exact native pin pairs. See [Highvale](highvale-ranger-route-620.md), [Nat Pagle](nat-pagle-dry-approaches-620.md), [native pin evidence](border-native-pin-corridors-620.md).


### Separation Anxiety, Sepulcher ready hand-ins and exact ridge paths (1.5.621)

Same-layer Separation Anxiety paths restore 14 objective replays and refuse all 18 surveyed wrong-floor tests. Sepulcher's certified dry ground connector restores 36 replays across nine exact Dalar Dawnweaver ready hand-ins. Eight exact Feralas and Winterspring native pin pairs add 32 guarded cases. See [Separation Anxiety](separation-anxiety-routes-621.md), [Sepulcher](sepulcher-dalar-ready-routes-621.md) and [ridge pins](feralas-winterspring-ridge-pins-621.md).


### Gordunni foothill connector and three native pin border surveys (1.5.622)

Two exact remaining Feralas elite objectives gain a verified walking connector; 16 formerly blank native/standalone replays now draw. Ten exact native pin pairs over Un'Goro–Silithus, Barrens–Thousand Needles, and Barrens–Stonetalon restore 40 independent guarded map replays. See [Feralas quest geometry](feralas-gordunni-foothill-622.md) and [border pins](three-border-pin-surveys-622.md).


### Dustwallow optional dry edge and Lost for Words objective (1.5.623)

The exact Dustwallow native pin pairs keep the normal graph when the optional signed shortcut is unavailable. Lost for Words gets an exact Horde remaining-objective contour without admitting nearby shelves. See [swamp detours](dustwallow-native-detours-623.md) and [Lost for Words](feralas-lost-for-words-namida-623.md).


### Ashenvale and Stranglethorn objective routes; exact Wetlands shortcuts (1.5.624)

Two standalone objective families add 28 confirmed paths, with unreachable high shelves still held. Three exact Wetlands native pin pairs shorten the tested legs without changing the solver policy. See [Raene's Glowing Gem](ashenvale-raene-glowing-gem-624.md), [Mogh's Legacy Heart](stranglethorn-mogh-heart-624.md), and [Wetlands detours](wetlands-native-detours-624.md).


### Winterspring and Stonetalon native detours; Verog exact approach (1.5.625)

Three independent signed same-chart native pin pairs take shorter verified paths without affecting old guard outcomes. Verog's Head now routes to the paired native-equivalent nearby approach instead of an off-mesh bundled point. See [native detours](winter-stonetalon-native-detours-625.md) and [Verog](barrens-verog-head-route-625.md).


### Stranglethorn native detours and a second Hardened Tumor site (1.5.626)

Three exact dry native pin paths take verified shorter courses without a terrain or solver policy change. The new Horde Hardened Tumor objective site restores eight routes while preserving the old site's eight routes and refusing disconnected layers. See [Stranglethorn](stranglethorn-native-detours-626.md) and [Hardened Tumor](silverpine-hardened-tumor-626.md).


### Desolace native detours and Thick Yeti Fur (1.5.627)

Verified same-chart Desolace shortcuts retain exact native pins in 12 scenarios. Thick Yeti Fur's exact Winterspring objective gets 24 successful standalone route replays identical to native, while the separate Umi ready hand-in remains held by physical evidence. See [Desolace](desolace-native-detours-627.md) and [Thick Yeti Fur](winterspring-thick-yeti-fur-627.md).


### Badlands pin cuts and two Tanaris Field Sampling legs (1.5.628)

Badlands gets two exact verified dry alternatives without changing planner policy. Tanaris Hyena and Scorpid sample locations use exact unfinished quest item and native record, route only with the correct current kit/module in bags, and preserve older Basilisk and ready routes. See [Badlands](badlands-native-detours-628.md) and [Field Sampling](tanaris-field-sampling-routes-628.md).


### Silithus pin routes and exact Brill vendor approach (1.5.629)

Three distinct signed Silithus pin pairs follow shorter verified routes. The Chill of Death's exact Coarse Thread purchase can route to a verified nearby Abigail Shiel approach; ready hand-in and layered origins remain unchanged. See [Silithus](silithus-native-detours-629.md), [Brill vendor evidence](brill-coarse-thread-vendor-629.md).

# Standalone routing and quest coverage: December 3 checkpoint

Client evidence: WoW Forever 1.60.1.71139. Testing uses the packaged NQT
controllers and renderer harnesses, not a live playthrough. Open Map is
the integration under test. Neither MapWise nor Shortest Path Forever is
required.

## Coverage metrics and what they mean

| Replay set | Verified result | Open work |
| --- | --- | --- |
| Native pin sweep, 142 controlled directions | 94 routed, 36 unreachable, 10 blocked by guards, 2 hit visit limits | Reconcile real failed starts/endpoints with terrain witnesses; do not count either a refusal or a disconnected chart as coverage |
| Four disputed pin pairs | 16 directions/faction combinations unreachable in runtime; independent coarse search could not connect any | Find portal/floor or dry connector proof, then retest both displays, both directions and both factions |
| Felwood to Winterspring positive control | 29.635-yard signed gateway, rendered on both maps both ways | Other pin in the same zone pair is still unreachable; do not broaden the exception |
| Tirisfal to Silverpine Alliance detour | 8,819.701 yards matches independent guarded A* for that exact pair | Check new pairs separately. Removing the hostile areas for diagnosis changed the length to 2,129.293 yards, so that apparent shortcut is not legal |
| Hinterlands altitude investigation | 440 controlled runtime samples, 92 routed, 24 offmesh, 324 provider unavailable | Zero offmesh-to-routed transitions when varying tested Z at the same XY. Needs a positive exact-atlas reproduction before changing failure cooldown |
| Tanaris map-open and Open Map | Existing no-route, invisible canvas and protected interior checks still pass | Reproduce Dennis's in-game LUA error or get its exact stack before claiming fixed; no fallback route is warranted |

The first two replay sets overlap and must not be added together. The 142
cases are not a zone-wide denominator. No universal routing or FPS claim.

## Next route gates

1. Reproduce an exact native endpoint/quest, map ID, terrain level, build,
   mode and faction with recorded departure, target and failure. Compare
   stock and Open Map surfaces without replacing a manual pin.
2. If graph connectivity is the problem, pair the suspected connector
   with independent same-build dry standing heights, reciprocal legal
   neighboring cells and obstacle/faction guards. For the remaining
   Feralas cases the existing 2.803-yard layer discrepancy is unresolved.
3. If point projection or lifecycle fails with a legal, connected route,
   add focused replays of both surfaces, including the no-route, interior
   and coordinate-readiness cases. Guard against stale geometry and
   overwriting a player's pin. Record whether any perf improvement is
   measured in-game or only in harness calls.
4. Re-run the relevant exact-pin census and a full packaged QA gate.
   Maintain separate counts for quest objectives, turn-ins and native
   pins. Evidence gaps stay open rather than being labelled fixed by
   adding an NPC portrait, broad map whitelist or direct line.

## Quest and Guide gates

Current work targets exact missing NPC macro/portrait choices and missing
guide directions that are recoverable from same-build quest objectives
and exact actor item associations. Separate these from drop probability,
which is not implied by a native item association. Verify the two English
locales where applicable; retain authoritative live progress, quest-line
faction identity, class/level/prerequisite gating and no pin side effects
for a cold text hint. Cold guides cannot create a waypoint without their
own endpoint evidence. For each promotion use a failing base UI fixture
and inspect the actual clickable result, including overflow choices.

### Later check: exact failed pin pairs

The same 142-case sweep contributed eight exact recorded pin pairs for a
separate connectivity diagnostic. All 32 packaged direction/faction cases
remained blank on both surfaces: 28 unreachable and 4 correctly blocked by
hostile-settlement guards. This overlaps the original denominator. Using the
same build's reciprocal compact graph with narrow and stacked cells excluded,
independent searches from both endpoints found no connected path or touched
window boundary in all 16 executions.

| Exact chart pair | Separately tested pairs | States visited forward / reverse |
| --- | ---: | --- |
| 1416 / 1421 | 1 | 557 / 239 |
| 1417 / 1425 | 2 | 1246 / 4; 1246 / 9 |
| 1412 / 1456 | 2 | 1502 / 26; 1502 / 73 |
| 1413 / 1441 | 1 | 42 / 499 |
| 1448 / 1452 | 1 | 31 / 1523 |
| 1448 / 2482 | 1 | 1317 / 477 |

These are exact reviewed endpoints, not whole-zone findings. The searches
do not rule out a valid fine-layer route at a different approach. Keep the
existing signed Arathi/Hinterlands and Felwood/Winterspring routes in place.
The next useful evidence is independently witnessed floor height, continuous
ground and obstacle clearance near an open cluster boundary.

### Recovered exact quest turn-in routes in the Barrens

Thork (#3429) is the confirmed Horde recipient for Disrupt the Attacks
(#871), The Disruption Ends (#872), and Supplies for the Crossroads (#5041).
The corresponding native quest POI replays exposed eight missing ready
quest/origin combinations across four already surveyed dry paths. All eight
now render on both maps. No new terrain was added. The #5041 expansion
changed four of 32 cases; the other 28 samples were unchanged
([evidence](barrens-thork-supplies-71139.md)). The earlier #871/#872
expansion changed four of 24 cases ([evidence](barrens-thork-shared-ready-71139.md));
the cohorts overlap and should not be added as unique endpoints.

The 142-case manual-pin census and its unresolved gaps are unchanged.
No routes were enabled based on a near match, uncertain floor, or quest
name alone. Pairs requiring additional evidence are still open.

### Green Hills of Stranglethorn ready-route gaps

Six previously missing route combinations (two origins for each of
Chapters I, II and IV) now reuse verified dry terrain to the exact Barnil
Stonepot hand-in. Both faction variants and both map overlays passed
in 12 replays, with 238 comparison results unchanged. The manual-pin
coverage census is still unchanged. See [evidence](stv-barnil-green-hills-shared-71139.md).

### Finding more exact ready routes without guessing geometry

The offline `tools/audit-nqtdb-shared-ready-candidates.lua` survey lists
known signed ready legs and candidate quest references. An audit of
the packaged 71139 references contained 47 signed route rows and 181
candidate rows; six signed rows had no catalog-linked candidate. These
are not coverage or routing counts, and include faction repeats and
starter-only leads. The exact first promoted follow-up covers #906,
whose confirmed turn-in Thork differs from its quest giver. Four routes
recovered; 36 route/faction replay rows unchanged
([evidence](barrens-thork-lok-ready-71139.md)).

### Follow-through: signed path continuation and exact turn-ins

- Razor Hill: three ready #815 and three Horde ready #96655 approaches to Cook Torka use the same signed geometry. The cooking lesson, alternate receiver/pickup and other faction do not activate those approaches. Keep quest/origin combinations distinct from unique terrain.
- Tanaris: verified outdoor #2865 and #3380 approaches reuse signed terrain; they do not create dungeon exit or cave coverage. Typed cross-zone manual pins can recover only through the exact destination chart with existing graph connectivity.
- Dustwallow and Wetlands: two and three existing pin contours respectively no longer detour when the start is on an exact signed first segment. This is not new area coverage. Tests include both surfaces, faction and height protections, and exact pins.
- Dungeons: selected quest state follows explicit game evidence of departure, eligibility or recovery. Text-only Sunken Temple guidance for #3528 and #3446 never implies navigation or a quest phase change.

Open work: no diagnostic justifies enabling the held Feralas layer or unknown cave floors. Verify another quest recipient against exact native ready data, or acquire reciprocal cross-chart/vertical-transition witnesses for the existing held cases. Published coverage depends on the release checklist; these audit counts are harness evidence, not live gameplay or a full denominator.

### Felwood / Winterspring: narrowed a disconnected pin pair
On 1.5.883 this exact outdoor pair still returns unreachable with no route paint in all four faction/direction runs, after one callback. An intentionally permissive graph search including existing World 1 contours, dry links and surveyed legs, without faction or exact point filters, reached 79 compact groups from 5422 but not destination group 19875. The independent strict dry-mask footprints were 31 and 1,523 cells with no bounded-search exit. The existing, different signed connection 22201 to 19875 still draws a 29.635-yard walk on both maps. The nearest gap crosses build 71139 fine tiles 1:35_19 and 1:36_19; no authorized raw fine payload or exact continuous dry traversal was found in available evidence. Next input: independently verified reciprocal same-floor fine terrain or a witnessed legal walk connecting the two exact footprints. This is not evidence of impossibility in game. No terrain, routing guards or coordinates changed.

The latest pinned-source pass independently matched both relevant upstream coarse tiles, but those tiles contain only 67×67 samples and cannot supply the missing original fine terrain and model-wall evidence. The Mulgore/Feralas alternative is also held: a permissive two-link component chain exists, but none of its three required approaches connected under the reciprocal single-floor dry masks. Do not enable either by widening adjacency or a landing radius.

See [the exact ready-route triage](ready-route-candidate-triage-71139.md) for which remaining shared-receiver leads need new native evidence rather than another broad compatibility rule.

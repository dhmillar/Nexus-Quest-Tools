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

### December 4: build 71139, unpublished route and Level Guide checkpoint

- **Released baseline:** 1.5.909. Candidates are not coverage already available to players.
- **Exact ready returns in .910–.911:** one Remy return for #99129; two Wetlands returns to James Halloran (#471 and #484); five Aerie Peak returns to Gilveradin Sunchaser (#77). Same-world, typed ready phase and faction remain required.
- **Exact objective routes in .912:** seven signed Alliance Northshire Red Burlap Bandana gain spots for #18, scoped to the held, unfinished native objective (item #752 / objective #381191). In .914, cached and pending objective routes stop displaying on both maps at native completion even when a POI remains stale; a real rollback restores the verified route. Manual pins keep their existing separate lifecycle. Full .914 archive replay still under verification at this checkpoint.
- **Survey triage:** 221 exact signed endpoints match objective-gain observations; 194 are objective-eligible evidence, 27 are manual-only evidence. These are not newly working routes or coverage percentages. The 20 Alliance Hinterlands endpoints whose native quest givers are Horde-only must not be promoted as Alliance quest routes. #98815 Highland Hides has text guidance, not a newly verified route. Krazek's chart cell contains multiple terrain heights; keep exact ready returns held pending a witnessed same-floor approach.
- **Integrated .915 QA only:** package hash `f388bf7aa823b5c5a1f58db743f7d8b9df3a2ac0f58fe7a945d9d9738f186456`. Compared with .914, only LevelGuide, LevelGuideBatchView and TOC differ. The guide uses current character progress without Build Journey or the standalone Zones tab, ranks eligible areas and retains a separate Dungeons view. Map/Track still require explicit clicks. New exact cases include Highland Hides, A Lesson in Literacy and Forlorn Gardens; live objective text supersedes the bundled clue. The focused suite and old-behavior compatibility audit are separate from the release gate. No actual in-game QA, install or publication was performed.


### Gelkis Shard objective lifecycle, checked against public 1.5.914

Quest #96010 has three signed approaches to the exact native Shard objective, from Feralas and two Desolace origins. The original route stayed visible after the quest objective completed if the live game marker still returned the same point; the Feralas fixture retained draw segments on both map surfaces. Candidate 1.5.916 invalidates only the quest-derived signed path, using the native held/unfinished proof before reusing it. Existing pins, terrain and recipient routes are untouched. All three approaches passed with each faction, including both cross-zone map views, rollback to unfinished and manual pin independence. Full exact package regression is running. No new coverage percentage, terrain or public release is claimed.


### Dynamic Level Guide legacy behavior crosswalk (1.5.917 QA)

| Previous behavior | Current entry point | Exact candidate result |
| --- | --- | --- |
| Build/Resume/Skip/Finish a stored Journey; separate Zones tab | Live current-character view and Best Zones | Intentionally replaced. No new saved plan or automatic navigation. |
| Move a ready quest's XP to its verified outdoor recipient | Best Zones, then quest row Map | #293 and #5245 count XP once and reject a stale map click after rollback. |
| Outdoor deliveries mislabeled as dungeons | Current next step and Best Zones, then quest row Map | #2318 Badlands and #2340 Orgrimmar stay outdoors. Wrong actor grants no hand-in; removing the quest retires it. |
| Held Blackfathom Deeps quest below recommendation band | Dungeons > Blackfathom Deeps > Seeking the Kor Gem (#1442) | Verified guidance remains, weak evidence creates no pin, exact dungeon chart can be opened, and a verified ready hand-in may open Darkshore. No false offer or opposite-faction fallback. |

The sealed 50-case package remains unchanged; the three migrated fixtures above were replayed separately against its exact archive. These are fixture results, not in-game validation or a released guide.


### 1.5.916 release verification
The Gelkis Shard lifecycle fix shipped on GitHub on December 4 (906 exact paired checks; the expected defect reproduced only on 1.5.914). All 73 installed files match the independently verified ZIP, with a rollback backup. Path coverage did not expand in this release; the three signed approaches now stop drawing after objective completion and preserve manual pins.

### Route recovery after temporary unreadable faction

Replay on the exact 1.5.916 release finds no stale paint after build, floor, faction, held state, or item proof is withdrawn. When faction becomes known again without moving, both same-zone Desolace Gelkis Shard approaches wait 18.7 simulated seconds in both factions; the cross-zone approach recovers in 1.1 seconds. The generic off-mesh retry key does not include faction. Preserve the unknown-faction guards and identify a narrow retry invalidation; do not bypass the verified route solver or broaden the signed paths.

The sealed Level Guide also passes the cold-open Vilebranch native acceptance/withdrawal replay; no stale tracking or pin writes. The 906-case compatibility comparison against the current public build is underway.

### Candidate recovery after temporary unreadable faction

All four affected Desolace faction-and-origin combinations recover in 1.1 simulated seconds in the candidate, down from 18.7 seconds, and the exact Feralas approach stays at 1.1. Only an off-mesh quest failure from the bundled solver recorded while faction is unknown becomes immediately retryable after a verified faction appears. Both maps stay blank when proof is withdrawn. Existing pins, position, floor and terrain guards, and ordinary failure throttles are unchanged. Six focused route checks passed; no release yet.

The sealed Level Guide passed a migrated Feralas strict-successor check: a completed predecessor alone does not make an unverified POI actionable; matching live NPC identity and coordinates do. The same replay still excludes wrong faction, race or class and handles closed gossip and the verified ready handoff.


### Dynamic Guide compatibility comparison complete

Exact sealed 1.5.917 vs public 1.5.916: 906 comparisons, 870 passes, 35 candidate failures, and one pre-existing portrait fixture failure. The failures are not waived; some assert the former manual Journey UI, and retained user-facing behavior needs a new entry-point replay before release. The separately staged 1.5.918 routing-only gate is running against public 1.5.916.

Eight supplemental Dynamic Guide fixtures now pass independently of the unchanged 50-case seal. The latest verifies Zul'Farrak / Nekrum's Medallion (#2991): the Dungeons page distinguishes known catalog totals from live listings, shows verified guidance to Thadius Grimshade before and during objectives, rejects contradictory recipient evidence, and only advances to hand-in on native readiness. Closing an expired hand-in panel reverts to objectives; native readiness restores the Blasted Lands step; completion retires it without changing a manual pin or saving a Journey. Other supplemental passes cover moved XP hand-ins, outdoor courier handling, Blackfathom guidance, cold native acceptance, strict Feralas offers, Linken's hand-in and Deadmines reentry. No in-game or release claim.

The sealed Dynamic Guide now passes 60 focused checks. The two new ports verify Blackrock Legal Records (#96075) across Spire/Depths, including repeat acceptance after recorded completion and stale removal, and The Orb of Soran'ruk (#1740) with native split objectives, no double-counted XP, rollback, and stale-map refusal. The old saved-Journey portion of the alternate-dungeon fixture remains to be mapped. No install or publication.

### 1.5.918 shipment and next routing controls

The verified Gelkis recovery fix is public and installed (907 exact paired checks, including two fixtures independently rerun after runner setup errors). No coverage gain is attributed to recovery alone. The current public runtime was then retested on 20 previously surveyed corridor/faction cases in Winterspring and the adjacent chart: eight rendered on both maps; twelve did not draw (including two wrong-faction controls for #96616). Exact #5082, #5054, both #95318 approaches and #95378 remain reproducible provider misses. Do not promote these from offline corridors alone: verify native objective, faction, and continuous floor first. Both #95026 paths, #93952, and the Horde #96616 legs are positive controls, not new coverage.

All 60 focused Dynamic Guide fixtures pass when layered on exact public .918 bytes. This does not clear the legacy integration differences or constitute a Guide release.


Manual-pin correction for the 20-case sweep: the runner deliberately lets native pins override quest tracking. Quest numbers label how the test coordinates were chosen, not the active navigation source. Ursius (#5054) passes exact native pursuit and return at 815.88 and 815.85 yards on both maps; the same manual pin does not inherit the deliberately quest-only verified path. All twelve manual-pin misses reject the provider before search. The coarse API reported none as layered, which is not positive proof of floor suitability. No reason to raise search limits or generalize quest-only paths. #96616 was a Horde-only positive in this manual-pin replay, not a quest-eligibility test.

Guide: the new Aerie Peak replay passes on the merged .918 runtime and sealed Guide modules. Real Rank Quest auto navigation remains in charge during passive preview, explicit Track hands off correctly, a stock pin retains priority, and the map/details stay within all three tested size and scale combinations. No saved Journey is built. This is focused test 61.


### Separate tracked quests from manual pins (.918)

Exact public-runtime replays passed on both maps: Threat of the Winterfall (#5082; 14 approaches and 14 return starts with/without a native turn-in POI per faction, 84 cases) and Taste of Ash (#95318; seven objective approaches per faction, 14 cases). Their demonstrated manual-pin misses must not be reported as missing tracked-quest routes. Native quest-only coverage remains unchanged; no path was added.

The Dynamic Guide adds a separate regression for Kin'weelay (#2519) offering Locating the Lost City (#95770) after the verified predecessor. The actual Guide entry point handles Greeting and Gossip, opens only the explicitly requested map, refuses a stale click, rejects an unreadable native offer flag, keeps full/unknown log capacity advisory, and transitions through acceptance, readiness, and completion without writing a quest or pin. Verified against the sealed Guide modules on exact .918; not shipped.

Blizzard's Dec 3 hotfix stops erroneous Horde drops of item #11446, but does not establish the fate of previously acquired copies. Reproduced a false secure alert on .918 for simulated earlier Horde copies with both warm and cold native quest data. Candidate denies the exact note in the alert and Guide's shared bag proof unless Alliance faction is known. Positive Alliance control continues working; sealed Guide's Blackrock Depths sequence remains green. No live legacy copy, release or install was claimed.

### The Hydra's Head: guidance without invented routes

Twelve exact public .918 controlled runs (two historical endpoint candidates, each of three item objectives, both factions) report provider_missing with the quest actively tracked, not just on a manual pin. One surveyed endpoint still lacks reliable floor proof; the other can be reached in the coarse offline solver but lacks an independently verified live endpoint-to-actor binding. The quest's native 71139 instructions do name the House of Diseases tree, Alchemist ward, and north ridge slime pits. The dynamic Guide candidate now shows those landmarks and the corresponding bosses when native objective rows are unavailable. Fresh native progress overrides the fallback, and ready/completed states hide it. No map coordinates, route, or pin were added. Exact sealed Guide reproduces the missing text; separate overlay passes.

Dynamic Guide compatibility: the removed manual Build Journey control had prevented the 917 suite from reaching native readiness checks for the Bloodsail Buccaneers (#604). A new live Guide replay verified numeric readiness, current native proof overriding cached HUD completion, disabled/hidden exclusion, authoritative turn-in despite a stale row, and preservation of manual pin and saved state. This is focused check 64, not a released change.

Extended the existing Kin'weelay live Guide replay to cover returning from Dungeons without any quest event: an unchanged or still-full log does not rescan, available space restores the verified pickup, and numeric readiness changes replace stale recommendations without navigation writes. The original manual Build Journey and separate Zones UI were not restored.

### Stranglethorn historical backlog replay

The old 984-row coarse gap ledger contains 94 rows with a reached coarse path but a missing runtime provider for both factions. Eighteen are local Stranglethorn samples, not 18 missing quests; sixteen have no exact origin/goal match in the shipped Stranglethorn fixtures. Two can be adjudicated separately: the exact #185 Tiger Mastery sample now passes both tracked and manual-pin routing in the shipped controls; #186 has a matched tracked approach only and does not borrow quest-only geometry for a pin. Four native route suites covering #185, #186, #191, and #192 passed both exact public .918 and exact sealed .919. No path or new coverage was added. Keep the remaining sixteen provisional, and require exact floor, actor, and pin policy before upgrading a coarse path.


While the #203/#204 Kurzen route samples remain unverified, the staged Dynamic Guide now tells players to go east from Rebel Camp for the Jungle Fighters and distinguishes Medicine Men remedies from the supply-box extract. Exact native 71139 narrative and objective text support both hints. Before/after Guide replay confirmed the actual walkthrough, independent native progress, ready phase, and unchanged pin. No new path or drop rate was inferred.

The rebuilt Guide now has direct coverage of low-level Westfall and Tirisfal: verified live offers and XP appear in Best Areas at three viewport sizes, stale Tirisfal disappears when withdrawn, and the pending faction/character swap never changes navigation or saves a plan. This ports the useful contract of the former manual real-regions Journey fixture.

### Beginner routes: useful landmark guidance while geometry is withheld

The historical ledger still lists two Night Web's Hollow and two People's Militia ground-route trials as missing or ambiguous at an endpoint before search. Do not treat the starter pins as objective coordinates or the mine as a verified floor. The current Guide overlay adds the exact narrative field guidance for Westfall (Jangolode Mine, Molsen Farm and Furlbrow's Pumpkin Farm) and Tirisfal (the northwest gold mine; two distinct spider types). The actual Guide refused to show that context before the patch and passes afterward; live objective text, withdrawn quest and existing pin guards are verified, and no route geometry is added. Zul'Farrak native census and XP assertions also passed on exact candidate .920: 15 cataloged are not 15 live, faction/class/capacity information governs confirmed counts, and XP cannot leak into a zone card.

### Raptor Mastery pursuit from Hemet, exact live objective

Actual #196 outbound replay, not native map pins: all ten native Jungle Stalker objective points at the signed Hemet departure failed on public .919 for both factions. Six existing signed grade-36 dry return lines were verified to work in reverse and now route 12 previously blank cases on both maps (six objective points by both factions). The only new use is active #196, exact native objective and signed departure, correct 71139 build, readable faction and outdoor floor. No manually placed pin, Guide-owned waypoint, stale or shifted objective, invalid height, indoor/instance, changed build, or other quest is given this route. Prior tested pinned route unchanged; six existing exact Stranglethorn replay suites passed. Four other native points and the two off-witness historical points are not declared solved. Ready Barnil and tested tracked Chapter III native paths remain unchanged, separate phases from historical ledger samples.

The exact original .920 Guide archive passed all 872 unaffected comparisons. The staged combined archive adds the Westfall/Tirisfal novice guidance, preserves exact Gadrin and Verna offer-to-acceptance behavior, and incorporates the verified pursuits. Run exact final archive gates before any release. No gameplay testing, installation, or publication.

### 1.5.920 shipped; expanded Hemet approach in next QA lane

1.5.920 is the verified GitHub/WowUp release and local installation, with 872 broad checks and 75 focused checks on the exact archive. The rebuilt character-aware Level Guide and six signed Hemet pursuit routes are included. This was software replay, not live gameplay.

The next isolated routing candidate confirms four additional native Jungle Stalker objectives from the signed Hemet departure and all ten from a separate signed sample just outside camp. That is 28 formerly blank cases across both factions and both maps; the twelve shipped cases remain valid. The older nearby departure sample intersects three layers, so it remains deliberately unsupported by this survey, as do the unmatched historical target coordinates. Existing signed return, manual pin, and other quest routes retain their original ownership. All fourteen source terrain tile digests match prior verification; comparisons of the exact release candidate are in progress.


### Tirisfal patrols and Gordo: distinct Guide instructions, route evidence still open

The two Rear Guard Patrol quests have the same name but different native objectives: #356 asks for eight Bleeding Horrors and eight Wandering Spirits at Balnir Farmstead, while #99156 is Riptear near Venomweb Vale and directs players to bring allies. #5481 points to Gloom Weed by the road and the Brill graveyard hand-in. The separate Guide overlay adds these scoped, native-text directions only when the current objective text is missing. It passed the actual Guide replay after the public build omitted the detail; live counts override it, and completion or ready-to-turn-in state removes the directions. It does not add a marker, set a waypoint or assign a route.

The old ledger has six samples across these three quests: four coarse solver paths with missing live providers and two ambiguous endpoints. Exact native monster/item objective identities are known, but the native objective event catalog did not supply verified credit coordinates for these IDs. Keep those endpoints unclaimed; the old coarse paths and the landmarks are not geometry proof.


Guide follow-up (same isolated overlay, superseded by five-quest build): #97558 now gives the native 8/6/3 Duskbat, Darkhound and Vile Fin collection list and Shelene hand-in. #96897 distinguishes its eight Dark Neophytes from eight Dark Enforcers. Both pass the same native-progress precedence, ready-to-turn-in, and no-navigation controls; the historical route endpoints remain separate and unverified.


Refinement for #97558: two historic manual-pin coordinates exactly match an existing signed Horde tracked quest test. On the current 1.5.921 QA archive they route when that quest is actively selected (158.477 and 188.673 yards, both maps), but the same coordinates still show provider_missing as native manual pins, and no Alliance case was promoted. These are pin coverage gaps, not missing Horde quest coverage. The additional Tirisfal Guide directions make no route claim.


### Pending next release: exact Tirisfal manual pins and Darkmoon rotation

Separate experimental runtime stages preserve the independent 1.5.922 Guide QA. Two Horde manual pins near Shelene now replay on both maps at 158.477 and 188.673 yards, using independently signed single-floor endpoints, reciprocal dry 71139 movement and the exact origin only. The original quest-only legs are unchanged. Other factions, offset endpoints, bad height, indoor or instance context and unknown build remain outside scope.

The Darkmoon voucher hand-in uses only a unique current native quest marker on one of the two Faire maps for the correct faction, not last month's Elwynn coordinates. Native Elwynn still passes, as does a simulated native Mulgore marker; inaccessible/conflicting/expired pins fail closed. The three travelling vendors are no longer listed as permanent Elwynn shop points. A user's unrelated map pin is preserved. No calendar hardcoding or new route geometry.


A third independently certified manual pin now passes near Deathguard Linnea for the old #356 ledger sample: 301.510 yards on both maps for Horde from the exact signed anchor. That is separate from the old tracked quest route and does not widen the signed cells. The Shelene pair continues passing, existing Tirisfal quest flows are unchanged, and all three are staged for the next runtime package, not included in the 1.5.922 Guide-only archive.


### Riverglades exact pin, with Barrens and Durotar Guide improvements

The old Foal Play gap was a manual-pin miss, not missing Alliance quest tracking. The exact pin from Benjy Wheeler to the native Track credit at Wheeler's Grange now renders on both maps in the isolated candidate: 175.61 yards on the 71139 dry walk mesh. The independent terrain replay checked 77 reciprocal steps, a single floor at both anchors, and required overhead clearance. Wrong faction, offset anchors, wrong height, instances and unknown builds stay unsupported. The existing reverse pin and six tracked Foal Play flows are unchanged. Coverage applies to the exact surveyed anchors only.

Five separate Level Guide details now give useful steps when the live log omits objective text: Chen's three brewing ingredients (#821), the stolen supplies in Razorwind Canyon (#834), Savannah Lion Hides (#95494), checking Sprung Traps (#95507), and finding the Track by the stables (#94615). Full native progress wins when it arrives; the text is removed when ready or completed. Guide directions create no route, map pin, or automatic tracking. The two verified overlays are not part of 1.5.923.

### Tanaris exact Gahz'ridian approach: both factions and both navigation modes

A formerly blank route from the surveyed point near Marvon Rivetseeker to a native Gahz'ridian Ornament credit point now draws the 379.82-yard path on both maps when tracking the quest or navigating an exact manual pin, for both factions. The underlying path uses 156 validated dry reciprocal walk edges, single-floor endpoints, 5.16 yards of minimum clearance, and no change to the old approaches/turn-ins. Shifted anchors, wrong height, unknown build or faction, indoors and instances remain ineligible. This is a candidate fix, not zone-wide Tanaris coverage.


### Restoring the complete route atlas after disabling navigation

An earlier update added four signed Raptor Mastery legs after the lazy library initializer. This eagerly built the route atlas at module startup and caused 16 of the 40 signed pursuit cases to be lost when the library was rebuilt after toggling the engine, or enabled after starting with routing off. The loop now runs inside the library rebuild. Fixture verification exercises two real off/on cycles and a separate disabled startup; all 40 Alliance/Horde cases render on both maps each time, while an empty startup or disabled routing has no allocated atlas. No geometry, scope, waypoints or native data changed.


### Six additional Tanaris native ornament destinations

From the same surveyed approach near Marvon Rivetseeker, six distinct 71139 Gahz'ridian Ornament credit destinations now have both tracked and manual-pin routes. Before the addition all 24 exact faction/mode cases were blank. Afterward each rendered on the minimap and world map, at about 196 to 655 yards, within the previously validated safety rules. The new paths use five terrain tiles, single floors at the endpoints, reciprocal dry links, and at least 2.4 yards of clearance. Existing routes and turn-ins are unchanged.

Separate replay: 94 old manual-pin coordinates that missed both faction providers were checked twice, once per faction. Current 1.5.924 routes 10 coordinates for both factions and 13 for one faction; 71 still lack routes for both. This is a prioritized historical test sample, not the percentage of world or quest coverage. Coarse survey results and quest labels do not establish an exact objective location.

### Hillsbrad Guide: distinguish the Battle and Helcular phases

The seven matching-title Battle of Hillsbrad quests get distinct native fallback instructions, from the northern farms to Varimathras. Helcular's Revenge displays the three verified flames and the Southshore grave with no assumed cave floor. Live objective text takes precedence, ready and completed states withdraw the fallback, and the Guide adds no routes or pins.


### Gahz'ridian: all 27 recorded 71139 credit locations from one surveyed approach

Added paths to the remaining 20 recorded ornament credit locations from the surveyed approach near Marvon. All 80 new faction and route-mode combinations previously returned no provider and now draw on both maps; the seven existing destinations continue to pass. Ten terrain-tile digests, single-layer anchors and dry reciprocal links were checked independently. This closes that exact recorded sample, not all starting positions, routes or potential in-game spawn points.

### Sunken Temple and Zul'Farrak Guide and filter

Four fallback walkthroughs distinguish Brohann's temple discovery, Fel'Zerul's fetish collection, the Essence Font and the two separate Mosh'aru tablet holders. The Dungeons checkbox now describes its actual hide behavior. Verified through Journey and Dungeons with fresh live progress, ready/completion withdrawal and no navigation changes.


### Barrens sampled pins and field directions

Nine native credit points for Drohn's middle Chen's Empty Keg quest are now reachable from the witnessed Ratchet starting point as exact Horde manual pins. All nine lacked a provider before. Both renderers confirmed the exact destinations along validated dry corridors. Eleven local build-71139 geometry tiles substantiate the sampled terrain; Alliance attempts remained blank and all 18 existing tracked variants retained the same geometry and distance. No blanket terrain proxy or scope widening.

The Level Guide adds six exact cold steps for both other Chen stages, Harpy Raiders and Harpy Lieutenants, and the two Razormane stages. Quest identity is independent of reused titles. Actual UI replay verifies the native-progress override and removal when ready or complete. No route or pin change from walkthrough text.

### Stranglethorn, Un'Goro, Hinterlands and Darkshore follow-through

1.5.930 added 38 exact Stolen Shipments pin outcomes (19 directions) and four Riverglades walkthroughs. The old Stranglethorn fixture covered two of these directions: only those four expectations change, backed by the paired tests and dry proofs. 1.5.931 added 19 Un'Goro Soil cases plus seven walkthroughs and restored the Alliance collection chart independently of the Darnassus hand-in. Hinterlands tests cover eight Lost Grog scoped outcomes and correct three Journey collection charts; Darkshore tests cover the distinct Druid and Buzzbox samples. No game-wide completion claim. The next blocked terrain work is to find an exact safer origin for Buzzbox 525, close the one ambiguous Buzzbox 323 endcap without snapping floors, and verify approaches at Menethil and for the Tanaris south connection.

## December 4: December 3 follow-through

- 1.5.940 published: six same-chart Feralas manual pin cases across both factions around the Natural Materials area. Independently dry surveyed edges only; opposite-floor and hostile controls still reject invalid paths.
- Candidate 1.5.950: 38 manual pin cases and 22 active objective cases across the Barrens, Stranglethorn, Dustwallow and Hinterlands sweep. Distinct faction/direction cases, not unique paths or area-wide coverage.
- Candidate 1.5.952: 49 Elwynn manual pin cases and 22 exact active Alliance cases. The expanded Elwynn/Westfall compatibility replay reports only five expected prior blank-to-routed Horde pins (included in the new cohort); other earlier outcomes are unchanged. Proof set: [Elwynn dry geometry](elwynn-native-outdoor-proof-952.json).
- Candidate 1.5.953: reproduced the minimap painting backward after the player's position advanced past four very short path edges in one tick. The reference shows a 0.8755-pixel backwards segment after a 1.83-yard step. The fix follows consecutive edges of the same verified path within the observed motion budget, without a solver call or world-map rewrite. Heading, hairpin and path safety guards remain. This is a renderer replay, not an in-game fix confirmation.

Next: replay a longer real route with exact moving position and heading, reconcile inter-zone and cave-floor gaps separately, and keep the unresolved destinations visible in the coverage ledger. Never treat a refusal, guessed shortcut, generic target art or projected route line as terrain coverage.

### Wetlands and layered Moonbrook follow-up

Young Crocolisk Skins #484: two native dry paths reduce exact replay distances from 243.23 to 203.99 yards and 310.21 to 246.26 yards. Both directions, both displays, eight manual-pin cases and four active Alliance cases verified. Wrong item, higher floor, build and hostile-settlement guards retained. One existing shorter route was left alone; twelve other tested pairs still lack approved physical evidence.

Moonbrook Espionage #92747: all six recorded objective coordinates intersect multiple terrain layers; all 15 pairs held until the actual objective floor is confirmed.

### Riverglades Hunting the Hunters follow-up

Verified 8 dry pairs out of 28 across two field quest cohorts. Three distinct verified pairs for Hunting the Hunters shorten the engine from 41.73 to 39.12, 47.76 to 43.85, and 59.02 to 53.15 yards. Only consecutive collinear proof steps were compacted. Both directions and maps, 12 manual pin and 6 Alliance active quest cases, with 46 prior outcomes and hostile/floor/build/typed phase preserved. Separate 24 Watcher Cornelius boundary cases and all tested Twilight Charm layered endcaps remain held, rather than inventing access.

### Hinterlands exact Cannibalistic Cousins movement

Sampled 28 native pairs, excluding exact pairs already in the earlier Cannibalistic Cousins suite. Fifteen independently dry paths; thirteen pairs held for ambiguous endpoints. The comparison exercised 120 runtime directions, preserving 87 and repairing 33: 18 previously blank, 12 shorter and 3 corrected to the actual target. Both factions’ manual pins and Horde active objectives are separate. Completion of the chosen objective immediately invalidates its signed path even if the sibling is unfinished. Replayed both maps plus build, floor, hostile area and wrong-actor guards. One chart was repacked and the other 28 remained byte-identical. Counts are replay outcomes, not unique locations.

### Westfall Defias Highwayman and Western Plaguelands Guide

Exactly 17 of 28 candidate Westfall walking pairs passed an independent geometric audit. Six candidate pairs have non-unique or missing endcaps, three did not connect under strict dry graph checks, and two reached their destination but exceeded the proven 36-degree grade bound. Eight directions from the approved paths repair 24 previously blank cases: sixteen manual pins across two factions and eight eligible Alliance active cases. Both map displays select the exact endpoint. Another 78 fixture outcomes, all 28 unrelated chart blobs and offsets, and the unrelated target-index entries remain unchanged. Existing routes are not overwritten. A genuine completed, mismatched or unavailable objective cannot receive its scoped route.

Best Zones no longer rescales unchanged candidates when an unrelated area appears. Its level, already actionable quest rows, known and estimated rewards, and optional nearby preference remain responsive. Dungeons and recorded-only leads cannot enter the ranked list. Western Plaguelands adds 31 quest-specific instructions, including separate faction cauldron returns and watchtower chains, with authoritative native progress and completion taking precedence. No guide text can create a route or pin.

### Riverglades Beast Entrails and dungeon quest guidance

It Takes Guts #95261: 10 of 36 sampled native-credit pairs passed independent dry-route checks. 25 had ambiguous/missing endpoint floors and one did not connect under the conservative search. All verified walks apply to 15 Beast Entrails (objective #470197, item #268632), not the Rotflesh Mushrooms objective. Both factions and map modes were compared. Out of 80 exact outcomes, 12 previously blank now render a verified path, 40 use a shorter path to their prior exact target, 4 now reach the correct target instead of a different objective coordinate, and 24 are unchanged. The 16 exact quest-state guards rejected the wrong item, wrong goal, over-complete counter, completion, wrong build, indoors, instances, and unknown faction. Only Riverglades chart and its target index changed. The measured proofs do not imply zone-wide coverage.

Added 70 Dungeons-stage walkthroughs for Blackrock Depths, Blackrock Spire, and Maraudon, including Windsor, the two Vyletongue faction hand-ins, the exact live poison requirement for Mother's Milk, and the native key, item or escort phases. Objective replays covered written fallback, live progress recovery, ready/completed withdrawal, and preservation of an existing pin; no placement or tracking is granted by these instructions.

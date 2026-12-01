# Nexus Quest Tools: December 1 route, quest and guide blueprint

Client evidence: WoW: Forever 1.60.1.71139. This continues the [1.5.658 checkpoint](blueprint-dec01-658-checkpoint.md) and the [coverage ledger](route-coverage-blueprint-2026-11-29.md). Quest inventory, graph topology, fixture outcomes and current in-game coverage are separate. Do not use one as a proxy for another.

## What moved forward

- Walking routes: the changelog records distinct verified routes restored or corrected rather than counting each renderer as a separate route. Recent verified objective and return clusters include Arathi, Ashenvale, Desolace, Duskwood, Dustwallow, the Hinterlands, Stonetalon, Swamp of Sorrows, Wetlands, Westfall and Winterspring. Repeat checks keep previously good approaches, faction bounds and exact return actors intact.
- Native pins: the Hillsbrad/Arathi Horde pair uses an exact 1,683-yard route where the prior route was 2,443 yards; native pin mode cannot borrow a quest-only route. The earlier Tanaris/Un'Goro and route-absent map-open replay remain separate gates from terrain reachability. Unknown map coordinates do not authorize reuse of an older service route.
- Rank Quest: confirmed world object, gathering, item-use, NPC dialog, individual drop source and portrait evidence remain separate. Feralas, Dire Maul, Maraudon, Stratholme, Alcaz and Winterspring exposures are individually traceable to native observations. An authenticated source is not a numerical drop rate. Duplicate portrait authority is rejected by the portrait-variant fixture.
- Level Guide: saved Journeys retain skips and selected steps, search is tolerant of apostrophe style, failed active rows remain readable but uncounted, and proven turn-ins can free space in a full log. Local verified outdoor ready hand-ins are distinct from dungeon progression, ranking, XP, and Track. Every action replay keeps the user's unrelated map pin intact.

## Next gaps and verification

| Priority | Gap | Close only on this evidence |
| --- | --- | --- |
| P0 | Route-absent map open, pin lifecycle, layer ambiguity | Both renderers and manual pin ownership agree through open/reopen, no-route, clear, arrive, and cross-zone transitions. Reproduce any further Lua error with its exact stack and tracked/pin state. The no-route case must safely render nothing even when physical coverage is unresolved. |
| P1 | Island, cave and stacked elevation: #95156, #6162, #572; additional dry probes exhausted for Felwood #86577 | A native coordinate and uniquely identified floor or transition; reciprocal continuous traversable terrain; explicit refusal of adjacent false floors. Retest existing route callers, not an isolated path helper. |
| P1 | Exact quest objective and turn-in endpoints from additional origin areas | Separate objective-to-giver, giver-to-objective, faction, steps, chart and terrain tests. Hold paths that have only catalog labels, an alternate valid destination, or unverifiable geometry. |
| P1 | Rank Quest currently missing mob, click targets, portraits, usable quest item, and drop-rate provenance | Native quest/creature/item identity, exact objective phase, actual available portrait and player-click behavior. Record positive rates only from version-appropriate attempts with compatible denominator and scope. |
| P1 | Journey eligibility, walkthroughs, and XP after reconnect, in the middle of leveling, and during dungeon/outdoor transitions | Compare current API visibility and completion at the same character state, exercise both warm/cold history, assert verified/ineligible distinctions, and keep forecast/count/track outputs separate. |
| P2 | Route quality at scale, including pins that loop or take an unnecessary detour | Measure the same pinned origin, goal, faction and floor under the same build. Record absence, length, render latency and stability independently. Morphology or line existence is not evidence of optimality. |

Each package is promoted only after full paired checks from that exact archive, actual regression fail-firsts, a backed-up Windows install and public release verification. This is not a claim of 100% coverage, all routes being fastest, or live-client gameplay certification.

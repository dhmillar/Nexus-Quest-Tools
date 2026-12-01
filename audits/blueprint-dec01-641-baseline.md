# December 1 NQT blueprint checkpoint

Baseline: released 1.5.641, commit f0d7bf893814fa9dfda357c2cf2a1ee86a87a6d1.
WoW: Forever evidence build: 1.60.1.71139. This ledger is not a coverage percentage.

## Changes already in the release (1.5.630 to 1.5.641)

| Lane | Verified additions | Boundaries |
| --- | --- | --- |
| Routing | Darkshore furbolg camp for How Big a Threat?, two Eastern Plaguelands verified dry waypoint pairs, Hinterlands local/continent overlay, verified Dustwallow follower shortcut and long-line clipping, verified Dun Morogh and Western Plaguelands pin pairs, exact Alliance Shriekling Talons approach, eleven cross-chart handoff fixtures. | These are specific routes and behaviors, not all levels, all maps, or shortest-path certification. |
| Quest evidence | Eight Wildheart quest variants; five Boots of Valor / Lightforge Legplates variants; Dispelling Evil exact source and Argent Dawn Commission requirement; normalized exact noncombat objective checks. | Evidence shows these particular sources/variants. This is not a claim that all drop odds, portraits, or quest targets are populated. |
| Level Guide | Ranked zones and next-area handoff; Journey next action, scrollable steps and independent map, no guessed location; ready-turn-in choices; verified dungeon pickup/turn-in breadcrumbs; Scale slider, isolated zone/dungeon state, confirmed low-XP pickup walkthroughs without recommendation inflation; item progress during the accepted-but-not-yet-readable interval. | A dungeon's known catalog count is not the same as listed/available quests. No inferred offer or track/pin without affirmative evidence. |

## Coverage ledger

- The recorded .636 connected replay: 500 distinct outbound/return leg keys across 269 quests, all routed under the recorded fixture inputs. This sample measures reachability, not fastest paths or every possible origin. The later exact .641 package passed all 630 registered paired release fixtures; that gate is regression evidence, not total terrain coverage.
- The separate nine disconnected checks cover six quest IDs. They remain open until a continuous, floor-appropriate link or concrete runtime bug is demonstrated. A route must not be invented to make this counter green.
- #4292 outbound/return; #5147 return; #5381 outbound/return; #6162 outbound; #95943 outbound: recheck against the current caller, map projection and independent physical corridor evidence.
- #95156 outbound/return: .639 cold checks cover three objective locations in quest and native pin modes. Required missing evidence is a traversable egress from the Ember Bladewhisper island around 66.09,79.63 to the mainland with verified elevation/surface. Do not rerun unchanged probes.
- Quest data: classify each found gap as missing evidence, data exists but does not reach the addon UI, or independently fixed. Do not treat unknown rates as zero or a guessed portrait as evidence. Reproduce a visible Rank Quest row before declaring a fix.
- Level Guide: replay the action users take (opening a tab, selecting a quest, or following a step), cold and warm history, and at least one negative control for blocked progression. Do not use standalone helpers alone as a release gate.

## Promotion

A worker's result is not a release. Copy only reviewed changes to an isolated candidate, use the exact paired archive gate against the previous verified reference, require all candidate cases to pass and inspect fail-first controls. No tabular result means no promotion. Update release truth here only after GitHub/WowUp and the installed manifest are verified.

## First overnight batch (candidates under validation)

- Level Guide: the real Journey UI used older completed HUD state even after the current native log showed that the same quest was incomplete. Verified stale-ready regression, confirmation after readiness returns, no change to an active route, unavailable-state and disabled-quest controls.
- Quest evidence: [13 exact scripted credits](quest-scripted-action-cohort-71139.md); pinned-action census moves unresolved rows from 54 to 41 in this cohort, without guessing any portrait or drop rate.
- Routing: Felwood #6162 still has no full-leg path with exact native elevation. The short local pin rendered 5 minimap and 4 world segments, but four cold full-leg checks rendered none. A reciprocal dry same-floor search from the giver exhausted 766 cells; wider diagnostic thresholds exhausted 1,752. The physical egress remains open. Do not apply a straight-line or copy an unverified edge.

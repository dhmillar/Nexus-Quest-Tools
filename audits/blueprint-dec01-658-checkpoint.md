# Nexus Quest Tools: Dec 1 blueprint progress

Build under test: WoW: Forever 1.60.1.71139. This continues [the 1.5.641 checkpoint](blueprint-dec01-641-baseline.md). Inventory counts, evidence replays and regression tests are different measures. None is a percentage of all walkable routes or proof that every quest is covered.

## What this release series addresses

| Area | Verified improvement | Boundary |
| --- | --- | --- |
| Walking coverage | Horde Krom'rosh quest legs for A Message in Blood and Food for the Taking; both Lack of Surplus objective approaches and return; the third recorded Nesingwary start for Big Game Hunter. | Specific verified origin, objective and turn-in legs. Existing faction, floor and instance gates remain. |
| Map pins | Silverpine's verified pair is 192 yd instead of 599; Swamp of Sorrows is 199 yd instead of 919. Both directions and factions were replayed against both map displays. A native pin with unreadable coordinates no longer draws an unrelated local services route. | No arbitrary cut across terrain. The verified owner fallback remains for a real Nearby Services pin, since the client can briefly hide its coordinates. |
| Rank Quest | Separate dialogue and vendor hints for Trevan Rol and Plugger Spazzring. Four verified creature targets across Natural Materials, Chen's Empty Keg and Improved Quality; Frayfeather targets for Metallic Fragments; required Ultra-Shrinker step for Zapped Giants. | Natural Materials' 53% is a party sample (11 of 21 windows, two contributors), not a solo or per-kill estimate. Small single-contributor samples corroborate identity only. A contradictory untransformed corpse observation was not added. |
| Level Guide | Compact Journey and area preview pagination; preserves actionable held work when a full log blocks a pickup; verifies the Redridge turn-in before offering the Westfall follow-up. Shared Dungeon cards retain live availability evidence and give the verified next leg for Orb of Soran'ruk. | No auto-accept or route replacement. A dialogue without a current map marker does not certify coordinates; conflicting counters do not certify the next dungeon. |

## Remaining work

- **Native quest legs:** retain blocked and unknown cases separately. Riverglades #95156 needs verified island egress at the appropriate height; Felwood #6162 needs a proven continuous exit; the Strand/mesa and overlapping-floor checks in the prior ledger remain until retested. For #572, the recorded NPC position overlaps two terrain layers; only the lower floor has a proven corridor. Do not assign the NPC to that floor without evidence.
- **Waypoint quality:** keep route-to-any-valid-site distinct from the requested exact pin. Replay same inputs across addon versions before claiming quality or speed parity. In addition to drawing, verify handoff, cancel, arrival, cross-chart projection, repeated map open and the absence of a stale fallback. Screen the Hillsbrad/Arathi candidate as a separate pin pair, not an inferred quest destination.
- **Quest evidence:** the Nov 30 corpse replay audited 158 rows; 157 matched after the two additional Frayfeather sources, and one conflicting transformation row was withheld. Keep pickup, dialogue, pre-use item, corpse use, vendor and true drop records distinct. Audit actual Rank Quest clicks and never fill uncertain rates with zero.
- **Journey and Dungeons:** next validate that the recommended dungeon map can be opened without replacing the player's plan or current pin. Continue eligibility, prerequisites, ready-hand-in and incomplete history checks at the actual UI, including mid-level and cross-zone saves.

Only export a public package when the exact archive matches the staged files, all candidate regressions pass, intended fail-first cases are present, and the public archive and Windows install match. Separate fixture evidence from live game verification.


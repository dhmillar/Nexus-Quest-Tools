# Level Guide next-step fixture: WoW Forever

This is a starting test corpus, not a claim of full leveling coverage. It joins native 71139 quest records to shipped NQT 1.5.497 data for three independent flows, nine quests and thirteen state scenarios.

| Flow | Tested audience | Safe working itinerary | What must not be inferred |
|---|---|---|---|
| Northshire to Goldshire | Level 4 Alliance | #91758 ready: Tordrin. #91772 offered: accept from Tordrin. While active: find tracks with the supplied kit; when ready: Marshal Dughan. #91775 becomes actionable only after a live offer. | nextQuestId is not proof of a server gate; no fixed next checkpoint, complete track route, or auto-use. |
| Valanaar dialogue | Level 9 Horde | #92700 ready: return to Ayessa. #92708 held: listen to the real Ayessa (NPC 251968), not the credit record. #92684 can be an optional detour if live and useful. | Do not hard-gate #92708 on #92700 from chain resemblance. Aamelia roams; no readable live location means no static pin. |
| Stranglethorn / Drowned City | Level 40 Horde | #95748 → #95770 → #95775, with shipped exact prerequisite edges. Live #95775 offer from Kin'weelay can be picked up solo; its dungeon objectives are a separate suggested party segment. | Unlocking a prerequisite does not prove an offer, party size alone does not certify readiness, and the outdoor giver's pin is not a dungeon floor endpoint. |

## Progression design

- Keep proven required dependencies, ordered hints and optional-when-live links separate. Absence of a hard edge does not certify an unobstructed pickup.
- Resolve complete, held-ready, held-in-progress, actively offered, known-locked, eligible-unconfirmed and ineligible separately. Recompute on quest-log or gossip updates. Database-only, hidden and unreadable entries never increase the actionable count.
- Determine the next action and endpoint separately. When an exact floor, remaining checkpoint, readable moving actor or safe path is absent, describe the next in-game action without inventing a waypoint. A confirmed map pin is distinct from a verified walking route.
- Rank held progress, suitable XP and shorter verified objective/turn-in loops above raw zone counts. Estimate time and XP only from evidenced inputs. Exclude gray pickups from suggested leveling but preserve explicit tracking and verified prerequisite hand-ins.
- Party mode changes ordering or duration estimates, not character eligibility. Separate outside pickup, dungeon entry constraints, objectives and turn-in. Accept and Track remain user-initiated.

## Acceptance and provenance

Run node tools/check-level-guide-itinerary.cjs NQT <71139-quests.enUS.json>. It verifies native titles and levels, exact role joins, giver/return, shipped hard prerequisite rows and fixture action validity. This checks the data contract, not a running itinerary engine. Feed these snapshots through the future recommendation entry point, then add secret/unknown data, gray-vs-manual override, character isolation, and live smoke tests.

Primary evidence is Efficient Games game-client records (CC BY 4.0), 1.60.1.71139 quests.enUS, and independently observed giver/return records bundled by NQT in LevelGuideData.lua, LevelGuideGivers.lua, ForeverTownPins.lua and NQTDB.lua. No walkthrough content or competitor ranking was copied. Cross-check: [#91758](https://www.wowhead.com/forever/quest=91758/follow-that-kobold), [#91772](https://questing.wiki/wow-forever/quests/91772/), [#92708](https://www.wowhead.com/forever/quest=92708/a-grand-adventure), [#95770](https://foreverdb.net/quest/95770-locating-the-lost-city), [#95775](https://foreverdb.net/quest/95775-the-drowned-city). The Drowned City prerequisite pairs are independently asserted against shipped NQT, not inferred from an ordered list.

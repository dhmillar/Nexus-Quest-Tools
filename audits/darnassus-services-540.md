# Darnassus Nearby Services audit, v1.5.538
The portable census covers all 36 current TownServices categories, reporting actual Alliance results at the center of the city and marking Classic-reference results with ~. Baseline and candidate TSVs are separate; the only category membership change is a staffed barber. Stable position correctness is asserted in the waypoint regression (it does not change census membership). Counts are not a claim of full game-world coverage.

## Verified improvements
- Teuren Vineshade (277042), Alliance barber, 58.9 / 50.2 on 1457. Blizzard confirms the service is staffed in its Forever beta update; the exact current NPC identity and map are independently identified by Warcraft Tavern, Out of Games, and PullCall (not a barber pole or an object).
- Alassin (10056), Alliance stable, 39.3 / 10.1 over stale 35 / 11. Out of Games current record, classic reference and Forever trainer guide corroborate the same area; the correction is about 46 yards using the sampled chart scale. Sole existing row updated, not duplicated.

## Withheld departures
- Actual flight master Vesprystus is already covered at Rut'theran Village on 1438; no 1457 duplicates or invented hopping through the portal. Existing inn, repair, banks, auction, mail, class, profession, stable, pet, weapon, riding, portal, guild and vendor categories were retained. Concrete profession list corroborates Fishing, Cooking, First Aid, Alchemy, Herbalism, Skinning, Leatherworking, Enchanting and Tailoring. No confirmed Darnassus Engineering, Mining or Blacksmithing trainer. Zero entries in the other categories are unverified/unsupported locally, not proof no interaction exists.
- Erion Shadewhisper and Anishar already have labelled usable Classic references; one alternate guide differs by up to 0.9 percentage points and matching database sites can share upstream spawn data. No claim of newly measured positions.
- Lairn (4208) is already present in bank output. Retain existing known bank rather than move him based on player-position-at-interaction versus Classic spawn discrepancy. Existing fallback labels retained for other bankers and auctioneers. Two auctioneers (Cazarez/Silva'las) are not promoted: independent live capture reports not recorded yet.
- Lelanai (4730) has contradictory role evidence: Classic tables mark innkeeper, current typed data verify vendor only. Do not promote, remove, or recommend as verified inn without live bind interaction confirmation.
- No confirmed local transmogrifier, arena, tram/zeppelin office, black market, dedicated guild bank entrance or staffed city expansion role verified from this pass; no alias to another city. Preserved existing records and intentional filters.

## Sources
https://us.forums.blizzard.com/en/wow/t/wow-forever-beta-development-notes-%E2%80%93-updated-november-2/2360696
https://outof.games/realms/forever/npc/277042-teuren-vineshade/
https://pullcall.com/forever/db/npc/277042-teuren-vineshade
https://www.warcrafttavern.com/forever/guides/barbershops/
https://outof.games/realms/forever/npc/10056-alassin/
https://forevermastery.com/en/npcs/category/darnassus
https://www.warcrafttavern.com/forever/guides/class-trainers/
https://wowforeverinfo.com/guides/where-is-it/
https://wowfah.com/guides/wow-forever-auction-house-locations
https://outof.games/realms/forever/npc/4730-lelanai/
https://foreverbase.org/en/db/npc/4730/

# Stormwind Nearby Services coverage, released v1.5.540

A reproducible Nearby census uses the released Lua modules on the Stormwind 1453 city chart. It exercises all 36 service categories and marks Classic references with a tilde. Candidate changes only 2 counts: Barber 0→1, Battlemaster 0→1. The other 34 category rows, including all 24 profession results, are identical. This is not a claim of complete NPC coverage.

## Verified additions

- Jelinek Sharpshear, Alliance <Barber> #277024: 61.4,64.9 on the current Stormwind chart. Blizzard confirms staffed barbers; build 70938 player observation confirms identity, role and Trade District, but has no exact observation coordinate. The current game-data lookup supplies the plotted coordinate; a second publication gives 61.4,64.7, approximately the same storefront. The stored coordinate is not a claim of centimeter-accurate observation.
- James Battlewing, Alliance <Darkspear Islands Battlemaster> #263349: 81.2,38.7 on Stormwind chart. A current player report confirms the NPC and role at rounded 81,39; two map catalogs place him within 0.2 percentage points. No changes to queue behavior and no automated interactions.

## Unchanged and withheld

- All listed core professions (Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Herbalism, Mining, Skinning, First Aid, Cooking, Fishing) currently return rows. Existing 24-row profession census matches published category quantity, not proof of complete or correct microscopic positions. Antonio Bolero #258568 is a recipe vendor in current observed catalog and remains in Vendor; do not trust one trainer index's conflicting Artisan Tailor label. Georgio remains the Tailoring trainer.
- Classic/Warsong NPC Elfarran #14981 appears in current secondary listings at 80.8,39.6, but this patch does not promote it on sources whose spawns may share an older upstream. Other capital battleground contacts require separate player confirmation.
- Candidate does not create a Stormwind Harbor NPC to represent a boat, derive transit coordinates from docks, or assert no local supply category simply because some filters return zero. Existing class duplicate/synthetic rows, vendors with coarse or Classic-reference placement, repair, weapon master, stable and transmog unchanged. Dungeon interiors untested.
- Validation: exact .540 stock fails at missing Jelinek; candidate passes both services through actual Near and Search All, synthetic child→1453 parent fallback, explicit audited pin, opposite-faction exclusion, and preservation of Fishing and Mining. Existing outputs can be diffed directly. No live client verification or deploy.

## Evidence

- https://us.forums.blizzard.com/en/wow/t/wow-forever-beta-development-notes-%E2%80%93-updated-november-2/2360696
- https://zephras.com/forever/enUS/npc/277024/
- https://outof.games/realms/forever/npc/277024-jelinek-sharpshear/
- https://www.wowhead.com/forever/npc=277024/jelinek-sharpshear
- https://outof.games/realms/forever/npc/263349-james-battlewing/
- https://guide.wow4ever.se/en/npc/263349
- https://urgametips.com/wow-forever/zones/stormwind-city/map/?npc=263349
- https://wowforeverinfo.com/guides/where-is-it/
- https://forever-codex.com/map/stormwind-city/
- https://zephras.com/forever/enUS/npc/258568/

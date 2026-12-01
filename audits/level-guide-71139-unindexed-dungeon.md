# 71139 unindexed Dungeon-tag classification

Primary pinned source: Efficient Games WoW: Forever quest cache, build 1.60.1.71139 enUS, CC BY 4.0, 185 caches collected November 25–29. IDs compared to .661's main Level Guide table and replayed on .662. Dungeon tag does not prove required instance membership or the player's eligibility. Separate NativeQuestDetails already covers eight of these eleven IDs after an exact live hold; that fallback is not a searchable cold catalog.

| ID | Exact task | Disposition |
| --- | --- | --- |
| 8951 | Anthion's Parting Words; Wildheart Boots, Kilt, Spaulders to Deliana in Ironforge | Outdoor delivery / gear-exchange chain. Existing native-held fallback; no one dungeon imposed. |
| 9000 | Beaststalker's Cap and Tunic to Deliana in Ironforge | Outdoor gear exchange; existing native-held fallback. |
| 9001 | Magister's Crown and Robes to Deliana in Ironforge | Outdoor gear exchange; existing native-held fallback. |
| 9006 | Helm of Valor and Breastplate of Valor to Deliana in Ironforge | Outdoor gear exchange; no cold guide or dungeon recommendation added. |
| 9008 | Beaststalker's Cap and Tunic to Mokvar in Orgrimmar | Outdoor gear exchange; existing native-held fallback. |
| 9010 | Shadowcraft Cap and Tunic to Mokvar in Orgrimmar | Outdoor gear exchange; existing native-held fallback. |
| 9011 | Coif and Vest of Elements to Mokvar in Orgrimmar | Outdoor gear exchange; no cold guide or dungeon recommendation added. |
| 9012 | Dreadmist Mask and Robe to Mokvar in Orgrimmar | Outdoor gear exchange; existing native-held fallback. |
| 9014 | Magister's Crown and Robes to Mokvar in Orgrimmar | Outdoor gear exchange; existing native-held fallback. |
| 84196 | Beaststalker's Cap and Tunic to Deliana in Ironforge | Outdoor exact variant, not assumed equivalent eligibility to #9000; existing native-held fallback. |
| 84551 | The Light and How To Swing It, exact item #228690 | Dire Maul: 71139 quest #84551 identifies category 2557 and item #228690, independently corroborated by Blizzard's published game data and Forever record. Scope lookup to the native-held quest; do not infer that historical book #18359 for #7501 starts it, a drop rate, or character XP. |

Supplemental sources: Blizzard Game Data API mirror https://legacyofwarcraft.com/db/forever/quests/dire-maul.html and Forever cache quest detail https://www.wowhead.com/forever/ko/quest%3D84551/the-light-and-how-to-swing-it (exact same ID/item and Dire Maul; no XP values imported).

Fail-first UI replay: test-level-guide-dungeon-ready-band.lua, native-held #84551 visible on Dire Maul Browse with optional quest-map getter absent; .662 fails at missing row, candidate shows native objectives and existing validated dungeon chart. Cold no-offer and explicit removal both leave no actionable quest or saved selection, and map pin/tracking untouched. This is one exact held walkthrough fix and ten non-dungeon classifications, not full coverage.

# Curing the Sick: target the sick animal, not the cured credit actor

Baseline staged .661 plus tested water samplers. [Pinned build 1.60.1.71139 exact native quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/quests.enUS.json) identify two independently instructed faction variants. [Exact actor exports](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/creature_details.enUS.json), Efficient Games CC BY 4.0, verify both living sick animals, the cured credit actors, and the living portraits already bundled:

| Quest / objective | Living salve target / display | Cured credit actor |
| --- | --- | --- |
| Alliance #6124 / 383497 | Sickly Deer #12298 / #10091 | Cured Deer #12299 |
| Horde #6129 / 383980 | Sickly Gazelle #12296 / #14951 | Cured Gazelle #12297 |

Both quests require ten salve treatments. The [pinned observed item-use record](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/item_uses.json) additionally confirms all ten Alliance progress events from the same observed contributor using exact supplied salve #15826 on the living deer. There is no corresponding Horde item-use observation in this cache; its exact live target identity comes from its own native instructions, cured credit and exact actor definitions, not an Alliance inference.

Two scoped static data rows; no new portrait assets, route, drops or secure-action changes. HUD fails first on missing #6124 portrait; after patch both variants have the living exact target in heal mode, not a kill macro. Wrong quest or unrelated NPC is rejected and the control disappears after completion. Full HUD 101 PASS groups and QuestMobs passed. No release or live game changes.

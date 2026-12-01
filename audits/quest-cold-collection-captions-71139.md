# Build 71139 objective captions versus exact collection item names

Baseline: exact NQT 1.5.643. [Efficient Games observed WoW: Forever build 1.60.1.71139 quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json), CC BY 4.0, SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47.

In a cold English item cache, exact quest-objective captions can differ from the known item inventory name. Stock Rank Quest recognizes names, links and a limited set of native route record IDs, but not the four verified aliases below. This is particularly visible in Feathers for Binding: the live counter says "Pristine Shriekling Feathers", the verified item name is singular, and stock draws only a plain line instead of the known creature portrait/macro. In A Shred of Hope, two native captions identify different boss names for inventory items with the exact same name and quantity. Their separate item identities must never be inferred from count or list order.

| Quest | Objective | Item | Required | Existing source restored |
| --- | ---: | ---: | ---: | --- |
| A Shred of Hope #4282, General Angerforge | 383461 | 11464 | 1 | General Angerforge #9033 |
| A Shred of Hope #4282, Golem Lord Argelmach | 383462 | 11465 | 1 | Golem Lord Argelmach #8983 |
| Unfrozen Deliveries #93406, Pieces of Missing Mail | 466500 | 258323 | 4 | Ice Thistle Yeti #7458 |
| Feathers for Binding #94486, Pristine Shriekling Feathers | 468817 | 265140 | 20 | Shadowgale Shriekling #256092, display #142400 |

For #94486, the exact 71139 solo/group ledger identifies the scoped corpse actor, quest and item; existing bundled portrait/association reused. Windsor the two exact native aliases and boss-specific quest instructions independently distinguish the items, preserving existing Classic-reference target data, not importing art. Missing Mail already has a scoped observed source in QuestMobData.lua. These findings add no rate, chance, actor or display records.

Audit: 3,875 exact typed item objective records from the snapshot, resident item names where captions were absent, exact native captions when present, including all 72 validated matching corpse events. The shipped .643 resolver matched 3,822 exact item IDs and had seven misses in the known-named-source subset. Candidate resolves the four targeted rows (3,826 exact matches), leaving three generic captions without a qualified import in this tranche: Disturbed Grave, Trouble in the Valley and The Dragon's Journal. No observed wrong item assignments introduced. This is a finite replay of source rows, not a complete WoW quest audit.

Stock actual Rank Quest HUD fails first at #94486 (#265140) with no correct item when names are cold. The candidate actual HUD renders all four corresponding icons and sets each exact creature as macro from a click. Test checks both duplicate Windsor count cases, prefix and suffix native counters, supplied contradictory objective/item/quantity IDs, protected identity, incorrect type, unrelated quest and locale. Full existing Rank Quest fixture (89 PASS groups) plus quest-mobs, both earlier action cohorts, and level-guide loot evidence are green. No live gameplay tested or deployment performed here.

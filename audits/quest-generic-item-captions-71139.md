# Three generic native collection captions restored (Forever 71139)

Baseline: NQT 1.5.644 cumulative. Exact typed objectives from [the build 1.60.1.71139 quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json), CC BY 4.0; SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47.

| Quest | Native caption | Objective / Item / Count | Already bundled actor |
| --- | --- | --- | --- |
| #90702 Disturbed Grave | Object recovered | 472705 / 273642 / 1 | Fleshflay Ravener #249228 |
| #95621 Trouble in the Valley | Learn why the Kul Tirans are here | 471121 / 270151 / 1 | Corporal Adamore #262119 |
| #96772 The Dragon's Journal | Recover the Journal | 475392 / 276890 / 1 | Blazeroar #255702 |

No actor/name/portrait/corpse/rate records imported. The scoped actor links shipped in NQT 1.5.644 already. As a cross-check, [in-game Companion loot](https://thewowdb.com/wow-forever/npc/fleshflay-ravener-249228/) records exact Fleshflay Ravener and item ID; [in-game EG Link loot](https://guide.wow4ever.se/en/items/270151) lists Corporal Adamore for exact Benedict's Orders; [Method's Alcaz Prison run](https://www.method.gg/wow-forever/dungeons/alcaz-prison) lists Zarla's Journal as Blazeroar loot, and the pinned objective ties that journal to exact item 276890. These source pages are corroboration for existing NPC associations, not current drop-rate validation. No blanket match: quest ID and native caption must match and all supplied native IDs/count must agree. Never match generic captions globally or infer item from index/order.

Fail first: extended actual Rank Quest Lua HUD fixture with cold item API and native prefix/suffix counters failed on #90702/273642 using the unchanged 1.5.644 runtime. Candidate displays all three true source portraits/icons and configures the exact macro targets on click. Existing checks test contradictory identities, protected values, wrong quantity, type, locale and quest.

Pinned replay: 3,875 typed item objective records; exact item matches 3,826 to 3,829; known named creature-source misses 3 to 0 with no wrong assignments in that subset. The 46 unmatched objective identities overall are still unproven, not necessarily creature drops or missing rows; this does not imply complete quest/portrait/drop-rate coverage.

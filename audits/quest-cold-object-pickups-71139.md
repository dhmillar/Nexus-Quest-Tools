# Forever 71139 exact cold world-object pickups

Baseline: NQT 1.5.645 cumulative; QuestHUD SHA-256 B292648DE37CE3AE6014D65CDA6D98775FDE591538E23135D15B822B98C35306. [Exact pinned 71139 native objectives](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json) (Efficient Games, CC BY 4.0; quest dump SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47).

| Quest | Native English caption | Objective / inventory item | Already bundled object |
| --- | --- | --- | --- |
| The Broken Construct #93737 | Obtain Crystallized lightning from the Shriekling Cave | 467281 / 260881 | Construct Parts #616468 |
| The Broken Construct #93737 | Obtain Enchanted Gyrozephyr from Windsong Lake | 467282 / 260883 | Construct Parts #616466 |
| A Last Request #93927 | Raani's Favorite Feather | 467962 / 263415 | Raani Windgazer #617675 |

One required for each. Exact IDs/captions connect to existing NQTDB NamedObjectPickups/WitnessedObjectPickups. Do not assume other quest phases share these objects. In particular, do not match the two Construct Parts by name, inventory order, or count. Preserve existing object labels unchanged.

Actual Rank Quest fixture failed on stock 1.5.645 at the missing Crystallized lightning hint, then rendered the three source hints after the patch with cold item APIs. Asserted no combat click or drop-rate output and rejected container ID supplied as item ID and contradictory counts. Full HUD and five adjacent fixtures passed. Finite 71139 item replay 3832/3875 exact (up from 3829); 43 still unresolved, with zero misses or wrong matches among the known creature-source subsets. Do not claim full coverage or live gameplay verification.

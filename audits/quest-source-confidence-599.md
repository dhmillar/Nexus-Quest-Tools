# Quest data reconciliation against the Nov 29 Forever export

The [Nov 29 Efficient Games export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/58ca87ef508e58bdf2b548f69d5609b75dd4bab7/data/wowf/1.60.1.71139), licensed CC BY 4.0, was checked against NQT 1.5.599. These sets describe the files, not the number of playable quests.

| Inventory | Quest IDs |
| --- | ---: |
| Bundled Level Guide catalog | 5,600 |
| Native build 71139 export | 5,065 |
| Present in both | 5,015 |
| Native export only | 50 |
| Bundled catalog only | 585 |

The native-only cohort includes unused templates, class/raid handoffs, and repeatables. Entries need verified access, actor, and phase before being suggested to a player. A missing native export row is not on its own evidence to remove an existing quest. Native quest titles and objectives were compared independently from combat source, display ID, and loot probability.

Rebuilding the dry-run exact corpse-rate pack using the new loot file and 16 older archived builds reproduced the same 17 installed quest/item pairs and 19 exact source entries. No new numerator/denominator met the current display requirements. Do not infer a probability from a mixed corpse pool, multiple drops per corpse, a ground pickup, or omission from a table. No existing drop rate changed in this audit.

Pinned 71139 Git blobs: quests `2c2e277e948b3180c4966884894070dd991dcfe7`, loot `0ffa9bf4ab9cf6c773cc43bf741c5d76771ad516`. Acquisition evidence for Threat from Below (#99049) identifies three ground-object pickups, not three 100% monster drops. The separate same-name quest #99051 is not covered by this change.

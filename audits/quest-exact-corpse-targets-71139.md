# Three verified Forever corpse associations: Chen's Empty Keg and Improved Quality

Baseline: isolated Trevan + Plugger + Natural Materials candidate. Compare the exact typed objective IDs in [Efficient Games' Nov 29 Forever 71139 native quest export](https://github.com/JIVESCORP/eg-link-output-wowf/blob/58ca87ef508e58bdf2b548f69d5609b75dd4bab7/data/wowf/1.60.1.71139/quests.enUS.json) to exact NPC corpse loot windows in [the same pinned build's loot export](https://github.com/JIVESCORP/eg-link-output-wowf/blob/58ca87ef508e58bdf2b548f69d5609b75dd4bab7/data/wowf/1.60.1.71139/loot.json), CC BY 4.0. Loot SHA-256 4C7A25C3ECCC54FF2355D93A966460111F9AD82217C5C7CC8459BAF3C703EE55.

| Quest / native objective / item | Added target | Positive windows / opened, contributor count |
| --- | --- | --- |
| #821 / #381057 / #4894 Plainstrider Kidney | #3244 Greater Plainstrider | 1/3 solo, 1 contributor |
| #7734 / #384157 / #18947 Rage Scar Yeti Hide | #5297 Elder Rage Scar | 7/9 party, 1 contributor |
| #7734 / #384157 / #18947 Rage Scar Yeti Hide | #5299 Ferocious Rage Scar | 1/2 party, 1 contributor |

These observations establish source identity only. Do not promote the three undersampled windows to loot rates, do not pool solo/party, and do not replace other known source targets. The Greater Plainstrider uses already-bundled exact 71139 model #178, also linked to item #4894 in its pinned creature detail. The two yeti use the existing exact-ID and exact-name Classic art fallbacks #3209 and #3208, explicitly not asserted as 71139 model exports; no model is copied, changed or guessed from a neighbor ID. Two exact scoped runtime source records changed; prior mobs, window rates, and maps untouched.

Replayed 113 exact quest/item/NPC/mode matches from this finite pinned dataset using the exact addon resolver, compared to three missing portrait/target associations in the baseline. All 113 match in the candidate. Actual Rank Quest HUD fails first on #821:3244 stock and shows/sets all 3 macros from their icons in candidate, preserving original names/icons. All 94 HUD groups plus QuestMobs passed. No live gameplay or release update.

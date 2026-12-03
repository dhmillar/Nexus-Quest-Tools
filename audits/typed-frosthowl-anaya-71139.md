# Current exact creature and item-objective associations

The [Efficient Games native 71139 archive](https://github.com/JIVESCORP/eg-link-output-wowf/tree/f68c07871e68811867c38b6ba195b0f87cf7577d/data/wowf/1.60.1.71139) was pinned by commit and verified against its loot, quests, and creature blob IDs. In the exact join, 197 unique quest/item/creature/model associations had a positive typed loot record, matching authored item objective, and matching creature quest-item field; the bundled runtime differed for two. This sample does not establish overall coverage.

- Frosthowl #98326, objective #477401, Sack of Fish #280426: the native quest explicitly names Frosthowl. The typed party corpse and creature details independently identify #271587, display #6767. Preserve the ordinary Fish loot separately.
- For Love Eternal #963, objective #380826, Anaya's Pendant #5382: the native quest names Anaya Dawnrunner. The exact typed solo corpse and creature details confirm #3667, display #1937. The selected mob identity is unchanged; fill in its missing portrait.

Only the source identity and art are used. There is no inferred drop percentage, route, spawn coordinate, or sample aggregation.

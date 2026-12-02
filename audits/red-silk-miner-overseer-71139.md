# Rank Quest source proof: Red Silk Bandanas

## Current evidence

NQT 1.5.818 (quest/runtime inputs unchanged in .819 integration), WoW Forever 1.60.1.71139. Rank Quest quest 214, objective 380017, item 915, required count 10. The pinned Efficient Games capture (CC BY 4.0) reports Red Silk Bandana as a quest item in NPC 598 (Defias Miner) and 634 (Defias Overseer) loot. Separately the authenticated client-cache creature details identify the same item on each of those exact NPCs and the already-bundled displays 308 and 2316; the data publisher also presents the mobs as Deadmines sources. The exact quest-cache objective identifies item 915 (not unrelated similarly named bandanas). No observation ratio is used as a drop rate.

- [Efficient Games: Red Silk Bandana 915](https://efficient.games/wowf/items/id915)
- [Efficient Games: Defias Overseer 634](https://efficient.games/wowf/npcs/id634)
- Nov 29-30 loot snapshot SHA256: 31D00E2C36B807D44D6D4EB3235B457C98BC4C17D59DFD8857267262106824C0
- 71139 creature-details snapshot SHA256: 1FB14D1CED1351C972456C351C1F7E51FEF7C02F2CEB2C3305AD4C73DAE56E35
- 71139 quests snapshot SHA256: E503292321D6ED11D33633C496EF786DC09D890D9F8D93FF51A44126AC780C8E

## Runtime replay

The baseline search displayed the five already verified source actors but omitted both Miner and Overseer. In the candidate, the exact Rank Quest held-item row presents both new portraits, with actual clicks setting the expected Auto Macro target. Existing five valid sources, solo/party rates, outside-actor refusals, dropdown click handling and other item rejection are unchanged. This is two new source links for one exact quest objective, not an added route or independent probability study. No live interaction or install.

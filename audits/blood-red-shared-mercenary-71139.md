# Blood Red Bandanas: same-name Alcaz sources (1.60.1.71139)

- Sealed NQT baseline 1.5.820; quest #96334, item objective #472865, item #274028, count 8.
- Efficient Games build-matched client-cache records for #255276 and #271780 both name Defias Mercenary, list #274028 in questItems, and include both displays 2314 and 2315. The existing shipped records both select 2314. The independent capture keys npc:255276|group and npc:271780|group both record observed quest loot #274028. Observations prove presence, not a rate.
- [Efficient Games: item #274028](https://efficient.games/wowf/items/id274028), [actor #255276](https://efficient.games/wowf/npcs/id255276), [actor #271780](https://efficient.games/wowf/npcs/id271780). Pinned snapshot format, CC BY 4.0, from nqt-eg-71139-nov30:
  - loot.json: 31D00E2C36B807D44D6D4EB3235B457C98BC4C17D59DFD8857267262106824C0
  - creature_details.enUS.json: 1FB14D1CED1351C972456C351C1F7E51FEF7C02F2CEB2C3305AD4C73DAE56E35
  - quests.enUS.json: E503292321D6ED11D33633C496EF786DC09D890D9F8D93FF51A44126AC780C8E

One scoped supplemental row lets the existing Rank Quest source resolver produce one name and one shared portrait, not a spurious unique actor ID. Focused real resolver fixture was red on sealed 1.5.820 and green after the patch. Five other already visible Alcaz source names and unrelated objectives remain unchanged. No new drop rate, route, or live display test.

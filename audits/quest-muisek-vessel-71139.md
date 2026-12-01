# Rank Quest: show documented Muisek Vessel workflow

Based on cumulative Zorbin and Frayfeather candidates. The [Forever 71139 native quests](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/quests.enUS.json) explicitly require killing each target before using the supplied vessel on it. The [pinned same-build item-use archive](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/item_uses.json), Efficient Games CC BY 4.0, records exact spell use and actual quest progression:

| Quest / objective / result | Supplied vessel / spell | Verified progress |
| --- | --- | --- |
| Testing the Vessel 3123 / 381982 / 9594 | 9618 / 11886 | 10 uses advanced the result: 1 on #2928, 9 on #2929 |
| Hippogryph Muisek 3124 / 381834 / 9595 | 9619 / 11887 | 10 progress uses: 6 #5300, 4 #5304 |
| Faerie Dragon Muisek 3125 / 382211 / 9596 | 9620 / 11888 | 8 progress uses on #5278; other recognized actors derive from the unchanged native quest instructions |

These are item-use progress observations from one contributor per quest, not drop-rate samples. Do not infer probabilities, import coordinates, replace target data, or attach instructions to the sibling vessel-return item. The production HUD capture branch now consumes the exact scoped preparation hint. Stock cumulative HUD fails first at #3123; patched actual HUD shows each instruction with live combat portrait click preserved and no percentage. Finishing the objective hides the hint; unsupported locale and sibling item have no hint. All 97 HUD groups green. No publication.
Pinned item-use SHA-256: D4A711FA73C72642F79AFE8266C83D15C02F9A17C9E886D69D3FE74D67859117.

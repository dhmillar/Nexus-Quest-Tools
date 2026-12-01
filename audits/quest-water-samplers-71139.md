# Rank Quest: three exact water sampling actions

Baseline staged 1.5.661 with the Wounded Soldier patch. [Build 71139 native quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/quests.enUS.json) and [live item-use progress](https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139/item_uses.json), Efficient Games CC BY 4.0.

| Quest and exact objective | Result | Supplied tool / spell | Action confirmed by native instructions |
| --- | --- | --- | --- |
| Mirror Lake #1861 / #381655 | #7206 | #7207 / #8919 | Fill flask at the base of the Mirror Lake waterfall |
| The Principal Source #6122 / #383464 | #15845 | #15844 / #19564 | Fill sampler by the Cliffspring Falls cave mouth |
| Something's in the Water #96084 / #472121 | #281228 | #281229 / #1310594 | Fill the phial at pools north of Farholde Keep |

Each action has one matching positive observed native use in the same build. These are one-off uses, not mob drops or rates. The distinct same-name Horde quest #6127 is not included in this direct observation cohort; it must not inherit the Alliance hint. No route, activation method, or coordinates were changed. Existing exact-workflow guard rejects a contradictory item/objective/count and stops displaying when objective completes. Stock actual HUD fails on #1861, postpatch renders all three with no false macro or rate. 100 HUD PASS groups and QuestMobs green; no live gameplay or publication.

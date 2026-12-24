# Nexus Quest Tools 1.5.2328

## Top 10 Zones: accurate solo XP comparison

- Current Forever build 71619 now excludes verified group-tagged, unconfirmed catalogue quests from the Solo Top 10 XP comparison. 132 exact current quest definitions were matched to publisher records. The player can still inspect those quests in the zone preview, where they are marked "Recorded group quest, excluded from Solo" and "NOT COUNTED". Their underlying rewards and offer status remain unchanged.
- In the actual offline Level 20 Alliance fixture, Redridge's solo catalogue subtotal dropped from 14,015 to 8,815 XP because two group-tagged quests (2,650 and 2,550 XP) were no longer counted. Duskwood dropped from 14,340 to 10,690 XP. Darkshore's 12,900 XP remained unchanged and correctly rose to the first position in that scenario.
- Switching the actual party selector to two players restores the applicable recorded comparison totals; switching back to Solo removes group-tagged references again. Confirmed group offers retain the existing independent party compatibility behavior. No changes to native acceptance eligibility, Journey routing, or reward values.

## Level Guide: specific scripted objective instructions

- Battle Recall: the current held quest and exact native event row now explain to use the Embroidered Scabbard at the Elderwild overlook and listen to the war veteran, instead of showing only the generic event caption.
- A Thorny Solution: the guide and selected detail now identify the next unfinished seed location at the loyalist druid camp (inn, storage tower, or roadside trees). Finishing one event advances the instruction to the next verified unfinished row.
- Memory Mist: selected quest details now explain to use the Enchanted Branch on wisps under Nordrassil's root canopy, show native progress, and advise obtaining the branch if the item's native requirement is incomplete. Finished or contradictory rows do not become new instructions.
- These directions require exact current quest/owner/map/title, original authored objective identities and a complete compatible native progress vector. No new coordinates, markers, or readiness/credit assumptions are created. Older and unsupported builds retain their existing behavior.

## Verification
- 3,452 offline assertions: 2,809 actual ranking/party-selector/zone-preview and exhaustive current group identity checks; 16 confirmed group offer parity checks; 282 scripted objective native progress, actual Guide and Browse UI, completion and legacy controls; 345 packaged routing checks.
- All 136 Lua 5.1 modules parsed; deterministic 161-file archive and reversible three-file patch. No actual WoW client or SavedVariables access.

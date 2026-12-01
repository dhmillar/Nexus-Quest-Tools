# WoW: Forever 71139 action-credit cohort

Baseline: exact Nexus Quest Tools 1.5.641, f0d7bf893814fa9dfda357c2cf2a1ee86a87a6d1. Evidence: [Efficient Games build-pinned observed client quest cache](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json), CC BY 4.0, raw SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47. Combined exact quest ID, objective ID, credit entity ID, caption, and native quest instructions; no inference from similarly named creatures, adjacent maps, or Classic. Select a narrow exploration/item-use cohort where the instructions specifically say what advances the noncombat counter. Different stages with the same title remain independent.

| Quest | Objective | Credit | Evidence from the instructions |
| --- | ---: | ---: | --- |
| Finding the Source #974 | 380862 | 10541 | Check hot spots with the thermometer until the hottest is found. |
| Meet at the Grave #3912 | 477491 | 271897 | Use the Videre Elixir in the graveyard. |
| Destruction in Deadmines #92753 | 465741 | 253370 | Plant the explosives near the hidden forge. |
| Destruction in Deadmines #92819 | 474501 | 266995 | Use the detonator in this separate follow-up. |
| Dutiful Steps #92872 | 476295 | 269668 | Cast the pouch of tomb dust into the sea behind Stromgarde. |
| Test Your Theory #93045 | 465999 | 253754 | Use the draenethyst staff to dispel the skull's curse. |
| Khan Jehn #93196 | 466302 | 254362 | Perform a resurrection ritual at the camp. |
| Contents Under Pressure #93383 | 466461 | 254777 | Wait until the survival pack can be safely opened. |
| Arch Absolution #96302 | 472782 | 264528 | Use Marn's incense to perform a warding ritual; existing held-item route witness unchanged. |
| A Fitting End #96435 | 474262 | 266513 | Throw bones onto the pile near the slime pools. |
| Sacred Refreshment #96979 | 474629 | 267213 | Refill the gourd at the waterfall, separate from the item counter. |
| Traditions of the Bluff #97485 | 476016 | 269255 | Spread combined incense at Hunter's Rise, separate from obtaining ingredients. |
| A Void Path #98252 | 477150 | 271182 | Guide the Eye of Kilrogg to the road. |

All 261 real labeled monster-shaped records in the pinned input were replayed with the production resolvers. Count *existing* exact scripted credits and explicit action-target choices separately from direct macros and interaction NPCs. Before / after: macro targets 122 / 122 (116 / 116 with a portrait), NPC interactions 67 / 67, scripted actions 17 / 30, explicit action-target choice 1 / 1, unclassified 54 / 41. These counts describe a labeled sample, not all live game objectives. The separate synthetic catalog audit ran on 5,600 quests, 1,021 nominal monster pairs, and 4,449 distinct item pairs. Named kill pairs fell from 899 to 898 and corresponding portrait pairs from 892 to 891 solely because #974's thermometer hot-spot credit was not a valid hostile target; collection counts 1,508 with a name and 1,494 with a portrait were unchanged. Reviewing the seven known-name/no-art nominal actors against the exact 71139 creature detail cache found no display witness for those GUIDs; did not substitute art.

Stock .641 fails the new real Level Guide fixture at #974 (cold row classified as kill). Candidate passes all 13 cold caption/kind, native held 0/1 to 1/1, title-localization, conflicting/protected identity, and co-occurring item tests. Existing multi-scripted, noncombat, Lorthuna, Curing, QuestMobs, Arch Absolution routing (18 cases), and guide drop-evidence fixtures also passed. No quest objective count, real kill pace, routing coordinates, probability, or portrait records changed. No live-client verification or release by this lane.

Next: the remaining exact cohort includes eight Eastern Plaguelands tower counters, four Alterac Valley captures, six Darkspear PvP win variants, and mixed world-object versus hostile encounter counters. Do not make all "destroy" captions noncombat: the actual object/hostility semantics must decide. Verify PvP/BG filtering separately before treating those counts as leveling recommendations.

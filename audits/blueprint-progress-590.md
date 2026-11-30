# Route and quest coverage checkpoint, November 30, 2026

This extends the [baseline route audit](blueprint-progress-568.md). The numbers below count specific replay inputs, not quests completed live, unique destinations for every quest, or overall world coverage. Some replay inputs use the same waypoint in opposite directions, from different starting points, or as different factions. Minimap and world map were checked independently in the applicable fixtures but are not counted as two separate routes.

| Release | Independent pin endpoint pairs | Previously blank pin cases now routed | Previously blank quest-route cases now routed |
| --- | ---: | ---: | --- |
| 1.5.586 | 14, Badlands | 56 | 9 for More Wastewander Justice |
| 1.5.587 | 11, Burning Steppes | 44 | 6 for The Chill of Death |
| 1.5.588 | 15, Hinterlands and Durotar | 60 | 9 for Unfriendly Competition; 20 for A Blast Ye Scurvy Dogs! |
| 1.5.589 | 4, Westfall | 16 | 8 for Wayward Weapons |
| 1.5.590 | 4, western Arathi | 16 | 8 for Prowlers of the Barrens |
| **Total for these five releases** | **48** | **192** | **60** |

The scoped pin cases retain their exact selected coordinates and the original floor, build, hostile-faction, and ownership checks. Quest cases retain existing pins and require the corresponding live quest phase or locally verified objective; route search-only and display-only results were not counted as successful walking paths. Candidate changes did not admit arbitrary neighbors or unlock whole maps.

### Relevant regressions

- Orb of Soran'ruk now points to the unfinished dungeon step and shows that dungeon's actual objective when Journey or Browse opens it. The joint award does not count twice, and completing both fragments does not make the quest natively ready before the game says so.
- Ready hand-ins use independently verified recipients in Best Areas. Rhapsody's Tale appears once in Stormwind before and during travel; it stays under the Hinterlands in Browse. A previous Water Pouch Bounty turn-in cannot hide a newly accepted repeat, but the repeat does not add XP.
- Town-service work added specific missing or misclassified NPCs rather than assigning unverified professions or pins. Drop-source changes distinguish exact objectives and provide the verified static portrait where available. A searchable body or a tool-use objective does not become a generic kill target. No percentages were inferred from a mixed sample.

### Still unverified

- The reproducible Tanaris to Un'Goro disconnected corridor needs an independently verified traversable connection. Twenty baseline replay variants shared the same disconnected family, not twenty independent terrain holes. Do not treat a straight line, a nominal road, or a cave or water projection as a verified walk.
- Unsupported stacked surfaces need valid destination and approach evidence independently. This includes the reported Tanaris cave, multilayer Gretchen-ready hand-ins, and the Kzan Thornslash Den endpoint; verified outbound legs do not prove those return paths.
- Repeatable states, faction, eligibility, loot source, actual model, and eligible drop counts remain separate evidence fields. A confirmed actor does not establish a rate; a generic icon is not confirmation of a specific model.

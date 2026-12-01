# Named dungeon membership: Gnomeregan #2952

Pinned Efficient Games Forever 1.60.1.71139 enUS export exact row #2952: Dungeon tag 81, quest area 133, level 30, minimum 25, two cache sources, exact title “The Sparklematic 5200!”. An objective-less reward step, separate from #2951's grime/three-silver input step and #2953's repeatable input step. The existing attributed ForeverTurnInAreaReferences exact #2952 names the machine in Gnomeregan (wiki revision 5720294); the current Forever quest record corroborates the reward interaction: https://foreverdb.net/fr/quest/2952-the-sparklematic-5200 .

- Promoted exact #2952 to Gnomeregan named membership. A current native ready quest can show the documented same-instance object and dungeon name, without a pin, GPS claim, or inferred player eligibility.
- #2953 is corroborated as repeatable Gnomeregan machine work but left outside this delta pending isolation of repeatability and reward/rank behavior; ForeverDB observations include zero XP, not a basis for adding XP.
- #2947 retained pending exact outdoor recipient validation; do not assign from the zone-area field alone.
- #1442 needs mixed Ashenvale approach/Blackfathom objective treatment, not a forced interior wayfinding instruction. Current Forever records confirm the outdoor Darkshore pickup/recipient; alternative pre-instance mobs are documented.
- #3380 is explicitly a Tanaris NPC travel step despite its title and dungeon tag, not Sunken Temple interior.

Reproducer: test-level-guide-dungeon-ready-band.lua, actual Dungeons Browse. In .664 an exact live held #2952 is missing when native optional quest map is nil. Post-change row shows named verified machine on native-ready and disappears at turn-in; no cold offer, point or navigation mutation asserted. Broader evidence supports only this exact case.

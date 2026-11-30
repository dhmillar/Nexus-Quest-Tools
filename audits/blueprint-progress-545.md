# Blueprint progress: 1.5.545

## Data verified against 1.5.544
- Reviewed 502 historical missing-art links covering 143 actors against pinned Forever creature profiles. Of the 13 with matching profiles, three were already covered, seven belong to a separate PvP pass, and one was held for lack of a verified display variant. The two remaining normal collection sources now have native portraits.
- Quest 8950, item 22224: Eldreth Sorcerer (NPC 11470, display 11205). Quest 8994, item 22138: Scarshield Spellbinder (NPC 9098, display 9618). The existing target names/IDs and item sources remain unchanged. No drop rate was inferred.
- Verified through the actual portrait resolver with Questie absent; wrong actor IDs are rejected. The pinned current-build attribution is in the data file.

## Route, Level Guide, and service fixes
- Silverpine Arugal's Folly (423): 18 runtime quest legs checked. A controlled native-pin replay demonstrated a stale 3157 objective pin could still win after 3157 was complete. Only an exact Horde position match and live typed item IDs, counts, and opposite completion states suppress it. Both map renderers route to the remaining 3156 source. Walk 909.26 to stale point becomes 795.32 yards to remaining item in this replay; valid native/fallback and 901.30-yard turn-in cases remain. The metadata/bearing path uses a verified remaining-source point and cannot restore the stale pin.
- This does not assume the game always emits explicit item IDs, or that every nearby ping represents the same objective.
- Level Guide Browse keeps the selected area/quest across temporary filters and party-pace changes, with no hidden marker/action and no resurrection on completion or genuinely new selection. Reproduced on the verified 1469 quest with updated live map/objective data.
- Added Master Mycologist Shurome to Felwood's local and global Alchemy trainer search for both factions. See the separate service evidence; existing Hinterlands entries were checked, not duplicated.

## Feralas trophy loot
- Reviewed 70 typed non-starter item objective rows across Feralas and Hinterlands. Verified two missing Feralas targeted trophy sources and portraits: 92858 / 254692 / NPC 222233 / display 11558, and 97378 / 277972 / NPC 269057 / display 145741.
- Source flags and sample denominators do not establish drop probability for eligible players. No rate was invented. The standalone fixture passes with no Questie and rejects wrong identities.

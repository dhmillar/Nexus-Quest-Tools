# Level Guide evidence audit: Dec 1

Scope: WoW: Forever 1.60.1.71139, Efficient Games enUS client-cache export (CC BY 4.0), 185 caches collected November 25–29. Export SHA-256: `06B9B9D0FF1EFE7975ED6B042ECAB532E9281295ED17325EC0D8FC199B59E93F`. Compared exact quest IDs with the 1.5.661 guide. Static records are not the player's current quest log.

| Audit | Result | What it establishes |
| --- | --- | --- |
| Catalog join | 5,015 of 5,065 observed IDs indexed. | Fifty observed IDs need classification. This set includes internal, event, item-start or variant records; it does not count all obtainable quests. |
| Dungeon tags | 547 observed; 363 have a named dungeon mapping, 173 indexed without one, 11 unindexed. | Membership needs a verified dungeon instance, actor, or objective. A dungeon tag by itself does not prove an instance or player eligibility. |
| Chain pointers | 1,130 of 1,738 native pointers matched the advisory index; 8 configured hard prerequisites. | A next-quest pointer is not a hard requirement. The verified Redridge-to-Westfall prerequisite and Shoni's advisory breadcrumb are handled differently. |
| Quest rewards | Native coefficients available; 81 measured guide reward records. | Coefficients do not provide current-character XP. Only validated rewards at the appropriate level belong in projected XP and levels earned. |

## Next verification

1. Verify character-specific available, held and turned-in quest states when entering a zone, immediately after accepting a quest, and at turn-in. Distinguish an empty or late client response from verified absence.
2. Audit the 11 unindexed dungeon-tagged rows first, then review indexed rows without named instances. Preserve valid outdoor follow-ups and do not infer dungeon membership from name or tag.
3. Recheck current-level XP and thresholds against exact actual rewards before claiming a level gain. Keep unknown rewards out of totals instead of converting them to zero.
4. Verify hard eligibility from a real blocked/allowed pair. Do not silently promote all advisory relationships.

This audit adds no speculative XP, quest eligibility, or route. Refer to the [route triage](route-replay-triage-dec01.md) separately for physical path evidence.


### December 4 observed-level XP

Added 302 observed turn-in samples from the same native 71139 dataset. They refine only estimates at the observed character level. Leave the earlier 81 calibration rewards and curve unchanged; no cross-level reuse of these new samples, no estimates at cap or for a known XP-less quest, and live XP always wins. Nine unavailable/zero-tagged and one unindexed row excluded. Mid-level Riverglades actual UI replay: Twilight Charms estimates 2935 instead of a generic 2800 at 37, still 2800 at 38, live 4200 shown separately as verified; grey/completed work is not ranked. One observation is not a guarantee for a different character. Attribution: Efficient Games, CC BY 4.0.

### Endgame walkthroughs

Added 38 outdoor/endgame entries across Eastern Plaguelands, Winterspring, and Moonbrook and 33 actual dungeon rows for Stratholme, Dire Maul, and Scholomance. Exact native build 71139 objective and item wording; verified held rows, live progress replacing the starter text, ready/completed withdrawal, accepted quest identity, and read-only map behavior. Fragments of the Past #5247 stays in Dire Maul with the exact three reagents. No floor route was inferred from a dungeon name or quest description.

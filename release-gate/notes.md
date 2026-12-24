# Nexus Quest Tools 1.5.2327

## Quest Search: distinguish faction branches and find related dungeon quests

- Current WoW Forever build 71619 now displays Alliance or Horde beside 17 pairs of same-name quests when an exact title search yields the two source-matched catalogue records. The label keeps the original quest ID and category, and both rows remain visible and selectable. Examples include Stinky's Escape, Cleansing Felwood, The Western Post, The Coldbringer's Eye, and Krol'dok No More! There is no change to the character's actual acceptance eligibility, and no inferred faction for ambiguous or partial searches.
- Restored the associated dungeon category for 11 exact current records that previously appeared under Unsorted: six Gnomeregan quests, two Krol'dok Stronghold quests, Lore for a Price (Uldaman), Lost Relic Carry (Excavation Site: Wetlands), and Bad News for Folkar (Alcaz Prison). The records now appear under their matching Search filter, while the global directory retains exactly the same quest IDs and count.
- These are confirmed authored category associations, not in-instance objective or giver locations. Existing verified giver information, actual dungeon membership, plan admission, XP and navigation are unchanged. Related contacts may be outdoors. Current source title, level, AreaID, race/class and complete typed objective requirements must agree; contradictory, unsupported, or already-classified rows retain the existing behavior.
- Blackrock Mountain's two multi-instance records remain Unsorted; an existing Undercity association remains intact. Earlier client builds preserve their separate verified behavior.

## Verification
- 942 offline checks: 323 actual faction query/UI checks, 18 actual Horde viewer checks, 256 category/filter/guard checks, 345 packaged routing assertions. Verified direct publisher quest identities/AreaTable category matches, actual mock Quest Search results and clicks for both factions, current/legacy and contradictory-record guards, exact unchanged directory counts, and the packaged routing acceptance test.
- All 136 Lua 5.1 modules parsed; deterministic 161-file archive and reversible two-file patch. No actual game client or SavedVariables access.

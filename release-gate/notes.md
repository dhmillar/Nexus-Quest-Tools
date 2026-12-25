# Nexus Quest Tools 1.5.2352 — WoW Forever

## Auto Macro and nameplates
- Restored the four missing targeting settings and all eight native raid marker choices on the Auto Macro tab. Keep only the Place Target Macro action, which places the existing Auto Track character macro. Existing macros and bindings are preserved.
- Added Corpse Loot Icons (Nameplates, on by default): dead creature health artwork is replaced by a larger native loot icon (42 px, 24–64 adjustable) where native public loot status and editable nameplates permit. The marker disappears after looting; living mobs and raid markers are untouched.

## Level Guide
- Calculate a travel-adjusted XP/hour ranking using ordinary live chart transforms, current player position and recorded eligible quest starters, separate from the raw quest payout and time totals. The next-level comparison includes the one-time approach cost. Transfers without a dependable approach estimate stay clearly labeled instead of being assumed free.
- Correct Alliance and Horde Onyxia attunement branches, optional Gnomeregan referrals, Krol'dok follow-ups, and faction-specific Shen'dar progression. Include only the accessible Zephras starter cohort, respecting character-specific access evidence, without assuming account ownership.
- Continue to account for eligible regular and dungeon quests, future/deferred work, exact faction and prerequisite rules, inventory and travel time. Estimates do not grant an offer or route.

## Verification
- 173 add-on files; all 145 Lua 5.1 modules compile. Deterministic ZIP and reversible source patch verified.
- 117,377 retained + 9,673 focused + 31,928 extended offline assertions; direct feature and actual UI regression tests passed. 18 full-catalog profiles preserve 43,603 quest-payout instances and raw quest/prerequisite effort across the travel-ranking change; all six Skyborne examples recommend their current starter island instead of a remote mainland.
- No actual game client or SavedVariables accessed. Native accessibility and loot behavior still require the player's own live test.

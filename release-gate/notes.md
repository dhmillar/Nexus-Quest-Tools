# Nexus Quest Tools 1.5.2375 — WoW Forever

## Level Guide
- Improved class eligibility, faction-aware quest chains and story-zone attribution. Fixed cross-region referrals, misleading current XP estimates and paid chain/item progression.
- 25 character profiles compared; 274 incorrect class entries removed, 114 story/referral entries placed in their correct zones, 46 incorrect current-XP entries removed.

## Routing and travel
- Preserved pending walking paths and exact quest/marker ownership when native map coordinates briefly disappear.
- Improved lift, portal and flight landing recovery. Stale or conflicting destinations do not advance an unrelated route; valid projection resumes the route.

## Character, bags and UI
- Hardened player and pet XP updates, character-stat observer recovery, smart buffs, nearby services and the action-bar rank-up confirmation. Existing spell updates still require the user's own confirmation.
- Improved friendly nameplates so temporarily refused native artwork can recover without repeatedly creating new frames. Native art remains visible if the replacement cannot be drawn.
- Gatherer markers retain the solid marker when an optional glow update is refused and recover the effect through existing updates.
- Shatterspear Trolls no longer display a modeled positive XP award; actual observed native XP remains authoritative.
- Quest-item tooltips recognize four additional useful reward items and three exact replaceable lore copies, with conservative keep advice when evidence is missing. No automatic item deletion.

## Offline verification
- 14 functional modules updated; 419 package files and all 374 Lua 5.1 modules checked.
- 25 Guide profiles, 27 routing scenarios, 38 general scenarios, 8 Gatherer scenarios, and a 140-player native-mock nameplate stress test. 14,000 health events without new nameplate art allocation.
- Fresh integrated offline tests on reconstructed source; actual game client not accessed.

# Nexus Quest Tools 1.5.2357 — WoW Forever

## Nexus Quest class quests
- Add Class Quests as a dedicated filter under the existing Zones menu.
- Keep active and ready-to-turn-in class quests visible in a fixed section throughout the ordinary zone, dungeon, item and search views. Preserve explicit tracking order without duplicating quests.
- Class-only view stays selected when changing zones and omits unrelated quest rows. Identify class quests using the client class tag/type, exact localized class log header, and existing source-backed exact class quest identities.
- No extra watch, target, route, or quest interaction automation.

## Verification
- 173 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact patch.
- 177,705 offline assertions including all nine class lanes, actual HUD scope selection, no duplicates, zone changes and removal. No actual WoW client or SavedVariables accessed; live confirmation remains with the player.

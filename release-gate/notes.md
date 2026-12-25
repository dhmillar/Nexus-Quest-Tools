# Nexus Quest Tools 1.5.2356 — WoW Forever

## Corpse loot nameplates
- Fix dead mob health bars briefly flashing when a native or supported third-party renderer repaints them before the next refresh.
- Keep only positively identified corpse health artwork hidden while preserving the larger loot icon. Restore current renderer appearance safely when a nameplate is reused or no longer eligible.
- Reduce repeated broad rescans on ordinary corpse events; avoid protected or forbidden frames and preserve standard player interactions.

## Verification
- 173 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact patch.
- 175,109 offline assertions including redraw/reuse, native/Plater artwork, and crowded event regression. No actual WoW client or SavedVariables accessed; live confirmation remains with the player.

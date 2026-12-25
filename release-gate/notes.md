# Nexus Quest Tools 1.5.2361 — WoW Forever

## Corpse nameplates
- Hide the native dedicated cast-bar artwork on confirmed dead creatures, so the native interrupt animation cannot reappear under the loot icon.
- Suppress the exact Plater primary and optional secondary cast displays on death, including late Show/SetShown and spell-event refreshes. Live interrupts and subsequent real casts on reused nameplates remain intact.
- Only positively-owned, unprotected visual parts are affected; no targeting, looting, stock unit-frame visibility changes, protected access or secret data.

## Gatherer
- Replace the arrow, circle, and triangle with crisp original 512px shape tiles in 1024px transparent RGBA atlases. Distinct core, highlight and soft additive glow preserve legibility across terrain.
- All three selectable markers now glow and subtly pulse. Existing size, color, offset and bouncing-arrow controls are kept; the settings preview shares the same rendering.
- Three reusable texture regions per marker replace dozens of line regions. Profession detection and native node visibility remain unchanged.

## Verification
- 176 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact binary patch.
- 199,268 offline checks. Actual corpse renderer and Gatherer entry points, 18 full-catalog profiles, prior feature regressions. No actual WoW client or SavedVariables accessed.

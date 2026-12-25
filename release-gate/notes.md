# Nexus Quest Tools 1.5.2355 — WoW Forever

## Auto and manual quest routing
- Fix a shared current mainland route failure where small timing differences between native map and body position readings could leave the destination and distance visible while suppressing a valid walking path.
- Permit only positively round-tripping native readings in the same independently recorded ordinary dry graph cell, with a strict two-yard limit. Preserve all real terrain, floor, faction, swimming, and disconnected-route checks. Do not fabricate a straight-line walk.
- Make /at gps correctly describe the current 71619 build when its verified walking path is unavailable.

## Verification
- 173 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact patch.
- 172,932 offline assertions, including actual packaged current Mulgore dry graph and minimap red/green reproduction for selected and automatic source. No actual WoW client or SavedVariables accessed; player verification of the exact reported live occurrence remains needed.

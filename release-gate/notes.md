# Nexus Quest Tools 1.5.2354 — WoW Forever

## Quest markers
- Extended duplicate secondary quest-cursor suppression to positively identified native quest game objects, not just NPCs.
- Reconcile item/quest changes and one coalesced delayed stock repaint. Retain primary quest-status artwork, ordinary loot/gathering icons and protected frames. No new CVar changes.

## Tracked quest routes
- Preserve the user's explicitly selected native quest watch when the final objective is looted/completed with Auto Focus disabled, so the route advances to the real turn-in rather than disappearing.
- Existing auto-focus and manually tracked waypoint ownership preserved. No invented endpoints; other unidentified live routing failures remain subject to further diagnosis.

## Verification
- 173 addon paths, 145 Lua 5.1 modules compile, deterministic archive and reversible patch.
- 189,846 offline assertions, including two exact baseline-red/candidate-green reproductions. Retained route, quest tracking, vendor crowd, Nearby Services and Level Guide suites. No WoW client or SavedVariables accessed; player live verification remains needed.

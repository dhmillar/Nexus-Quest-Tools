# Nexus Quest Tools 1.5.2353 — WoW Forever

## Nearby Services
- Added a top search field for service category, NPC name, and trainer specialty. Instant case-insensitive filtering across existing nearby services, nearest-first matching and duplicate suppression. Clear or Escape restores the list.
- Search All can filter category choices and its chosen results without scanning every global category. Minimize hides the field; expand restores it. Existing manual-click navigation and waypoint ownership are unchanged.

## Level Guide
- Added exact faction and chain evidence for 60 quest identities, including 27 Horde stages in Silverpine, Azshara and Eastern Plaguelands. Corrected fork prerequisites, supplied-item handoff timing, and excluded uncertain group/patrol/transfer effort from solo-rate estimates.
- Expanded faction rules for Winterspring, Feralas, Barrens, Stranglethorn, Alterac, Hinterlands, Westfall, and the Skeleton Key branch. Across 18 simulated real-catalog profiles, 252 opposing-faction payout entries were removed compared with 1.5.2352.

## Verification
- 173 addon files; 145 Lua 5.1 modules compile. Reversible source patch; deterministic archive.
- 189,288 offline assertions including 48 service suites and real panel interaction fixture, plus the prior guide, route, corpse, and Auto Macro regression checks. The historical unreadable-waypoint fixture has the same unrelated failure against the prior source; its UI portion passed.
- No actual WoW client or SavedVariables accessed. Player live testing remains necessary.

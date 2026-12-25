# Nexus Quest Tools 1.5.2368 — WoW Forever

## Walking route stability and nearest-quest Auto Track
- Keep an already solved, current walking path as the player advances on its certified terrain edges. Trim the traveled prefix, including fractional positions inside an edge, from the current player location on both maps. Remaining walking distance shortens without restarting the solver at every cell boundary.
- Replan on real departure from the valid route, exact owner, target, world, floor or relevant source changes; never preserve contradictory or stale geometry. Temporary native objective-data interruptions no longer substitute a historical marker or misleading straight-line bearing. A verified private route can resume after the exact current native target becomes readable; unknown destinations remain unavailable.
- Auto Track picks the nearest eligible quest using comparable distance evidence, with deterministic tie behavior and a narrow stability margin. Materially closer objectives and completed/ineligible quests can switch; small distance jitter or transient provider gaps cannot bounce between targets. Manual tracking, native map pins and external ownership remain protected.
- Removed cross-quest alternate path selection from the auto route owner. Stable explicit direction-only information remains separate from certified walking routes. No automated movement or protected game actions.
- Tested actual native quest/manual/automatic tracking and 84 whole/fractional movements on a current real packed graph, both rendered maps, transient/native ownership/floor/target negatives and real transit/bridge/cave fixtures.

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

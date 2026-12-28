# Nexus Quest Tools 1.5.2429 (Forever)

## Routing continuity
- Verify that replacement minimap strokes are actually shown before retiring previous valid geometry. An unsuccessful replacement on the same certified camera and position no longer consumes a good frame.
- Recheck a temporarily unavailable minimap projection on the next normal minimap update rather than leaving the route blank after valid camera measurements return. No new timer or solver calls.
- Keep the current visible world-map route through ordinary automatic-quest chart identity gaps when the same path, world, floor, and committed current projection remain positively verified. This is display-only: no stale distance or ETA is published, and incompatible owner/goal/floor, withdrawn pins, completed objectives, inaccessible measurements, and invalid provider state still clear.
- Retain the existing controls on genuine invalidation. No changes to quest targeting, live client restrictions, or other features.

## Verification
Actual Astra 6.3 medium authored both revisions. Independent offline Lua reproduction found 46 unnecessary blank minimap updates after valid camera recovery on the old version, zero on the candidate. Native-shaped replacement refusal preserves 16 existing strokes when the geometry remains valid; automatic quest full-map gaps from ordinary chart identity loss fall from 70/120 to zero. A zero map width or unavailable view radius is still not a trustworthy current projection. Tested without opening or interacting with the game; live flashing remains unverified.

# Nexus Quest Tools 1.5.2366 — WoW Forever

## Gatherer marker recovery
- Recover automatically when a transiently unavailable native object provider returns, including after combat, using bounded lifecycle retries while respecting changes to tracking settings made by the player or another addon.
- Replace stale object anchors with supported, ordinary native screen-position evidence where available. Recover late object-nameplate identification and discard recycled or removed objects immediately instead of leaving the marker stalled.
- Distinguish a confirmed ordinary absence of a soft target from unreadable restricted data. Reject contradictory profession, exact object/cursor identity, and secret visibility; positively identified NPC/player crowd events do not starve gathering-object detection.
- Preserve profession filtering, native maximum distance, combat restrictions, all existing HD arrow/circle/triangle art, saved colors, sizes and preview.
- Reproduced intermittent stale-parent, delayed add, ordinary absence, rejected initialization, recycled event and cursor cases offline. No automated gathering, interaction or protected data access.

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

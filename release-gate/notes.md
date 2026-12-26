# Nexus Quest Tools 1.5.2398 — Route display stability

- Preserve an already verified walking route when the same selected quest briefly returns no ordinary objective-marker coordinates, while checking current quest progress, map, floor, projection, and valid signed geometry.
- Keep the route visible on the minimap and world map while trimming the travelled section behind the player from the existing verified path.
- Retire the previous route as soon as its target, ownership, progress, terrain or other authority changes. Replan only for a real change; no straight-line substitute or stale marker fallback for denied/unknown inputs.

Offline regression testing includes stationary and moving marker-gap sequences, both actual route rendering modules, expiry and authoritative invalidation. Actual in-game behavior remains for the player to verify.

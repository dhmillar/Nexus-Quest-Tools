Map and minimap route continuity

- Preserve already validated route artwork through temporary loss of heading, radius, or viewport dimensions. Separate the route geometry from the camera transform; replace minimap artwork only when a complete compatible replacement draws.
- Validate world-map route geometry independently of minimap orientation changes. Reproject when valid camera data returns, without publishing stale ETA or guessing a transform. Preserve explicit clear/disable and invalid owner, floor, or protected context withdrawal.
- Offline actual module replay: 5,070 modeled movement updates across all three route ownership modes and three view types, with zero unexpected blank samples on either map. 2,158 existing transactional assertions and 279 paired historical cases, nine intended behavior improvements and no unexpected changes. 374 Lua files compiled, 419 ZIP files verified. Live gameplay still unverified.

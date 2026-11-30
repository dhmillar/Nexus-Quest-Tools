# NQT coverage checkpoint 1.5.532

## Opening the map when the route is unavailable

- The world renderer no longer requests its canvas when a tracked quest has no path or bearing, straight-line fallback is enabled, and the game still reports an indoor location before the route engine classifies the current room. It also avoids the canvas when the client has no position API for this fallback.
- The new regression fails on 1.5.531 with an unexpected canvas inspection; it passes after the guard. This does not change route geometry, native quest selection, flight/ferry advice, or projection for valid outdoor bearings. No live cave coverage is inferred.

Exact release archive: 329 of 329 repository Lua fixtures passed.

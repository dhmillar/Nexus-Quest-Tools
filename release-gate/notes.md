# NQT 1.5.2604 — quest route continuity and 50-yard normal movement

- Keep the same verified compatible route on ordinary outdoor movement up to and including 50 yards off its signed line. Beyond 50 yards, prepare the next actual signed route and retain compatible old minimap/world-map art until the replacement is positively drawn.
- Maintain the previous signed display during a positively identified incomplete-objective transition while the native marker temporarily disappears, without showing an invented ETA or issuing unnecessary solver work.
- Recover actual native quest registration and current selected quest/pin ownership where ordinary game evidence permits; repair stock and OpenMap reopen, camera/chart/viewport and leading stroke handling. Skip zero-length/clipped physical body strokes so a false empty segment does not block a valid visible map replacement.
- Existing strict connector/private-gap, arrival, safety, changed target, wrong floor, and taxi boundaries remain; old incompatible art must not be presented as current. No route calculation during taxi flight.
- Walking data, Gatherer, Flight timer, Smart Debuff, and all other runtime modules unchanged.
- All tests are offline native API/terrain adapters. Actual in-game flashing and FPS remain for the player to verify.

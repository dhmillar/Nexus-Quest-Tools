# Tanaris southern dry shelf route comparison (build 71139)

On exact native outdoor map 1446 pins, coarse components 946 and 978 already connect through 267 at 125.878656 yards. The signed reciprocal connection cuts the two-direction, two-faction replays to 32.933705 yards (73.8% less) without moving or replacing the pin. Both map renderers draw the same route.

A read-only check of the signed world-1 fine tile 40_50 found a 16-cell, 31.250-yard centerline with 42.995° maximum step slope. Each cell has one dry terrain floor with standing clearance; every link works both ways with no directional drop. No standing wall intersects the route. Both coarse endpoints agree with the same fine cells. The remaining 1.684 yards connect those endpoints to the centerline. No source data files or client assets are included here.

- Terrain tile 40_50 nav SHA-256: `6323b859a056f38280dcfeb8c210bb8db38b9240d41248a2e09726d8df9f6538`.
- Tile 40_50 wall SHA-256: `6ad7b450d14389caf6201b8d69c2e1fe3150df12da4f21bf947f96244c90e7a0`.

Replay `tests/test-tanaris-outdoor-pin-contours.lua` against the package. Set `NQT_598_TANARIS_SHELF_BEFORE=1` with v1.5.598 to verify the longer relay. Four shifted pin cases and four opposing-guard cases still draw the old legal relay. Unsigned floors and unsupported contexts do not use the shortcut. All 284 prior pin-census records were unchanged in the isolated comparison. This is not evidence for arbitrary pins, a new cross-zone passage, or an indoor route.

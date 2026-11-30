# Hinterlands east shelf exact waypoint routes

Two waypoint pairs on chart 1425 now return dry walking routes where the prior release returned none. The standalone route engine only admits the signed endpoints on build 71139, not a broad connection between coarse components.

| Exact pair | Verified route | New cases |
| --- | ---: | ---: |
| 13565 ↔ 13732, witnessed shelf points | 389.474 yd | 4 |
| 13565 ↔ 13886, witnessed shelf points | 167.298 yd | 4 |

Both directions and both factions draw on the world map and the minimap with straight-line fallback off. No pin is moved. Slightly shifted unwitnessed points, indoor mode, and the old disconnected 13565 ↔ 13732 pair remain refused. The old pair uses other coordinates on physically separate shelf patches; matching coarse labels are not evidence of connectivity.

The [signed replay evidence](hinterlands-shelf-proof-601.json) records reciprocal routes and layer/terrain checks without importing raw client terrain. In the separate 28-input Hinterlands census, eight prior cases still route and 20 remain unreachable; these two precise pairs are new test cases outside that cohort. The 20 unresolved rows represent five exact reciprocal pairs, not 20 independent obstacles. Bounded signed walk searches exhausted the legal edges for those old endpoints and did not establish a safe wider connection.

Run `tests/test-hinterlands-shelf-world-minimap.lua` on the exact package. Set `NQT_EXPECT_STOCK=1` on 1.5.600 to reproduce the missing routes; unset it to require all eight after the change. Both actual Lua renderers run against modeled map widgets. No live client actions were performed.

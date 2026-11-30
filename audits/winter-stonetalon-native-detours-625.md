# Winterspring and Stonetalon: native pin detour corrections

Data-only, exact native exceptions using the bounded signed optional edges introduced in v1.5.623. No new terrain, chart, faction or solver policy.

| Chart and independently signed scope | Previous route | Verified route |
|---|---:|---:|
| Winterspring 1452, 71139 UiMapAssignment 46762, Area 618 joined to subarea 2245 | 893.570929 yd | 69.904541 yd |
| Stonetalon 1442, assignment 46752, Area 406 | 1,994.341 yd | 42.873 yd |
| Same verified Stonetalon corridor scope with another exact pin | 1,927.362 yd | 99.007 yd |

All 12 affected direction/faction tests draw through actual minimap and world-map renderers on eligible local/parent viewing hosts with the exact selected marker. Signed paths are dry, wall-free and reciprocal under the existing strict diagonal swept ≤45° checks. Winterspring world 1 tile 40_20, 29 fine cells and maximum traversed slope 43.212449°. Stonetalon world 1 tile 29_29, 16 and 43 fine cells, max 44.207361°. Existing live floor, current build/tile, topology, signed endpoint, faction, hazard, no-route and cancellation guards remain unchanged. Higher neighboring corridors requiring a different proof are held.

The Winterspring independent compare retained the 188 long-standing routes, 96 Wetlands and 92 other local cases. Stonetalon independently retained 188 long-standing, 96 Wetlands, 96 Winterspring and 36 Duskwood cases. Do not sum overlapping controls as independent population coverage. Verified scheduled ticks decrease for these cases but are not live frame time. Signed proof: Winterspring `3ec58bb66e0e7b531cc2dbc559831bb1c8af6a5bf19e500950f5b4edb36eedc1`; Stonetalon `c78daced8b2981235b59f6c923277dbe1ae3ad4eb41b96e080614c6e3b7d746d`.

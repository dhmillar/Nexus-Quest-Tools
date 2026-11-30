# Badlands: two exact native pin improvements (1.5.628)

Current signed 71139 chart 1418, UiMapAssignment 46728, Area 3 and contiguous local Area 1878. World 0 raw tile 36_44, on shared normal outdoor component 23. Current packed tile 401, length 10917, checksum 1281118886. Existing signed optional exact native routing safeguards from v1.5.623 remain unchanged. Reciprocally verified bare dry tracks use 103 and 94 fine cells, max walked grade 44.815533° and all swept corners ≤45°.

| Stock geodesic | Verified shorter exact route |
|---:|---:|
| 540.259 yd | 246.529138 yd |
| 450.766 yd | 228.866921 yd |

The eight affected tests (both directions and factions) preserve the exact native pin, and actual minimap and world-map renderers show the walking route on the appropriate views. Existing packed/build/floor, chart, shifted coordinate, hostile, unrelated-quest and canceled-pin boundaries remain. 548 other results were unchanged including 64 Desolace tests with their current guide data. Scheduled replay callbacks 3–5 to one; no live game performance claim. Old candidates requiring a different floor, crossing water or relaxing terrain proof are not admitted. Signed proof SHA `50f890cf7a5676293c32c15389afd41a926e8b441ea035cd92574bdbf0fa888a`.

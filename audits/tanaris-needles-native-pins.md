# Northern Tanaris and Thousand Needles native pins (1.5.610)

Build 71139, Kalimdor (world 1). Two outdoor cross-zone connections and two local connectors, all at specific endpoints. The separate far-south Tanaris to Un'Goro gap is not affected.

| Terrain components | Charts | Fine connector | Complete path |
| --- | --- | ---: | ---: |
| 3663 to 3715 | Tanaris to Thousand Needles | 41.667 yd | 43.384336 yd |
| 3650 to 979 | Tanaris to Thousand Needles | 31.250 yd | 1,216.552785 yd |
| 3663 to 3600 | Tanaris only | 37.500 yd | 39.063966 yd |
| 3766 to 3715 | Thousand Needles only | 8.333 yd | 10.476451 yd |

Surveyed 70 compact candidate groups in 20 fine tiles in the test rectangle (x -7390 to -5500, y -4650 to -1320). The four adopted connectors cross 61 signed single-floor cells, give at least 2.1 yards of common clearance, permit reciprocal walking, and encounter no model walls in those columns. Maximum ground inclination 46.937453 degrees; lateral/vertical compact-vs-fine drift at most 1.126 / 1.75 yards. The longest route uses existing route legs and a wall-free 2.259-yard, three-cell endcap to the archived Thousand Needles point (-6529.1, -3546, -58.749939) on Area 479. Raw Areas 440/1937 in Tanaris and 439 in Thousand Needles are corroborated by 41/37/163 independent game observations. The CC BY 4.0 export manifest is SHA-256 1453db39f90a8a1695aed5d6b7f7e560f571ebb23ee119497dd628a35b0b81e9.

| Signed tile | Navigation SHA-256 | Walls SHA-256 |
| --- | --- | --- |
| 38_44 | 6ce55dde3f121f6f930dd9cb222212e2f68acfda36b6680d752c93282a2c469d | bd32b7c2d27be9c049d2562aff914d2ab63cc273aa06cbf2c8d4351f1f0b1a42 |
| 39_44 | 08dbdfa6952899c1d6cd1569a448d518474530fc76045a0e616bc7f1e936a044 | 99d5fea06547058e62f7cd873b668357c6e258cc3d4c5b513fa5076a0cde4630 |

All 16 direction/faction cases were blank in the reference, and now draw on the minimap and both world map views (continent and active zone) without changing the pin, in 2 to 35 scheduled slices. Wrong chart, wrong floor, older build, 0.1-yard shift, interior, instance and hostile cases remain blocked. Fourteen candidate stage checks passed and all 284 broader census rows stayed unchanged (SHA-256 e1d9fa324be26ddc11115e8b0ae798a8e82a1cf1ab0ac60e739aa55c3791e2c9). Scoped offline replays only.

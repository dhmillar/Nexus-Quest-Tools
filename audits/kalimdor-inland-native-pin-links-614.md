# Inland Kalimdor mountain pin links (1.5.614)

Two specific dry Desolace-Shen'dralas cuts and 26 local exact links restore 112 direction-and-faction cases that were blank in 1.5.613. Both map renderers and active/parent world-map views were exercised, without changing the chosen pin. The cross-chart links are 10516 to 10418 (47.710425 yd) and 10516 to 10437 (143.324242 yd). Local links span those two maps and Feralas, Stonetalon, Ashenvale, and Thousand Needles.

The matched build-71139 World 1 survey covered three bounded areas: Desolace/Shen'dralas x -3300 to -1380 and y -225 to 4100 (125 small component groups / 32 loaded tiles), Stonetalon/Ashenvale x 680 to 3200 and y -2120 to 1800 (125 / 31), and northern Feralas/Thousand Needles x -5350 to -3700 and y -1710 to 400 (99 / 19). None of those queries encountered missing tiles; counts can overlap. Admitted paths traverse 728 dry single-floor exterior columns, 520 ordinary and 180 slope reciprocal cardinal edges, no model-wall slots, at least 2.1 yards of head clearance and up to 48.935 degrees inclination. Compact endpoint offsets were at most 1.345 yards XY / 1.719 yards Z.

Pinned area charts or independently reclassified archived game positions support Area 604 to 1443 (40), 2657 to 2652 (6), 16651 to 2652 (4), 602 to 1443 (29), 606 to 1443 (4) and 2541 to 1442 (36). Root areas 357/400/405/406/331 use pinned assignment where applicable. The cross paths use signed World 1 tiles 29_35 and 29_36:

| Tile | Navigation SHA-256 | Walls SHA-256 |
| --- | --- | --- |
| 29_35 | 115d026689d475b6e59f30b210fd36fd2fd96d35cedc42e5176bd70641718f6a | d429f1a9919a5003a958915b8e63df22be799ea385f34e8e837e37d5f96c8441 |
| 29_36 | f134f5eb0e9f0296af3cf92fd3f6e7a13f876181696f956787232a8b019936f9 | b831e5178a92d116ff5f4489168bac67b770854593c6d991f6544bfa125dd36d |

Wrong chart, floor, near-pin shift, old build, indoors, instance, and hostile footprint stay blocked. Neither Ashenvale nor Shen'dralas is globally enabled. The existing 284-case census stayed byte-identical (SHA-256 e1d9fa324be26ddc11115e8b0ae798a8e82a1cf1ab0ac60e739aa55c3791e2c9). Area 16675 and a mislabeled chart seam entirely in Stonetalon remain excluded. The southern coastal swim and all instance handling are unchanged. This evidence is exact-pin replay only, not live gameplay.

# Arathi Highlands and Hinterlands pin routes (1.5.608)

Scope: WoW Forever build 1.60.1.71139, Eastern Kingdoms (world 0), three exact outdoor cross-zone pin pairs and one exact local Arathi pair. These are standalone paths driven by the existing native waypoint selection. This is replay evidence, not a live client claim or a guarantee for nearby, arbitrary, or indoor destinations.

| Tested exact endpoints (terrain component IDs) | Verified connector | Full walked route |
| --- | ---: | ---: |
| Arathi 10661 to Hinterlands 14435 | 43.750 yd | 3,043.491 yd |
| Arathi 10661 to Hinterlands 14630 | 118.750 yd | 2,606.482 yd |
| Arathi 10661 to Hinterlands 14838 | 39.583 yd | 3,116.549 yd |
| Arathi 13135 to Arathi 12246 | 64.583 yd | 65.728 yd |

Each pair was replayed in both directions for both factions. Stock 1.5.607 drew no line in any of the 16 attempts. The candidate drew all 16 on the minimap and both tested world-map views (player zone and continent), preserving the selected pin. The route is a path, not a straight-bearing or nearest-approach fallback. The jobs took 2 to 106 scheduled slices. The same fixture rejects a 0.10-yard destination shift, 12-yard vertical shift, older build, instance, interior, hostile passage, or wrong chart alias. The previously tested 284-case native-pin census was byte-identical (SHA-256 e1d9fa324be26ddc11115e8b0ae798a8e82a1cf1ab0ac60e739aa55c3791e2c9); it is distinct from this new cohort.

Terrain review: 132 signed single-layer cells, reciprocal ground tracks, at least 2.1 yards of standing clearance; maximum witnessed slope 48.313 degrees. Straight sections were compressed without dropping corners. The three adjacent cells with model walls have traced half-lines that do not intersect those walls. Compact endpoints were within 1.212 yards horizontally and 1.75 yards in height of the finer witnesses. The archived Arathi point (-943.6,-3112.8,49.158264) is in Area 45, with a separate 3.632-yard verified dry endcap. The three Hinterlands destinations belong to Areas 352/47/47; the local Arathi pair is in Area 318. Signed native chart assignment (SHA-256 79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a) corroborates Areas 45/47. Two and seven primary game-position observations respectively independently corroborate Areas 352/318 from the CC BY 4.0 exports (48-file manifest SHA-256 1453db39f90a8a1695aed5d6b7f7e560f571ebb23ee119497dd628a35b0b81e9). Chart identity was not inferred just from overlapping rectangles.

| Signed tile | Navigation SHA-256 | Walls SHA-256 |
| --- | --- | --- |
| 36_32 | 06d5bfa0deae6506ace66b895d88e342b05cf95952cd0060bf9f35d2fe8279c2 | 0193e781723bac973240f75dbf38dca5cc144a008afa774d294122d452372f50 |
| 35_31 | 5aa9fca11c2f3130ad23f704a4c192f6ec751a295cc5ca03f7be92580651ea84 | 63e007db852e9b96bd65b16e556cf21a6d8ec8dff26741aa35efe7a7ed15a84d |
| 36_31 | 985f3a93542db670dd152cb54c2e673300d5171891ccd51dfa7740de67965b58 | 5348af2a0fb6e04ec0a887c135f19b84729dd833711b14229022d1dd6a3f2a0e |
| 39_34 | cd52fc299dc9b29c84a35103e31d2f5857a9345597655fd4d4620596e7e6e22f | b467189297a41b12d19cfa09a8d4b28e6caf6d52d55190b9f1227c63b4caf980 |
| 37_33 | 3e44bfd626f606d3ead055439f8770b8461b2e81d6e43529f6d3d2125d441924 | d6ea135b852b187c24e329fd559cd29ca71d85333c09c9857c6380a39c15e5d8 |

Replay: tests/test-hinterlands-exact-shelf-pins.lua (use NQT_606_ARATHI_HINTERLANDS_BEFORE=1 only with the prior runtime to assert all 16 specific blanks). No route is promoted for the two other dry-looking seams that still fail the correct chart, the offshore Area 2400, the preexisting unsupported eastern shelf, or the separate far-south Tanaris gap.

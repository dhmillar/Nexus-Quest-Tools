# Un'Goro exact outdoor native-pin replay, 71139

Three reciprocal contours verified in build 1.60.1.71139 on chart 1449. These are exact sampled native pin pairs on separate nearby dry terrain components, not three new continent crossings.

| Coarse components | Single-layer fine cells | Maximum step slope | Fine centerline yards | Rendered path yards |
| --- | ---: | ---: | ---: | ---: |
| 2895 ↔ 2897 | 29 | 40.921° | 58.333 | 60.355015 |
| 3611 ↔ 3829 | 11 | 43.780° | 20.833 | 21.935528 |
| 3611 ↔ 3922 | 31 | 40.913° | 62.500 | 64.521681 |

The additional distance connects the witnessed coarse centers and signed fine centerline. Each endpoint occupies its corresponding fine cell; the anchor displacement is at most 1.47 yd and signed-height difference at most 1.75 yd. The signed grid and wall blobs were re-read to check dry standing clearance, reciprocal walking or slope arcs, and both directional wall faces. The runtime data retains every bend. No directional drop, water, interior, or guessed floor was admitted.

| Source tile (world 1) | nav SHA-256 | walls SHA-256 |
| --- | --- | --- |
| 32_46 | 4ccba5fd9f860805d008d3272508e9524506ea8780881fb70c1d219b441d2134 | 92b491f36899ca2a0170331361b5c3769971e277c148eac3386965b4dcc447fe |
| 36_44 | d0af1924e397a41c1fabdf5afadd3ebce0f613e7ee9dfdfb1c153c078b6717f8 | 82dd07d49cd19ad9c2052b870b9b22786b9e4ab5e3f718ea3826197d583f1f84 |

Replay `tests/test-ungoro-exact-pin-links.lua` against the packaged modules. For stock 1.5.596 or 1.5.597, set `NQT_596_UNGORO_BEFORE=1` with the same extended fixture. All 12 new direction and faction cases were unreachable on stock. The candidate draws on both maps in all 12 with the original pin unchanged and two deferred callbacks each. The previous 2977 controls remain separate. Negative controls cover 0.10-yard off-witness pins, wrong starting height, interiors, instances, older build, and an opposing settlement on the signed centerline. These are controlled Lua replays, not field tests. No wider component join, Tanaris-to-Un'Goro corridor, or Scrimshank cave-floor path is implied.

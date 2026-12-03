# Un'Goro east-side dry contour scope

The reported map shows a route running far west and north, around the crater, and returning to its southeast side. Its precise in-game start and selected quest were not established. This replay uses a controlled dry cell center at approximately **71.10% x, 29.02% y**, Z −272, and **NPC 9619 Torwa Pathfinder** at the independently archived coordinate **71.56% x, 76.09% y**. This is not a claim about the player's exact job, location, or route. The NPC coordinate is from Efficient Games WoW Forever 1.60.1.71037 NPC observation (CC BY 4.0); the path's eligibility and dry geometry were replayed on the 1.60.1.71139 world-1 graph for UIMapID 1449.

## Diagnostic

- Exact public 1.5.840 took **3,772.117270 yd** for the ready-quest and native waypoint replays. The minimum x is 31.0878%, matching the long westward excursion qualitatively. With ALT and optional contours disabled, it still took 3,772.117270 yd.
- Independent Dijkstra on the original compact dry masks yielded **3,772.117270 yd**; it reached no export border before the winning path. With x ≥40%, there is no connection. The base engine is finding an optimal path on the coarse dry graph for this controlled request.
- The repository already contains the independently certified dry reciprocal shortcut **1449:6**, from compact cell **(-947,-274)** to **(-937,-270)**. Its fine path uses **63 verified ground cells** in tiles **36_45/36_46**, including the existing bends (old anchor replay 4,292.359 yd, signed fast path 130.86 yd on the prior bounded route). See `tools/nqtdb-zone-71139-contour-proof.json`, SHA-256 `18e7667be80504cbac374fc52eba046b5acbe43293be53e56b4b0a30690034b1` (LF), and `tools/build-nqtdb-zone-contours.cjs`. The wider route omitted it because the origin was outside the generic 550-yard local admission radius.

## Change and limits

Only that edge may now be considered across the two explicit compact-cell footprints on map 1449's east side, for the known 71139 world and known faction with a usable hazard index. The origin, requested goal, and both contour anchors must use the same existing dry component. Existing edge data, anchor geometry, current faction restrictions, native target identity, floor/start guards, visit/defer rules and fallback-to-existing-dry-search behavior remain intact. No new link, straight line, shortcut through water, or geometric inference is admitted. Static checks found several similar-height pairs around x=70–76% in the eastern half, but none become walk edges; a different corridor would still need fresh fine nav/wall evidence and reciprocal route verification.

## Results

The actual route caller replays the ready NPC destination, native pin and reverse native pin for both factions. Distance becomes **1,872.172060 yd** in all six cases, down **1,899.945210 yd (50.37%)**. The forward path stays east of 67.44%; reverse path stays east of 67.23%. Both renderers paint and preserve the exact selected destination, strict cumulative progress, and faction checks. A synthetic opposing guard on one edge of the signed crossing refuses the shortcut. Unknown faction, wrong client build, indoor state, and contradictory origin elevation also refuse the widened scope. Target, progression, route feasibility outside these tested points, and live in-game behavior are not represented by this test.

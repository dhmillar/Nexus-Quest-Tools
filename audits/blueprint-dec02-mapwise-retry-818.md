# December 2 routing blueprint: bounded MapWise projection recovery

Baseline: NQT 1.5.818, exact established checkout runtime files. Client baseline: WoW Forever 1.60.1.71139. This isolated candidate changes only world-map rendering of an already verified walking path. It does not add or authorize terrain, floor, faction, map-ID, waypoint, or quest-destination coverage. Guide code was not changed.

## Measured gap

Replayed the production WorldRoute entry point and a 96-vertex verified path with the installed-style MapWise projection shaped to temporarily return no point. The baseline reattempted all 96 vertices on every repaint; eight repeated paints attempted 768 redundant projections despite unchanged input. Existing stock-chart delayed retry behavior did not apply to MapWise.

## Candidate and verification

Use the existing capped ordered retry path on both map surfaces. MapWise waits 0.35 seconds for a failed vertex (stock remains 2 seconds). It checks at most 24 due vertices per paint. Valid vertices are cached, incomplete adjacent points never join across a gap, and no fallback straight line replaces a verified but temporarily unprojectable path. The regression showed 96 initial calls, zero new calls across eight immediate repaints, then 24 for a due retry. The same route fully redrew after projection recovered; another unchanged refresh made zero projection calls.

Regression: tests/test-mapwise-quest-route.lua. Existing tests in that same fixture also exercise native map zoom/clipping, map mode changes, Level Guide's verified objective route, explicit waypoints, and cross-world exclusion. No installation, publication, or live game check. Actual MapWise frame timing and CPU impact on a live client remain unmeasured.

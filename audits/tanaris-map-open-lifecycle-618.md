# Tanaris–Un'Goro map-pin and map-open checks (1.5.618)

## What was exercised

On exact NQT 1.5.616 for Forever build 71139, a bounded sample of 240 actual native pin requests produced 194 routes to the selected coordinate, 14 verified routes to a nearby approach, 20 unreachable results, 10 off-mesh results, and two protected-interior refusals. This is a deliberately selected sample, not zone-wide coverage. The canonical dry transition and relay tests also passed.

The new `tests/test-tanaris-pin-map-open-lifecycle.lua` fixture exercises opening the actual route view while the map ID or canvas is not ready, or the canvas or scroll viewport has zero width, using both directions of the verified dry cross-zone pin. The minimap remains live; the world line appears only after its canvas is available. At a separately proven disconnected southern origin, the no-route view stays blank without rendering errors, stale paths, or extra warning text. Indoor and instance protection preserve the chosen pin, and the player retains access to Clear Waypoint. The fixture was already green on 1.5.616, so it adds regression coverage and is not evidence that the user-reported error was reproduced or newly fixed.

## Terrain exclusions

One target’s exact fine cell is dry, and a short four-step, 8.333-yard walk touches an adjacent open stand. The production planner treats the coarse endpoint as layered/transit-only: independent fine-cell checks show stacked geometry two cells away and a standing-height wall one diagonal away. No exception or terrain change was made on that evidence. Other off-mesh candidates include stacked/mixed geometry, wet-only terrain, and an isolated fine cell without a connected approach within 24 yards. They remain unresolved.

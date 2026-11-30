# Camp Mojache: gated dry bypass recovery

NQT 1.5.606, Forever 1.60.1.71139. This scoped fix reuses the existing signed Alliance dry path around Camp Mojache for 16 exact pairs of outdoor endpoints, in both directions. The supported endpoints are independently reconciled to one dry terrain layer, with legal reciprocal walk steps and no wall along the terminal links. Two other pairs sharing an endpoint with a 2.803-yard terrain height mismatch were withheld. The route does not open the opposing settlement or grant access to arbitrary pins.

| Controlled Feralas replay outcome | 1.5.605 | 1.5.606 |
| --- | ---: | ---: |
| Routed to the exact original pin | 62 | 94 |
| Unreachable | 36 | 36 |
| Rejected by settlement safeguard | 26 | 10 |
| Search budget reached | 18 | 2 |

The 32 changed directional cases draw on the minimap, zone map and continent map with no road or direct-bearing fallback. The previous hostile labels on 16 exterior cases reflected the absence of a safe route, not a decision to allow hostile targets. The hostile endpoint and an injected guard across the corridor remain blocked. Wrong build or height, shifted exact pins, and non-walking modes cannot activate this shortcut. The nearest tested path vertex is 26.208 yards from the existing guarded rectangle. These are offline replays, not coverage of all Feralas or live traversal.

See [ledger and safety controls](../tests/test-pin-gap-ledger.lua) and [native relay fixtures](../tests/test-feralas-native-pin-relay.lua).


## Evidence fingerprints

Baseline stable 1.5.605 archive SHA-256: `9b6d386c4262fc585f4e9566b332ae29ab3024abd4d9e7091ecf6caa16c3b9b3`. Independent fail-before confirmed on 1.5.604 as well. The existing [physical bypass proof](feralas-bypass-proof-507.json) retains 130 vertices and 782 reciprocal walking links; no corridor geometry was replaced. Ten accepted terminal links were 1.060–4.549 yards each, with coarse/fine elevation difference no greater than 1.75 yards.

| World 1 tile | Nav SHA-256 | Walls SHA-256 |
| --- | --- | --- |
| 31_39 | e73b48d3809753632c322b1a6dfcba4ba0586d09916ef9dbb5cdd88b8cc17731 | d8bb044b639f5a4fa7029e6fc9106991df63face3ec6391f395bb5fcfd4e786e |
| 31_38 | 2d67642940b6d6d7bd5ca07c4ddd69d47f1161cc2a53694147263b750ac59fb6 | 0fddeef116aee90904bfa3299e19311d649cfa487ba518888cf1a20a5b79a488 |
| 30_39 | d038e4efe6886855b37c740ba834340cf3e81bba7801a5303722464d47a3f4aa | 4cd19be86123fe64b8c2170e31646cc4314b5ea0ff96ba7a700f1fc2fb9e292d |
| 30_40 | 89023b67d328d51e9b07d9fc1e314beb727f2587a0c76450358e62da9b7aaed6 | d937428648ee0bb43d3fb895cdb6c49570b0e716b65afbf63fd0c7dabefbdd5b |
| 31_41 | 51a26170388485b3df541cb0af5595c519bbb70ada2ae9475426fdab763df8e6 | 22051520434036579bbb390d10145c3c4a956e255ea5cf78b888b32247c6970c |

A separate 284-row broad replay was byte-identical between baseline and the Feralas overlay (`e1d9fa324be26ddc11115e8b0ae798a8e82a1cf1ab0ac60e739aa55c3791e2c9`). The new qualifying 32 have lengths 1,954.377–3,504.547 yards and solve in 7–34 cooperative slices. The former westbound budget cases had consumed 503–506 slices.


# Far-south Tanaris walking seam: exact-build recheck

Baseline: NQT 1.5.602 (`36900ca74e25b424f137b4eb27859117453a83e1`), Forever 1.60.1.71139, world 1. This recheck is separate from the verified local contour fixes: they do not connect the southern coast to the mainland.

- Rechecked 2,636 reconciled anchors for component 267. The strict eight-way reciprocal walk exhausted 54,656 single-floor cells without reaching the search boundary or encountering a missing tile. This used the expanded window X −11,185 to −8,635 and Y −5,670 to −2,310, a 50° maximum slope, at least 2.1 yards clearance, and standing-body wall checks on all diagonal links.
- A separate reciprocal cardinal walk tracked the actual terrain layer at each step. It exhausted 55,909 spans, including 1,176 in multi-span columns, without reaching a search boundary or encountering a missing tile. The start and end still required a verified single dry floor.
- Both walks reached coarse components 267, 946 and 978, but neither reached mainland component 979. The closest verified reached dry center is **182.655 yards** from a verified 979 anchor. Drawing a line across that gap would not establish a walkable crossing.
- The 240-input release replay remained **194 exact, 14 verified approaches, 20 unreachable, 10 off-mesh, and 2 intentional interiors**, with no budget timeout. The 20 unresolved inputs are two southern origins crossed with five Un’Goro destinations and two factions. This does not rule out a swimming, jump, lift, or other travel transition.

Reopen when there is evidence of a traversable connection, a verified travel transition, or a newer build with updated terrain evidence. No crossing or floor was inferred and no direct bearing was counted as a walk.

Audit input SHA-256:
- `south-coarse-frontier.json`: `afcadfad3cf98bcfccd1ad4f815dba6924c885ad4f1c697af3f6c7155f04734d`
- `boundary-pairs.tsv`: `d3bfd4f1a81b37085a068f860ca4fc1c5d4f801a8e83ae644cb1eb65c7834c97`
- `route-charts.tsv`: `79f67821359414a9f9cd99206c75fdcfe63e2d99e046808a2b3bf4c601f5d30c`
- Packaged World 1 grid: `709e75820390ed725deb8c41be51b9042ec78ba3b7a3ce0c290f4cbbec0a6b6b`
- Packaged component index: `1cf8dac272c7340b41694f5066b750465b3b4fd0190194a82101ac6e4b21c555`
- Tagged 240-row replay: `cdbc7ce8444a4d15639e837d386fa94276be623d0b7ddcbae8100950f7f3103a`


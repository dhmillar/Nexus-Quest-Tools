# Verified Tirisfal to Silverpine relay, v1.5.510

The earlier route-data replacement dropped the topology proof expected by the Alliance guard-aware Tirisfal to Silverpine relay. On v1.5.509 the two exact direction fixtures hit budget 501 through the native pin caller. The packaged World 0 graph and the relay scope were independently checked before pairing this one relay with the new graph. The old Southern Watch proof remains inactive. No solver logic, terrain tile bytes or faction boundaries changed.

The [packed path audit](tirisfal-packed-proof-510.json) verifies 963 reciprocal steps in each direction across 20 tiles. The Alliance route is 8,819.701 yards, takes 302 test scheduler callbacks and renders on both map surfaces. The shorter Horde routes and the 284-case native pin matrix are byte-identical. Genuine hostile endpoints at Brill, Undercity and the Sepulcher remain blocked for Alliance. Mutating tile data or the relay guard causes the topology seal to reject the package.

Run the release seal with `node tools/check-tirisfal-topology.cjs NQT`; then run the existing Alliance fixture and `tests/test-current-tirisfal-guard-proof.lua` against the packaged addon. These tests reproduce the exact historical route, not every approach to either zone.

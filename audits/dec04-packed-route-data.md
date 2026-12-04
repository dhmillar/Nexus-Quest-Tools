# December 4 native routing blueprint checkpoint

Shipped 1.5.926: Gahz'ridian Ornaments, 27 recorded 71139 objective endpoints from one sampled Tanaris origin. New 20 endpoints were checked as native quest and manual pin targets for Alliance and Horde on world/minimap overlays. This does not establish coverage from other departures or at unrecorded locations.

Ratchet 1.5.927 candidate: nine previously missing Horde manual pins from Brewmaster Drohn to verified Chen's Empty Keg objective credit sites. Both maps, old tracked distances, wrong faction/floor, and shifted-pin controls checked. Raw atlas row count is not a percentage of route coverage (3,256 ordinals include duplicate paths and shared data). Legacy inland/wrong-level problems and unresolved entrances remain open.

## Lower-memory reader (prototype, not a release)

For each exact destination cell, pre-index the native legs in their original order. Test the engine's existing source, faction, build, floor, quest mode and settlement guards before rendering. Selective decoding returns individual sampled source/target memberships and loads full geometry only when used. The original signed restart cases remain independent; no new walkable cells were added by the optimization.

- Exact atlas round trip: 583,959 native tables, including shared chart aliases. All 6,635 exact destination/pad memberships matched. Lookup replays include 6,757 sampled source memberships, 5,959 nearby negatives, and all 169 Wetlands pin-pad parents.
- Exact routing overlays: six targeted native-pin/cold-toggle/faction scenarios pass on the experimental engine with the old atlas compiler removed. This is not whole release QA.
- Three fresh Windows Lua processes per variant: route database alone, current idle 84.12 MiB, first Raptor leg 158.32–158.34 MiB; prototype idle 29.54 MiB, first Raptor leg 29.60–29.61 MiB. Clearing tracked route geometry releases active cache, not the bundled strings. This does not imply a live in-game FPS change or deployment.
- Before promotion: repeat exact packaged broad QA plus test dual/rotating map transitions, direct/synthetic atlas reads, loaded routes during floor/phase switches, adverse/missing terrain data, and slow path goals. Measure worst bucket (112 legs) and compare normal idle memory/FPS only if a safe game profiler is available. If any signed route changes, do not publish until explained.

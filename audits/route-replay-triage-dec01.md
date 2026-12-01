# December 1 route replay triage

This extends the [Dec 1 blueprint](blueprint-dec01-658-checkpoint.md) under WoW: Forever 1.60.1.71139. The 984 observed origin/destination pairs are a diagnostic batch, not the full quest catalog and not an all-world coverage percentage.

| Observed classification | Pairs | Disposition |
| --- | ---: | --- |
| Missing or ambiguous single-layer endcaps | 638 | Hold. Verify exact unit/map identity and floor, or find an independently verified reachable approach. Do not snap to a nearby floor on XY alone. |
| Search exhausted | 106 | Hold. Distinguish the current search budget from missing physical connection. Repeat only when new terrain/endpoint evidence or a reproducible software defect changes the inputs. |
| Candidate with independently verified dry terrain | 240 | Replayed for both factions. Compare exact requested origin, exact destination, distance and renderer behavior; a graph path by itself is not a new route. Existing shorter legal routes should stay unchanged. |

## Recently qualified

- **Horde Hillsbrad–Arathi native pin pair:** 2,442.94 → 1,683.34 yards, both directions. Exact two-chart anchors, both displays and both continent projections, reciprocal supported steps. The named quest and Alliance hazard refusal are not altered.
- **Gahz’ridian #3161:** two formerly missing outbound paths from exact Marvon start to recorded tablets, 380.13 and 451.77 yards. Both factions and maps passed. The shorter existing returns remain 366.50 and 416.43 yards. Verification checks actual quest selection; the surveyed forward-only approach is not a change to unrelated map pins.
- **Not qualified:** Mok’thardin #572 still has two real layers at the same published XY. No path was substituted. Next cases to test with official source and real quest caller: Foal Play #94615, High Stakes #96009, and the Tirisfal branches #99134 and #374. These are leads, not newly supported routes.

For each future change, keep the exact build, current character route context, candidate and baseline replay, native pin identities, both rendering surfaces, and fail-closed checks. Change the coverage ledger only when the route succeeds with a verified origin, destination and phase.


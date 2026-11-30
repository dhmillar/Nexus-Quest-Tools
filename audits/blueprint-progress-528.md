# NQT coverage checkpoint 1.5.528

- Two verified paths around Camp Mojache join with zero coordinate gap. An exact Alliance pin can now follow the combined safe route in either direction instead of returning no route, about 2,198.98 yards in test. The existing shorter Horde route stays 1,803.11 yards and was not replaced.
- Admission retains existing signed terrain and faction gates and requires the witnessed endpoints, build, chart, floor, and readable matching player position. Shifted pins, wrong floors/build, indoor state, hostile-edge injection, and cancellation were tested. No broad allowance to cross a hostile settlement.
- Two inherited test fixtures now distinguish corroborated display/source facts from a live offer and assert correct held quest classification without fabricating pickup or pin coordinates.

Hydrated exact-archive regression: 326 cases, 322 passed, four inherited identical diagnostic failures, zero candidate-only failures. The native pin ledger also passes all 142 measured cases.

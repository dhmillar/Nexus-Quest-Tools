# Exact supplied quest workflows in Rank Quest

Baseline: verified public 1.5.649 extraction 20261201T053554197Z. These two items are earned through a specified quest action, not a new object/container pickup or mob drop. [Pinned native Forever 1.60.1.71139 quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json) (Efficient Games CC BY 4.0, SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47) independently identify the supplied item, native objective, and exact localized instruction.

| Quest | Objective / item | Supplied item and action |
| --- | --- | --- |
| #93830 Water of Hyjal | 467551 / 263030 | #263029; fill Fennar's supplied waterskin at the pond outside the Deadwood Furbolg den |
| #95293 Smuggler's Special | 470286 / 268824 | #268824; deliver The Friz Special to Captain Bentcoin in Eastwind Shore |

Stock Rank Quest failed at #93830, showing its generic progress counter without the acquisition action. Candidate shows both instructions with cold native item counters, no targeting, no rate, no inferred coordinates, and hides the hint after objective completion. Contradictory supplied item or count rejected. Actual HUD fixture 90 PASS groups plus 4 adjacent suites. The two instructions do not add or reduce the total catalog of resolved item IDs, and no claim is made about live route coverage.

Nearby unproven: #92702 has a known required branch and story recipient, but no pinned object/source relation in the consulted 71139 cache. #98417 establishes a named scroll objective, not which hostile holds it or whether it is taken from an object. No source added for either.

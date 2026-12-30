## Memory and routing data

- Losslessly packed the walking landmark lookup and cave connectivity data. All graph values, layers, route ownership checks and original path semantics are preserved. The corresponding data and readers are released as one atomic update.
- In the independent full-addon Lua 5.1 replay, retained memory after collection and the same 2,160 modeled movement, idle and dungeon combat ticks fell from 115,807 KiB to 111,599 KiB (4,208 KiB, about 4.11 MiB less). No claim that this explains the previously reported 400 MB usage.
- Replayed 19,381 landmark records, 340,621 absent positions, 60 actual walking solver cases, 13,569,995 cave connectivity comparisons, and 70 adverse stage-load cases. Both original and replacement data decoded identically. Route geometry, dual-map visibility, visual state, frame counts and party announcement receipts matched the offline fixtures.
- Isolated coarse lookup measurements were approximately 3% slower; complete route-replay timing was mixed, with similar medians. This update is not a claim of lower in-game latency.
- All 374 Lua files compiled; exact 419-file deterministic package and reversible patch checked. No actual WoW client was accessed. This is a measured offline memory improvement, not confirmation that in-game flashing, lag, or other remaining live reports are resolved.

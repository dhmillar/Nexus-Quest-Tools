# Tanaris–Un'Goro boundary confidence, v1.5.599

Replayed 120 archived native waypoint scenarios under both factions (240 rows) through the frozen v1.5.599 standalone Lua package, using modeled client map input. This checks the solver and both map handoffs; the separate targeted suites replay both renderer implementations. It is not live play or a random sample of click positions.

| Cohort | Exact goal | Verified approach | Unreachable | Off mesh | Interior refusal |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary Tanaris to Un'Goro | 186 | 0 | 20 | 0 | 0 |
| Ordinary Un'Goro to Tanaris | 8 | 0 | 0 | 0 | 0 |
| Nonordinary selected goals | 0 | 14 | 0 | 10 | 0 |
| Scrimshank indoor control | 0 | 0 | 0 | 0 | 2 |
| Total | 194 | 14 | 20 | 10 | 2 |

No search-budget failures. The legacy 240-row result is byte-identical on .598 and .599 (SHA-256 `e0b4243be3cfc8c113fb2aff225cfebbffa9efb2147864f78ad2c7209ae185b5`). The annotation that distinguishes exact goals from approaches on .599 hashes to `cdbc7ce8444a4d15639e837d386fa94276be623d0b7ddcbae8100950f7f3103a`.

All 20 unreachable requests start from two origins in far-south Tanaris component 267. No tested connection to mainland 979 passed reciprocal dry walking. Among the exceptional destinations, one single-floor goal intersects a model wall. Another has a signed 28.63-yard nearby stand in disconnected component 3182, outside the current 16-yard approach limit. The remaining exceptional goals have water or stacked floors. No broad fallback, guessed floor, or wider approach was promoted for these cases.

Three local Un'Goro dry links and the southern Tanaris shelf shortcut are separate from this cross-zone matrix. A confirmed walk out of 267 or live native floor identification in Scrimshank would reopen the respective physical gate. The portable representative fixtures are `test-tanaris-ungoro-regional-waypoint.lua`, `test-tanaris-ungoro-pin-relays.lua`, `test-un-goro-verified-pin-approach.lua`, `test-tanaris-outdoor-pin-contours.lua`, and `test-ungoro-exact-pin-links.lua`. They cover their stated subsets, not all 240 inputs.

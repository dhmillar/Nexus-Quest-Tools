# Nexus Quest Tools 1.5.2371 — WoW Forever

### Level Guide and quest planning
- Extensive source-backed quest progression and workload corrections in 34 grouped quest-chain updates. The engine now follows paid prerequisites, class/faction eligibility, native held/ready states, chain branches, carried requirements and actual work/turn-in destinations more faithfully, so unavailable future XP and implausibly cheap tasks no longer inflate the current zone ranking.
- The Ashenvale and Stonetalon updates correctly distinguish rare shared-spawn/scripted workloads from known objective counts, enforce paired Gaxim preparation and operation/sample requirements, and exclude Alliance-only quests from Horde forecasts.
- Ratchet/Barrens updates correct the Ignition/Escape and Samophlange chains, pirates and ledger progression, raptor horn and object requirements, actual outbound destinations, and the Wailing Caverns Smart Drinks prerequisite: carrying horns is not completion; the dungeon chain unlocks on the actual Raptor Horns turn-in or an independently verified native-held quest.
- Ranking excludes unknown-work quests from the current XP/hour calculation rather than assigning fictitious completion times. Total eligible chain XP remains catalogued appropriately, while current ranking uses feasible workload.

### Routing and maps
- Added bounded reachable approaches for exact outdoor quest positions not connected to the walkable graph. The route guides to a proven standable point near the target without inventing an exact arrival, reversing inaccessible routes, or repeatedly solving stable paths.
- Reworked supported native map opening to avoid protected/shared frame manipulation while preserving map navigation, route ownership, and dungeon positioning.
- Preserved the recently fixed stable walking trim, nearest auto-track selection, quest marker recovery, Gatherer, combat stats, and flight timing/booking protections.

### Offline quality gates
- Final integrated gate: 212,200 retained story/guide checks, including 64 inherited and new quest fixtures; 105,311 generic walking checks; 100,119 retained direct navigation checks; 7,435 map/ownership checks; 9,354 additional real-entrypoint mocked navigation checks; 207 marker checks; 6,186 source and 3,224 independent flight checks. These suites overlap and are not summed as unique assertions.
- Latest 15-record neutral-work matrix (4,630 assertions), Smart Drinks native event UI (3,301) and adversarial eligibility (710), prior Gaxim (4,075) and Shared Fury (1,022) retained; all 36 comparable offline player-profile results reproduce exactly. 217,334 source-only and 9,723 independent 34b checks before integration. No live client verification; player-specific recommendations still depend on actual character state.

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

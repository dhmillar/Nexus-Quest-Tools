## Nexus Quest Tools 1.5.2342 — Forever

- Level Guide: keep confirmed ordinary outdoor and mapped dungeon pickups in preview during flights, instances, and unavailable travel-state reads. Preserve the known quest reward and identity without advertising a currently usable pickup; revalidate when the player returns to the world, and explain why the pickup is not currently actionable.
- Quest-log capacity: when a native aggregate quest count is unavailable, calculate space only from rows that have a readable native Boolean header classification and valid distinct quest IDs. Do not turn partial row information into an exact free-slot count. Native aggregate and pending-slot consistency handling unchanged.

Offline validation: 2,028 transport-state checks (819 failed on the preceding release), 1,808 capacity checks (515 failed on the preceding release), 19 retained guided-batch contract assertions, and 117,358 packaged route/Journey assertions across 14 applicable suites. 136 Lua 5.1 modules compiled, 161 files verified, deterministic archive and reversible three-file patch. No actual game client or SavedVariables accessed.

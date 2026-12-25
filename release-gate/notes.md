# Nexus Quest Tools 1.5.2364 — WoW Forever

## Journey planner and transport dashboard
- Compare source-backed walking, known faction flight paths and documented ferry, zeppelin, tram and lift journeys using conservative journey costs. Preserve the exact selected quest or manual pin and advance journey legs after native travel and arrival.
- New compact movable transport dashboard with mode, current boarding/arrival instructions, map focus and skip; hides stale or duplicate advice and rechecks after zoning. No automatic boarding, movement, or map-pin replacement.
- When a directed cross-world transfer has reachable dry approaches but the actual boarding path is unmapped, show the approach separately, without inventing a boarding connection, total ETA or fastest-route claim. Current real fixtures include Ratchet, Booty Bay, Orgrimmar, Undercity and Grom'gol; portals without support are excluded.
- Bound speculative calculations, prioritize the visible walking route, cancel stale or displaced jobs, and preserve layered bridges and caves. Unsupported or ambiguous ground stays unknown.

## Verification
- 377 files, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Offline static terrain and transit integration, UI and retained route tests; no actual WoW client or SavedVariables accessed.

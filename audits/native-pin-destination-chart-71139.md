# Exact native pin chart recovery

When WoW reports the active native pin's destination chart but does not expose valid raw coordinates, the route caller now asks for that chart's native projection rather than the player's current zone. It holds the route if the projection is invalid, the chart changes, the pin disappears, or the solver cannot verify the endpoint. A raw destination that becomes readable during the projection is authoritative. This does not scan other maps, mutate pins, bypass Navigation guardrails or introduce new terrain.

Offline fail-first proof uses the two directions of a witnessed Tanaris–Un’Goro dry route. Both factions and both displays recover the existing 4,440-yard result. Tests preserve no-route and interior handling, reject zero/malformed/throwing projections, and require one projection per selected-point read. This is a reproducible API state, not confirmation of an unspecified live pin.

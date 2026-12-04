# World-map transition guard

Reproduced against the exact 1.5.933 archive: when IsForbidden returned nil, world routing and waypoint controls probed protected geometry even with no route. An unreadable protection flag, throwing member lookup, or scalar map root now skips world-map drawing safely. Paired tests preserve independent minimap drawing and prove recovery once the map is ready. Existing Open Map, chart seam and controller coverage still passes. This reproduces one no-route failure mode; it does not establish that this was the cause of every in-game error.

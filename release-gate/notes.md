# Nexus Quest Tools 1.5.2610

- Separate a compatible published quest-route front from the hidden candidate geometry so temporary native map/viewport/width gaps do not erase the previous complete route before the next valid map and minimap geometry are drawn.
- Keep existing 50-yard ordinary off-path behavior and retain precise native ownership checks. Retire local old layers only with verified native ownership; bounded cleanup can recover retired layers after ordinary native availability returns. No route computation during taxi.
- Tested against actual addon source in offline native adapters: 1,499 unique historical cases, 57 direct, 28 lifecycle, 82 authority cases, and 111 merged direct/shared tests. An existing opaque-parent fail-closed limitation remains documented. Actual live behavior requires player validation.

Only Route, WorldRoute and new RoutePresentation changed; Walking, QuestHUD, Gatherer, data, settings and other features unchanged.

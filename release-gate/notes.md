## Nexus Quest Tools 1.5.2597
- Reduce temporary QuestHUD allocations by reusing immutable private objective records on exact ordinary-field equality and using local zone-index overrides rather than copying the whole native dictionary.
- Preserve full quest-model rebuilds, native calls, current-zone ambiguity, party retention, notifications, readiness, and normal redraw timing.
- Offline expanded/collapsed 600-build allocation burst decreased 9.2/10.7 percent; this is not an established live FPS or CPU speed increase. No earlier skipped-model candidate included.
- Route, WorldRoute, Walking, SmartBuff, Gatherer, herbalism overlays and other prior runtime unchanged.

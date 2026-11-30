# NQT coverage checkpoint 1.5.538

- Nearby Services Search All now ranks verified service points on the player chart when world projection is unavailable, using the live chart dimensions to measure yards. If the player position does not project, the result is labeled as closest on this map. Cross-world contradictions and missing-size data fail closed; genuine projected cross-map results can still outrank a local location. Tests reproduce both independently missing Zephras projections and the true cross-chart Hillsbrad/Aerie Peak case. They do not identify the cause of a past live trainer issue.
- Elderwild now lists Caitir Flinthew's inn and Trigg Ironhand's repairs for Alliance. Tests verify both lists, chart aliases, exact manual waypoint selection, and retained Horde/neutral services.
- A saved Journey can prioritize a verified actionable step in one's new zone over old held work in another zone, without rewriting the saved roster. Exact held Hinterlands quests and fresh Stormwind hand-in prove priority after travel/reload and retirement after a turn-in. Contradictory coordinates and an explicit user map pin remain protected.
- Test Your Theory can show the correct held Uthek's Staff action and then the augmented Draenethyst Staff action. Cold-bag tests keep the reagent, wrong item and spell, inactive and completed quest out of the UI. No automatic action, location or new rate was added.

Exact release archive: all 346 Lua fixtures passed.

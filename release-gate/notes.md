## Level Guide and routing
- **Leveling and Compare Plans** drop a companion quest and its XP when WoW says that pickup is unavailable. The available quest from the same NPC stays in the plan. Verified across eight zones and both factions.
- **Idle routing** skips redundant quest lookups when the map is closed and there is no target or saved quest order. Pin, service, and travel checks still run, and opening the map immediately uses the normal path. This reduces measured lookup calls in offline tests; live FPS was not measured.

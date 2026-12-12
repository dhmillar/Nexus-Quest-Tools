## Map pins
- Stock continent-overview pins can recover a verified route through a short-lived map-coordinate gap when WoW still provides the exact matching zone waypoint. The route starts from the current confirmed position and uses the existing terrain. Pins with contradictory, ambiguous, or unsupported coordinates still fail safely.
- Offline testing recovered 73 distinct physical routes and shortened 15 additional route pairs in this scenario. Manual pin ownership and active quest route switching are unchanged.

## Level Guide
- Auto notices when newly earned XP makes a verified nearby turn-in or same-NPC quest group sufficient to level up. The visible recommendation updates without rebuilding the available quest list on every XP change. Manual previews and existing map pins stay put.

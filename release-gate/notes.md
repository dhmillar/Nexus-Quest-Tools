# Nexus Quest Tools 1.5.1144 for WoW Forever

- Resolve a zoomed-out continent-chart waypoint to its verified zone before routing, without changing the actual waypoint. Restores 40 archived test cases; it does not guarantee a route for every pin. Avoid clearing a native map pin during loading or on a different indoor floor.
- Add verified ferry and zeppelin guidance for supported travel paths, with clearer handling of temporary position loss. `/at gps` now distinguishes waypoint intake from world-map rendering.
- Draw the same world-map route with fewer objects on straight segments. One cross-zone OpenMap replay used 73% fewer world-map line objects with the same path, distance, and minimap result.
- Improve Level Guide handling of quest completion, local hand-ins, and eligibility. Exclude raid and PvP quests from ordinary recommendations when the current client tag contradicts a cached assignment.

Cloud-tested against archived native data and OpenMap's verified waypoint entry points. Unsupported paths and ambiguous floors are still left unplotted. No live-client verification was performed.

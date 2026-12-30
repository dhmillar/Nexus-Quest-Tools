## Route continuity during temporary missing player coordinates

- Keep the prior verified world-map and minimap lines when scoped player map coordinates return an ordinary explicit nil and the current owner, signed cell, leg, floor, published route and small movement remain positively verified.
- Treat the hold as display-only and withhold route distance until normal coordinates return. Changed or invalid authority, actual removal and malformed position values still withdraw the route.
- Reduce temporary allocation in the live waypoint/terrain read path without caching native proof or weakening both route validation passes.
- Offline exact-build replay verified the specific cause and lower modeled allocation; live gameplay and FPS confirmation remain pending.

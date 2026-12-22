# Nexus Quest Tools 1.5.2133

## Local walking routes in Stormwind

On WoW Forever 1.60.1 build 71542, NQT can draw short outdoor Alliance routes on the minimap and world map in part of Stormwind. Newly placed Blizzard pins take priority over the selected quest. With no pin, a selected quest can qualify if it has one unfinished objective and its native coordinates agree.

**Approach only** means the line ends at the nearest verified point on a path in the pin's grid cell. The final walk to the yellow pin is unverified. NQT leaves Stormwind pins on this build in place until you clear them manually.

A line needs a verified starting position, floor, and connected path. Routes can be unavailable on bridges, indoors, outside the covered area, during travel or combat, or when nearby paths are ambiguous. Coverage is limited to one terrain tile and short routes. No additional addon is required.

The route and map painters passed offline replay with simulated client coordinates. In-game behavior remains unconfirmed.

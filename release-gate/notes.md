## UI performance

- Group roster changes no longer repaint unchanged nameplates. Newly eligible plates and recycled unit bindings still refresh.
- Quest Search uses an index for alternative quest requirements when calculating XP totals. Search order, totals, and prerequisite evidence remain unchanged.
- XP percentage text skips redundant updates and clears its old overlay if the game swaps bar layers.

Cloud Lua tests passed on modeled clients. No claim of live frame-rate or memory gains; walking route coverage is unchanged.

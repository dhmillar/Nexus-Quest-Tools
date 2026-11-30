# Verified route and quest coverage through 1.5.596

This follows the [1.5.586–1.5.590 replay audit](blueprint-progress-590.md). These counts are exact replay inputs, not estimated game-wide coverage. Both mini- and world-map renderers are checked where applicable; the same input is not counted twice for passing both renderers.

| Release | Independent pin pairs | Previously blank pin variants restored | Previously blank quest-route inputs restored |
| --- | ---: | ---: | --- |
| 1.5.591 | 6, Hillsbrad | 24 | 2, Farren's Proof |
| 1.5.592 | 2, Alterac | 8 | 3, Harpy Lieutenants |
| 1.5.593 | 3, Stranglethorn | 12 | 3, Harpy Lieutenants standalone ready |
| 1.5.594 | 5, northern Barrens | 20 | 15, Southsea Freebooters |
| 1.5.595 | 1, Teldrassil | 4 | 18, Centaur Bracers |
| **This batch** | **17** | **68** | **41** |
| **Combined since 1.5.586** | **65** | **260** | **101** |

The existing destination coordinates are preserved. A verified nearby walking approach is not a new NPC position, a cave/floor identification, or evidence that the player has arrived. Harpy Lieutenants gained separate native and standalone ready-state proofs. Standalone ready-state routing for Gazlowe and Regthar remains unresolved; passing their active quest routes is not evidence that their ready routes work. Tanaris to Un'Goro and stacked-floor routes still require matching traversable evidence and reliable floor identity before they can be marked covered.

The Level Guide now uses verified per-quest native XP when available and keeps native failed quests visible in the saved Journey while excluding them from actionable steps and XP rankings until they are retried. These behaviors passed automated fixtures, not in-game play. Quest data still distinguishes source identity, portrait, and eligible drop-rate measurements: evidence for one is not evidence for all three.

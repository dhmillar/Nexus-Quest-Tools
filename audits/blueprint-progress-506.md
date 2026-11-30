# Blueprint implementation: quest sources and route gaps, v1.5.506

This batch contains no Level Guide changes. The Journey overhaul is a separate unreleased workstream.

| Workstream | Reproduced gap | Accepted result |
| --- | --- | --- |
| Riverglades route network | Two dry contours near Farholde were missing through the native map-pin caller. | Added two independently witnessed reciprocal corridors for Alliance. Four exact replay paths recovered through both map views. All four paired hostile Horde refusals remained unchanged. Build, projection, floor and faction controls still gate the shortcuts. |
| Standalone quest routing | The Fare of Lar'korwi and A Revenge Now Bitter routed with native markers but their exact active objectives lacked the equivalent bundled destinations. | Added the existing Threshadon Carcass collection and Felflick dialogue as typed route targets. Six standalone runs route on both map views; six native positives survive and 12 mismatched/completed objective runs draw no route. |
| Quest-log objective sources | Exact world-object acquisition sources lacked labels. | Filled 20 labels across 14 quests. Three groups share a label across multiple valid templates and therefore do not return an arbitrary object ID. No drop rates or coordinates were inferred from those labels. |

The [Farholde proof](riverglades-farholde-proof-506.json), [unique pickup evidence](object-pickup-sources-506.json), and [multi-template pickup evidence](multi-object-pickup-sources-506.json) are separate from the packaged game runtime. The [blueprint](route-coverage-blueprint-2026-11-29.md) and [gap review](quest-route-gap-review-2026-11-29.md) retain the original measured denominators. These results are targeted replay coverage, not evidence of game-wide completion or live PvP safety. There are no quest database addon dependencies.

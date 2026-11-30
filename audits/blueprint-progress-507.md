# Journey overhaul and blueprint follow-up, v1.5.507

Open **Level Guide** to land on **Journey**. **Next Action** distinguishes verified pickups, held objectives and ready turn-ins. **Track next** or a row's **Track** is explicit and only available for a verified target; an existing user pin or other active tracking stays intact. Recommendations are read-only. The guide does not accept, turn in, or move for the player. Missing objectives or unsafe floors do not manufacture directions.

**Best areas** compares independently confirmed steps in zones and dungeons with verified and estimated XP separate. **Preview** is read-only and **Browse** opens the regular location list and map. No candidate falsely consumes a quest-log slot in a different area. Balanced, Quick and XP change ordering, not eligibility. Build a per-character journey to keep its order, then Resume, Rebuild, Skip, Undo Skip or End explicitly. A full quest log blocks pickups, not held objectives or turn-ins. Existing For You, Zones and Dungeons remain usable.

The guided sequence module adds historical hints for Tirisfal, Durotar and Farholde, never offers or coordinates without an independent current signal. The regular guide accepts a positive in-person offer even when local prerequisite history has not loaded, but a map preview does not override missing prerequisite evidence. See the [sequence fixtures](level-guide-journey-sequence-evidence.json). No claim that every level range has an authored sequence.

Routing also gains a signed dry Camp Mojache bypass. Both directions use the existing Alliance settlement restriction; no straight hop across guarded ground. Compared with v1.5.506, 282 of 284 native pin replays are identical and two Alliance cases recover. In the separate local cell matrix, 54 Alliance requests recovered and 54 Horde results are identical. Both renderers pass. See [broad audit](feralas-broad-audit-507.json), [local cell audit](feralas-scoped-audit-507.json), and [physical proof summary](feralas-bypass-proof-507.json).

Three Questie-independent objective portraits and actions now resolve: Elaadrin, the Dead Cultist, and the exact roadside Valennia. These are noncombat interactions; no drop rates or encounter coordinates were invented. See [first two objective proofs](quest-objective-portraits-507.json) and [Valennia's proof](valennia-objective-507.json).

Verification uses native API replay, actual Lua frames with mock widgets across three sizes, and the real route consumers. This is not a live client playthrough or a claim of global route coverage.

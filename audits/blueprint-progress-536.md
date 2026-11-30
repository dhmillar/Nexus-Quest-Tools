# NQT coverage checkpoint 1.5.536

- A saved Journey now accounts for the exact number of remaining quest log slots rather than simply checking whether it is full. Verified pickup offers reserve slots in the current plan order; held quests, pending prerequisites, unavailable offers, and skipped steps never use one. The exact Stranglethorn chain case reproduces two offered pickups for a single remaining slot in the old release. The fix keeps plan membership, existing pins, and actual character progress unchanged.
- A signed dry connector reduces one exact Silverpine shoreline waypoint pair from 577.083 to 81.467 yards. It applies only to this pair on the correct build; both factions, both directions, the exact clicked pin, and both map renderers were verified. Neighboring routes, shifted pins, wrong floors, protected crossings, and the separate unresolved mainland corridor are not replaced.

Exact release archive: all 340 Lua fixtures passed.

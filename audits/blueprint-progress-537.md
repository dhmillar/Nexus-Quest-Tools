# NQT coverage checkpoint 1.5.537

- A saved Journey can continue a confirmed pickup from a verified alternate NPC in the player's new location. Exact Tabetha's Task (#2861) reproduced this when a 3-player Dungeon plan traveled from Orgrimmar to Undercity and back. The correct local offer wins when both cities appear in the native census. Remote leads, skipped steps, Dungeon opt-outs, manual waypoint ownership and the saved roster remain protected.
- Two exact Horde map-pin pairs in Feralas use a signed local contour. Tested paths shrink from 1,492.900 to 1,328.130 yards and from 1,803.114 to 1,651.533 yards on both maps and in both directions. The independent 142-row shape replay changes only these four directed Horde cases. Alliance paths remain unchanged; no permission through Camp Mojache was added. Malformed database scope, shifted pins, old builds and blocked terrain do not take the shortcut.
- Westfall #155 now gets three isolated signed walking approaches for the ready Defias Brotherhood hand-in. Native and standalone routes are 130–174 yards in the controlled pairs and stop 11 yards from Wiley the Black without replacing the NPC's pin. Existing approaches and unrelated manual/guide pins stay unchanged. Redridge #131 remains withheld due to a verified wall at player height.
- Frayed Abomination Stitching now shows the exact Ramstein portrait/source under #5166 and #7485. Unrelated quests, item mismatches, and unconfirmed percentages are unchanged.

The open-dialogue case is included: a confirmed local NPC with no local native POI no longer inherits a remote cached giver. An uncorroborated actor gets its real display name and chart, but no invented coordinate or tracking endpoint.

## Questie-off catalog census on this candidate

Replayed the standalone resolver over all 5,600 bundled catalog quests. For 1,021 nominal kill pairs, 903 resolve a name and 896 resolve a portrait. For the separate 4,449 item pairs, 1,361 resolve one or more targets and 1,352 resolve a portrait (up from 1,359 and 1,350 on exact 1.5.536). Only the two intended Ramstein rows changed in the diff. These are output counts, not a defect denominator: vendor, object, hand-in, and use-only objectives do not all need a mob, and missing rates are counted separately.

Exact final release archive: all 344 Lua fixtures passed.

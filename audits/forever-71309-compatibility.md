# Forever 71309 walking route compatibility

The installed Blizzard client was read without launching the game. Its build was 1.60.1.71309. The collision atlas was rebuilt using that client's tile and model assets, with its own Map and liquid tables. All matched the archived terrain used by NQT. Worlds / tile counts: 0: 736, 1: 988, 2991: 72. For each tile both navigable surface links and collision walls were byte-compared after decompression. A catalog or map-table mismatch is not approved by this change.

Route replays on the new build matched all 2,724 existing outcomes across 12 zone cohorts, including 2,345 rendered routes, exact destinations, arrival and blocked cases. Scrimshank outdoor staging requires the current matching native item or objective identity on 71309. Native quest state, map and faction checks are unchanged. Unknown future builds still fail closed. Other systems with build-dependent evidence, such as quest hand-in approaches and future Level Guide XP thresholds, retain their own guards.

This is offline regression coverage, not a live gameplay claim or full route coverage.

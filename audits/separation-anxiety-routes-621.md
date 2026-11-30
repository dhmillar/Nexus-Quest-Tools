# Separation Anxiety: standalone routes for its two distinct item objectives

Originally validated against sealed v1.5.619 ZIP and independently recomposed with the v1.5.620 route runtime. Replays mocked precise game API inputs and used the real NQT quest resolver, walking engine and both map drawing paths, with direct fallback off. No game interaction, new graph links, or production files.

Efficient Games (https://efficient.games, CC BY 4.0) recorded the two actual progress events on 70959 (objectives SHA `d04a7715b3b23013bf546075e3a97d4063c4db7323fad3f4deae77d96567b47c`). The observed 70959 and 71139 Forever quest catalogs agree about both exact records (respectively SHA `7d462939d968f129ca05346867b668f05d9e9326a0ea57476781058bff60a97f` and `8048fa65bb8ac0ec088b47a6fcd2ee000df05664535ab32a49a52dd80ca6994b`). The current observed native giver/receiver is Huntsman Markhor, Horde. The two targets represent distinct objective item progress, not a general objective count or proximity guess.

| Quest 7849 | Pinned chart 1425 objective, world 0 XY | Signed floor |
|---|---|---|
| Huntsman Malkhor's Skull, item 19069 / objective 383844, count 1 | .5865/.6470; -194.0, -3832.9 | Fine bare exterior Z 238.351, compact Z 238 / dry group 13886. No wall rows. |
| Huntsman Malkhor's Bones, item 19070 / objective 383845, count 1 | .6213/.7526; -465.0, -3967.0 | Fine bare exterior Z 203.212, compact Z 204 / dry group 13732. No wall rows. |

Signed 71139 native tile world 0 39_32 nav SHA `73d94b6232a586630562ba4b5be4a527746ce9bce5d784d44fd23ef409fb6700`, wall SHA `15a471db32fadfc231d1a712fa0ce3a8721c5ba77e020ed846edfbb405620eb1`. All test origin witnesses are from ordinary bare columns with aligned coarse/fine heights within 1.75 yd; the fixture stores controlled XY/Z and no private character information.

- **Restored:** Three Skull origins and four Bones origins on the corresponding connected floor, Horde. With zone and parent viewport each, 14 standalone blanks before become 14 rendered route replays. Both actual Lua surfaces draw full terrain paths identical to the paired native target route at every vertex and cumulative distance. Skull 63.682–121.334 yd; Bones 128.495–286.333 yd; one or two callbacks, not client frame timing.
- **Still unavailable:** Five differently connected signed floors around Skull and four around Bones (18 replay/host cases). Existing native resolver remains unreachable for those origins. With two correct bundled targets, those same standalone tests change reason from missing objective to unreachable but remain blank on both maps. No cliff, phase or terrain safety condition relaxed.
- **Controls:** Swapped order of two same-count objectives, exact ID-only and record-only, explicit conflicts, completed/unheld, wrong/unknown faction, instance, synthetic hostile guard, correct local destination when both are still unfinished, and unrelated player pin precedence. No assertion of cross-layer walking, route optimality or game-wide completion.

# NQT coverage checkpoint 1.5.540

- Fixed a Journey timing gap when the game has accepted a quest but not yet supplied the new held log row. Stale Track or Map does not resurrect the pickup route; an explicit local Rebuild retains its already-saved task until the real log arrives. Verified exact Tanaris quests #8366 and #8365 through gossip, acceptance, Rebuild, objectives, turn-in and abandon/re-offer, with one full census for explicit action and no native pin writes.
- Badlands #711 now walks to the selected real Lotwil Veriatus hand-in from a verified signed dry origin. Both actual renderers draw; measured 476.163 yards for the native destination and 464.906 yards for the verified standalone destination, with no destination replacement. The other ten replay rows and wrong-height/phase/build and unrelated pins remain guarded.
- My Little Friends (#93176) shows the exact Arbor Tarantula, Hay Weevil and Flesh Picker portraits. These are capture targets, not attack-macro, item cast, or drop-rate instructions.
- Darnassus: tested all 36 Nearby Services categories and added authenticated staffed barber Teuren Vineshade. Corrected Alassin's stable waypoint from 35.0/11.0 to approximately 39.3/10.1. Existing Fishing and other verified categories are preserved; no unverified trainer, auction or flight pin was added.

Exact release archive: all 350 Lua fixtures passed.

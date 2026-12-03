# OpenMap 0.8.16 quest pin click regression

NQT gated its read-only quest focus hook to OpenMap API version 5.
The new API version 6 preserved the stitched quest pin click behavior
but did not pass NQT's version gate. In a replay of the tagged API and
Quests module from the actual WoW Forever OpenMap 0.8.16 source
(fa2df50540b31a25c8b4e5ae632e3edc444b2932), clicking an accepted, unwatched
quest still zoomed OpenMap in but did not update NQT's local route focus.

Allow the same hook for API 6 only, in addition to API 5. Replay of
both actual OpenMap tags passed, as did the standalone contract. The
verified cases include unwatched quests using only NQT's local focus,
watched quests retaining the original OpenMap behavior, reused pin
identity, in-combat/modifier/disabled/unknown quest exclusions, and
untested API version rejection. Neither adds nor removes Blizzard
quest watches or changes OpenMap's click action. All tests are
controlled replays, not a game UI session.

# Exact Barrens return routes to Thork (Forever 71139)

Ready quests #871 (Disrupt the Attacks) and #872 (The Disruption Ends) both
name Thork at the Crossroads in the native quest objective text. The current
verified giver/recipient catalog identifies the same Horde NPC #3429 and
Barrens map 1413 on both. For four exact, already witnessed dry approaches
to the same endpoint, the signed route selector unnecessarily required only
the original quest ID. The route already worked as an exact map pin and for
that original quest.

The compact fix reuses only these four signed origin/target pairs for both
ready quests, with no data expansion or arbitrary proximity match. Test
paths were 998.946, 539.687, 527.771, and 756.455 yards. In the native ready
POI replay, four of 24 faction/origin/quest combinations recover previously
missing lines on both maps; the other 20 results are unchanged. Existing
exact floor, client build, current quest phase, faction, dry ground and
indoor/instance restrictions are preserved. No new coordinates, generic
shortcut, route database payload, or waypoint mutation. The different
rounded reference in #854 is not promoted. These are packaged replays, not
a live telemetry claim.

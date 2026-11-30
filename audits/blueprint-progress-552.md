# Blueprint progress: 1.5.552

- Level Guide no longer drops a real local quest offer when switching from the NPC's Gossip/Greeting list to the visible native Accept detail. The exact dialogue and NPC token prove current availability on the chart, not a coordinate: any route point still requires an independent same-chart, same-actor native pin.
- A real McBride quest (91758) reproduces the bug with no map start POIs. The guide retains one eligible quest and its known XP, then retires the offer on close, decline, acceptance or completion as appropriate. Hidden/unreadable/mismatched details, party shares, disabled quests and different-chart/wrong-actor points do not become actionable. No accept, movement or pin writes.

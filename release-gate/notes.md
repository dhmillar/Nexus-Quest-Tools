## Level Guide performance
- A refresh now reuses verified quest-giver map information during that refresh instead of repeatedly asking for the same zone. Unknown or restricted results are not reused, and nothing is retained between refreshes.
- Four paired offline Dungeon Guide scenarios made 235 to 434 fewer map reads on the measured refreshes, with identical quest status, recommendations, Details, Chain and waypoint behavior. Idle work remained zero in those tests. No live FPS measurement or change to routing.

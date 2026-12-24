## Nexus Quest Tools 1.5.2340 — Forever

- Level Guide: recover carried quest starters after a temporarily unreadable bag layout. Do not retain a partial bag-size census, including for shared native phase items; normal refresh can recover when all bag sizes become readable.
- Party announcements: preserve queued confirmed milestones through redundant roster updates and slot reordering only with a positively unchanged public membership; discard queued messages when membership changes or becomes unreadable, including before a delayed send. Party-progress setting remains independent.
- No new game actions, routes, quest rewards, or native marker changes.

Offline validation: 2,340 carried-starter checks (1,380 failed on the prior release), 840 announcement lifecycle checks (100 failed on the prior release), 261 retained exact party assertions, and 117,358 packaged route/Journey assertions across 14 applicable suites. 136 Lua 5.1 modules compiled; 161 files verified, deterministic archive and reversible three-file patch. Live game verification remains with the player.

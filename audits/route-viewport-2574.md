# Route viewport continuity — exact 1.5.2573

Baseline Route.lua SHA256 fc0c6488a64813ab46909fb06f45d8e974b5938d7654e1601c2d4e8585d0efb3 and WorldRoute.lua 83767b43769ddde9853f0b7ee5da5dd37c393a049faed008cdf65f20de67d23b. User says existing routing still flashes; actual live route not inspected. Cloud-only fixtures, no live game access.

## Proven defect
Exact .2573 real AT.InitQuestRoute and AT.RefreshQuestRoute with both old banks on valid stock and OpenMap-owned visible surfaces: old 3 minimap/3 world strokes were reduced to 3/0 while same quest's valid new walking path was being staged but native ScrollContainer:GetRect returned ordinary unavailable. The actual WorldRoute.lua viewport branch (around line 5517) calls suspendWorldProjection("world-map viewport geometry unavailable"); the world withdrawal guard in HideWorldQuestRoute failed to include that exact transient reason. It revoked the two-surface transaction and erased the prior world route before the next generation had been shown. Add only that reason to the existing guarded path: retain old physical pair only if ShouldKeepQuestWorldInk verifies the prior presentation owner and HasWorldRouteBank verifies the current actual visible surface. No geometry inferred, no old route reused after positive chart/owner withdrawal. Route.lua unchanged.

## Comparators
Shortest Path Forever 1.51.3 local available UI/Route.lua lines 257–270 writes native line and underline endpoints, reuses shown strokes and retires excess only after new render. Independently stable NQT Gatherer GatherRouteOverlays.lua lines 59–77 updates reusable line banks and only retires surplus after layout. No donor code copied. Existing Gatherer regression passed 18 mapped zones,22 paths,1361 vertices independently.

## Gate with reset
Initial exact-base RED in both surfaces: 3/0. Candidate GREEN initial 3/3 on viewport refusal, 3/3 on native write refusal, then successful 2/3 replacement. First adversary sequence had a test orchestration red: after a world body reveal refusal, a *subsequent* injected SetEndPoint failure was not invoked because geometry was already staged; new bank had valid complete art. Do not count that initial sequence. Reset the five-attempt count with separate clean runtimes, positive native injected-fault counters and independent successful recovery.
After reset and initial green, all five distinct attacks passed in stock and OpenMap own view:
1. Canvas GetRect missing (1 actual fault invocation per surface).
2. Canvas GetWidth missing (1 per surface).
3. Silently refused new world stroke Show (2 per surface).
4. Silently refused new minimap stroke Show (4 per surface).
5. Real packaged terrain solve 121.900yd/13 vertices to 65.613yd/8 vertices with a missing viewport (requires actual fault execution and prior banks visible).
Each first four (and initial) verified complete new 2 minimap and 3 world physical native body strokes simultaneously visible before every one of all six old body Hide callbacks; all 180 moving full refreshes per surface with 60 planner gaps had zero blank native transitions; 9.9/10.1yd corridor, explicit chart/owner loss, close/reopen passed. Actual terrain retained its old pair through the injected viewport failure and accepted solved replacement.

Runtime SHA256 d31a7def6fa19b51c3ea38e1c030142d59ad56e058fb8a48e4e5708b2685c6a4, test fixture 657d82b866ab7650b52ac50a2457e47f2f489561f2da0050adcd982fe4a06350. Both exact runtime files loaded on ordinary API/frame adapters; there is no claim of live user client confirmation. No publish/install, user PC/process/client/SavedVariables opened.

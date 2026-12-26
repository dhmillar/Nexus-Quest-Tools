# Nexus Quest Tools 1.5.2376 — WoW Forever

## Performance and navigation
- Removed obsolete survey data from the current client build; approximately 28.6 MB less retained Lua memory in the offline benchmark.
- In-flight walking computations now rest while travel is active. Confirmed taxi or flying state uses light checks and resumes normal routing after landing, a new map or an explicit update.
- Automatic proximity ranking pauses during flight and resumes on landing. Offline: 201 to 13 full route refreshes and 40 to 0 automatic proximity scans per minute.
- Released unused decoded walking and cave caches when flight begins; removed straight-line routing fallback. No walking route is drawn through terrain when a path cannot be established.
- Improved exact current cave objective matching for Goldtooth, Supervisor Fizsprocket, Fizsprocket's Notes, and Stormrage Barrow Den relics, including stale markers and native interior chart targets.
- Added 28 source-backed flight-time itineraries and corrected flight timer recovery.

## Nameplates, bags and character
- Fixed friendly health bars reappearing through native nameplate refresh, changed health-bar hooks, and recycled frames.
- Named friendly-pet display now suppresses unlisted other players' pet bars, while preserving the player's own enabled pet display and configured matches.
- Improved quest-item tooltip, badge and trainer notification recovery. Stale item advice is hidden, and updating trained action-bar spell ranks still requires the player's affirmative click.
- Improved Gatherer recovery, character stats, quest countdown and party-tooltip timers.

## Level Guide
- Corrected additional class and faction quest identities and zone attribution, and excluded inaccessible or inactive event opportunities from current rankings.
- Updated 501 exact current-build reward records, including two previously missing reward records and Return the Statuette item choices.
- Current quest, reward and route updates retain separate future XP and optimal-current XP forecasts.

## Offline verification
- 20 functional modules updated; 419 package files and all 374 Lua 5.1 modules checked.
- 13 integrated terrain-routing regression suites, 13 friendly-nameplate scenarios, 10 pet-filter scenarios and a 140-player/14,000-health-event stress regression passed in offline mocks.
- Actual WoW client not accessed; live memory savings and frame-rate improvement require player testing.

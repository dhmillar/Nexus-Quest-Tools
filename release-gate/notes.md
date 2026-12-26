# Nexus Quest Tools 1.5.2397

- Added **Show in Quest Search** to quest right-click menus (NQT tracker and supported native quest-log/tracker menus). Select it to open the selected quest directly in Quest Search, including its full recorded quest chain and existing details. This is a browsing action and does not change tracking, accept a quest, or create a waypoint.
- Gatherer: restored the intended cyan-capable glow, core, and highlight layers using the bundled high-definition marker art, with the same shapes and settings. Preview updates recover from delayed draw readiness, scaling, or positioning instead of leaving a blank preview. Existing HUD styling, visibility settings, and supported targeting behavior are retained.
- Party quest completion: handle the native quest-completion event and valid current party chat category more reliably, preserve completion through brief native readiness, combat, and send-spacing transitions, and retain duplicate prevention and rate limits. Messages remain restricted to the current positively identified party and existing enabled settings; unknown or restricted party/quest state is not treated as permission to send.

Offline tests only; actual in-game behavior still requires player confirmation.

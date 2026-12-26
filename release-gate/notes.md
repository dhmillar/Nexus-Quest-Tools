# Nexus Quest Tools 1.5.2381 — WoW Forever

## Nameplates and NPCs
- Friendly player and pet displays now coordinate exact native pooled-nameplate ownership and a single shared visual observer. A reused plate no longer retains another NQT display's old mask or creates additional hooks on every ownership cycle.
- Names-only mode can recover its selected native display preference after a fresh session resets it. Later deliberate changes from another owner are respected instead of repeatedly overwritten.
- Friendly NPC compact captions recover ordinary missing native font metadata with NQT's own font and use the existing lower compact-caption position. Native health/level artwork is suppressed independently where exact ordinary NPC ownership is available, without covering quest punctuation, vendor icons or unrelated native artwork. Native names are retained when a drawable replacement is unavailable.
- The NPC update watcher repairs refused or lost update registration using bounded work, including crowded and recycled nameplates.
- In selected NQT nameplate mode, the optional native soft-friend cursor icon no longer competes with the normal overhead quest punctuation. The preference is restored when that mode is disabled, respects deliberate changes and gamepad accessibility, and does not change enemy or object cursor settings, quest map pins, or vendor placement.

## Flight timer
- A real taxi boarding observation can now start the timer promptly even if a booking or control event was missed. Native TakeTaxiNode and exact current Forever FlightMap pin-click observations cooperate to preserve the booked itinerary, without making any booking themselves.
- Measured or learned timings are shown only for correctly identified routes; otherwise the timer shows honest elapsed time. New flight boards can recover previously refused native hooks and failed update registration. Timing records and speed-perk handling remain intact.

## Route navigation
- When a native manual pin is cleared, its old route, directional guidance and transit display retire immediately. Late callbacks and stale native waypoint objects cannot restore the cleared route. A genuinely new pin or eligible auto-tracked quest can take ownership.
- Auto-tracking handles transient map-chart availability safely and rejects wrong-map/transitional quest markers. Brief chart interruptions keep a valid existing walking solution privately without displaying stale geometry or rebuilding it unnecessarily.
- Verified Freewind Post east and west lift approaches are supported across distinct ground levels in the same zone. The player boards the lift manually; actual ground position determines subsequent walking guidance. No invented ride timing or off-floor path is shown.
- The transit planner checks another valid directed itinerary if the fastest expected flight cannot conservatively beat a verified walking journey. Existing safe choices and unknown-data behavior remain intact.

## Level Guide
- Corrected 73 source-backed quest transfer/payout locations, 19 signed prerequisite relationships, seven faction identities and 462 current build XP evidence records.
- Corrected native prerequisite completion checks when a recorded quest is complete but aggregate history does not report it. Newly eligible chain work uses its actual remaining XP and estimated time; wrong-faction or purely city-referral payouts no longer distort outdoor leveling rankings.
- The guide still ranks the currently feasible remaining XP and XP/hour for the character while displaying separate all-level totals.
- Trial of the Lake now shows reported underwater search locations for the moving bauble chest, followed by the fixed shrine use location and Tajarri turn-in when appropriate. Search markers are not a guarantee of an active chest or a swim path.

## Other reliability and performance
- Quest HUD repairs refused or lost native event registrations for reputation, skill/camping and hand-in equipment display, using bounded watcher recovery without modifying Blizzard's tracker.
- The player XP bar retains an inaccessible ordinary label draft instead of repeatedly allocating new artwork. Normal tracking, settings and world transitions are preserved.
- Existing Gatherer, kill widget, item rewards, character statistics, Smart Buff, action-bar rank upgrade, nearby services and flight-route timing features are included in regression testing.

## Quality assurance
- Tested the exact release archive against prior feature regressions and new actual-source native mocked lifecycle tests, including shared NPC/player/pet ownership, native pin retirement, early flight display, measured-flight data and directional cave/bridge/lift route behavior.
- All 419 package paths and 374 Lua 5.1 modules are validated. Actual WoW-client behavior must still be confirmed by players.

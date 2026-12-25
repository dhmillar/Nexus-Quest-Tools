# Nexus Quest Tools 1.5.2374 — WoW Forever


## Quest-item advice and trainer updates
- Bag tooltips now display a compact “Do I need this?” recommendation with the related quest, status, and reason for keeping the item. Active quest items, reusable travel tools, and unfinished functional precursor items are protected by clear keep advice. Items with incomplete evidence remain Maybe; nothing is automatically sold or deleted.
- Trainer purchases now wait for newly learned spell ranks to settle, including a late spellbook update after the trainer closes. One Yes/No prompt offers to update all eligible action-bar spell ranks. Clicking Yes updates only confirmed eligible slots; No leaves them untouched. Combat, ambiguous ranks, stale action slots, and unrelated actions are handled without bypassing native protections.
- Updated the browser demo with the item-recommendation tooltips and trainer Yes/No interaction. Simplified the public credits and packaged description to recognize community inspiration while retaining required data and license attribution.
## Level Guide & quest planning
- Expanded current Forever objective coverage for 2,445 source-matched quests (2,216 item-objective and 229 explicit monster/mixed-objective records). Exact incomplete native objectives no longer inflate currently feasible XP or timing; unavailable or ambiguous information is not treated as confirmed progress.
- Corrected five specifically documented quest-chain prerequisites so later quests stay deferred until the earlier work is achievable or genuinely completed. Total potential XP is preserved; current optimal XP and time reflect progression.
- Fixed reward upgrades for dungeon quests attributed to a pickup or hand-in zone as well as the dungeon location. Researching the Corruption now appears in the appropriate Darkshore and Ashenvale reward comparisons, using the actual current quest rewards and existing gear/class checks.
- Independently checked current source coverage across 5,604 catalog IDs, 4,336 exact current core/reward records, and 130,504 numerical XP results. Actual quest completion times and unavailable native or source data are still not invented.

## Routing & transport
- Stabilized closest-quest auto-tracking through short missing-point gaps, preserving the selected target rather than jumping to another quest. The route can recover when the original target becomes available again.
- Improved manual pin and tracked-route floor/chart identity, cached walking-path reprojection, and route trimming without unnecessarily solving terrain again.
- Added reciprocal native location checks to walking-cost calculations to prevent false zero-distance, incorrect disconnected-world results, and costs from contradictory current-player coordinates.
- Restored route/optional-flight comparisons when missing native speed or ground-provider inputs become usable. Unsupported flight estimates remain hidden; no invented full-journey timing.
- Rechecked actual source routes and walking costs for Bloodhoof, Southfury, Goldtooth's cave and roof detour; supported paths are preserved. Audited FlightTimerClassic against current taxi data: all 291 eligible directed current taxi paths already have nominal estimates; unsuitable older transport/quest/battleground entries were not imported.

## Nameplates & Gathering
- Native quest-marker visibility now depends on an actual currently drawn ? or ! and ordinary access. Restricted or non-drawable stock art is not suppressed; existing valid nameplate placement remains in use.
- Improved friendly, corpse-loot, threat and Next Mob display recovery from incomplete native updates, recycled frames and momentary unavailability.
- Gatherer now verifies its actual marker artwork, recovers from cleared or refused texture changes, and avoids extra allocations during stationary refreshes. Existing glow/styles and profession behavior are preserved.

## Widgets, character & other reliability
- Kill-to-Level widget recovers a missed target-change event and updates the current monster's estimated XP per kill. Existing square/circle artwork, sizing, XP model and learned XP behavior are unchanged.
- Character Stats retains readable weapon/modifier groups when the lower panel cannot display, then restores the normal split when it can. Smart Buff's ordinary event recovery preserves the existing self/party Thorns preference.
- Nearby Services search and Dungeon Finder rows cannot act on a recycled visible identity that no longer matches the current entry; valid clicks, service waypoint logic and existing contact authorization remain unchanged.
- Improved Hunter deadzone, ammunition and vendor reminders; flight countdown widget construction; world-map coordinate display; quest-leftover artwork; writ indicator; macro mob tooltip; and startup recovery without extra polling or gameplay automation.
- Class quest visibility and filtering were independently retested; no additional source change was needed.

## Interactive demo
- Updated the visible widget and character presentation to match the current addon, plus selected route, quest progress, and dungeon reward examples. Exact quest/reward identities are used; illustrative browser gear and travel examples are explicitly sample-only.

## Verification scope
- Offline fixture execution only; real client behavior is for the player to test. Historical fixtures with outdated mock or source assumptions were retained as evidence and corrected in separately identified tests rather than counted as passes.

## Verification
- 419 exact paths; 374 Lua 5.1 modules compile. 893 actual offline fixtures and 1874455 assertions passed.
- Deterministic archive, reversible patch. No actual game or SavedVariables accessed.

# Nexus Quest Tools 1.5.2351 — WoW Forever

## Level Guide
- Forecast reachable quest-chain XP dynamically; account for prerequisite time once, faction/race/class/level restrictions, completed quests, carried materials and verified prerequisite order.
- Rank zones by feasible XP rate and next-level coverage, with current and later payouts separated; exclude cities as leveling destinations while preserving quest-chain XP.
- Correct chain eligibility and timing across Darkshore/Ashenvale, Silverpine, Arathi, Hillsbrad, Blackrock Depths, Uldaman, Wetlands, Dun Morogh, Stranglethorn, and six racial flight-training series.
- Preserve explicit uncertainty for unassigned random branches, missing source data and unsupported time estimates. Forecasts do not create a pickup or route.
- Refine the level-guide atlas and preview: reveal supported chart art, handle cold or delayed map data, display travel estimates and material requirements, and refresh the plan dynamically.

## Interface and compatibility
- Defer XP-bar and quest-tracker native presentation changes until Blizzard's Edit Mode layout pass settles; restore native presentation while editing. This is a compatibility mitigation for reported new-character Lua warnings, not a confirmed resolution of every Blizzard/third-party warning.
- Avoid overlapping minimap labels and improve route/flight refresh, gear and weapon-skill settling, gathering markers, kill-to-level cleanup, and NPC service overlays.

## Verification
- All 171 package paths preserved; 143 Lua 5.1 files compile.
- 117,377 retained, 9,673 focused and 31,928 extended offline assertions, 17 module suites, 12 full-catalog character profiles, and feature-specific red/green and UI tests passed.
- No live WoW client, SavedVariables or saved Edit Mode layouts were accessed. No Questie code or layout changes.


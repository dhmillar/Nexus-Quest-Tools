# Nexus Quest Tools 1.5.2320

## Level Guide: level projections and separate chain rewards
- Restored complete multi-level XP projections on Forever builds 71427, 71542 and 71619. The exact Wago LevelExperience data for all 59 progression thresholds matches the bundled curve on these builds. The native version, build and current XP-bar threshold must agree; unknown builds and mismatches still stop at the current threshold.
- The preview now updates the estimated level gain as the XP bar changes and displays the estimated destination level when crossing a level boundary. It describes the current-level XP total, not a guarantee of later quest payouts.
- Fixed an undercount of separate but similarly named locked follow-ups sharing an item. Exact current 71619 evidence supports two held/locked chains, including Prospect of Faith (+3,150 later XP) and The Black Shield (+280 later XP in the tested profiles). Nine independently validated prior-build 71542 pairs are supported. Current held reward and later reward remain separate; unconfirmed, completed, disabled, ambiguous or unsupported rows are not promoted to actionable quests.

## Leveling preview polish
- Replaced remaining tilde estimate labels in Level Guide previews, plan cards, dungeon dossiers, and chapter details with explicit, shorter estimated/reference labels.
- Catalog XP is clearly distinguished from confirmed plan XP, and estimated zero, unrecorded earned XP and actual game-reported XP remain distinct. No eligibility or map/route authority was added.

## Verification
- 10,709 offline assertions including controlled baselines: 9,979 curve cases; 114 plan-board checks across three widths; 56 dungeon dossier checks; 18 actual Top 10 preview/XP refresh checks; 181 chain-census and scope guards; 16 area-browser checks; 345 packaged routing checks.
- All 136 Lua 5.1 modules compiled, deterministic reversible 161-file archive. No actual WoW client or SavedVariables access; in-game behavior remains for player verification.

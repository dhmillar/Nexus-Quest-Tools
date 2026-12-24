# Nexus Quest Tools 1.5.2338

## Quest Search and chain XP
- An exact zero-XP native dialogue reward is now shown as 0 XP for a confirmed current offer, rather than excluded or confused with missing data. A confirmed current nominal-zero forecast stays explicitly estimated. A generic API zero, expired or conflicting evidence, and older-build data are not substituted for a confirmed reward.
- Both the filter and connected-chain headers show when the displayed XP subtotal is partial. The tooltip still distinguishes game-reported, estimated, catalogue reference and unknown rewards. A completed zero-XP contribution is retired exactly once. No new acceptance, routing or leveling rank authority is added.

## Kill-to-Level widget
- A repeated group-roster notification while positively solo no longer discards the current XP-per-kill calibration. A real group or context change still clears samples safely; same-size groups can have different members and shares.
- A single cancellable timer now expires a visible old estimate even without another target or XP event. New samples replace that timer, and disabling the widget cancels it. The square/circle appearance and existing matching rules remain unchanged.

## Verification
120,617 focused offline assertions: 1,916 Quest Search reward/visibility/guard checks, 1,343 Kill-to-Level event/state/expiration checks, and 117,358 package assertions over 14 recovered applicable routing/Journey tests with baseline parity. All 136 Lua 5.1 modules compile; deterministic 161-file ZIP and reversible four-file patch. No actual WoW client or SavedVariables access.

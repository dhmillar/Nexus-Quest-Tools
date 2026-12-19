## Character panel
- Restores the equipped weapon skill readout on WoW Forever build 71542. The Weapons section updates when you change weapon types.
- Keeps previously loaded custom stats and enchant/scope labels visible during combat, including when reopening the Character window. The display is read-only in combat. If an equipment slot can't be verified, its old label is cleared rather than shown on the wrong item. Open Character out of combat once after logging in or reloading to initialize the display.

## Level Guide, Rank Quest and Town Services
- Refreshes a manually previewed Top 10 zone after a level change.
- Shows a next-step hint for Nekrum's Medallion when the hand-in is verified on the same character.
- Stops requesting pickup and objective details for two completed dungeon quests while retaining history and rewards.
- Keeps the selected dungeon visible during an incomplete quest-log refresh without presenting stale actions.
- Keeps the last Town Services results visible when your position is unavailable, without showing stale distances or allowing stale routes.

Validated in offline regression tests. This release does not restore general walking routes on newer Forever builds.

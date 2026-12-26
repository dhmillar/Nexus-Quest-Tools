# Nexus Quest Tools 1.5.2395

## Routing and performance
- Keep a valid walking route visible while a replacement is being calculated, and preserve the correct destination when a stale request finishes. Trim the route as the player travels, without rebuilding the entire line for routine progress.
- Corrected route ownership and cancellation during travel, map changes and destination changes. Existing cave/bridge routes and native map pins retain their normal behavior.
- Reduced unnecessary allocation and redraw work in route rendering, walking-data checks, quest tooltips and other repeated UI updates. No automatic movement or straight-line walking fallback.
- Dungeon minimap docking now releases its own saved layout when leaving the dungeon or closing the map. It waits safely when visibility or combat permissions cannot be confirmed.

## Quest tracking and Level Guide
- Improved class-quest prerequisites for the Shaman Call of Fire, Hunter Taming the Beast and Druid Power over Poison chains. Actual current offers and held quests still take precedence over forecast restrictions.
- Expanded source-supported quest objectives, contextual item instructions, summon-item steps, recorded quest contact locations and reward choices. Recorded locations are suggestions, not guaranteed current quest offers. Corrected the Scarlet Path letter quest to show the recorded Brother Anton contact for Alliance players, while keeping Raleigh’s current delivery step.
- The quest starter alert can recover when the game initially delays quest eligibility. The popup remains tied to the actual acquired item and manual use.
- Quest completion announcements now recover for eligible native-watched quests hidden beneath collapsed quest-log headings. Already-complete quests are not announced just because the addon loads.
- Improved quest-item keep/discard guidance and clickable quest-item tiles, and recovered escort warnings when valid offer information arrives late.

## Character, nameplates and Gatherer
- Improved character stat recovery in combat, including separate main-hand/off-hand attack speed when available. Last-known values remain distinct from unavailable live data. Cached item-level, enchant and gem labels can safely recover after matching item data arrives, without writing the protected layout or re-querying denied values.
- Improved kills-to-level estimates for targets without a readable identity, while keeping estimates separate from measured XP. The XP percentage returns when an ordinary temporary XP data delay ends.
- Tightened friendly NPC/pet level glyph and duplicate quest-marker handling where Blizzard exposes the matching UI elements. Removed an additional dead-corpse cast-bar display path.
- Gatherer recovers its existing marker watcher on real object arrivals and relevant profession changes, including temporarily unavailable map/skill data. No new polling loop.
- Smart Debuff restores its poison icon/glow and correct current recipient label; an unavailable or stale icon will not arm a mismatched click. The manually pressed Smart Buff macro remains independent.
- Trainer rank updates verify the exact action-bar spell and only proceed after the player's confirmation. Nearby Services guards against a re-filtered or stale row replacing a user's map pin.

## Flight timers
- Added 45 compatible previous-build directed flight estimates for unchanged native routes, explicitly labeled as previous-build estimates. The existing 35 current-build community recordings and 291 nominal leg estimates remain available; current or personally recorded times take precedence, and speed perks are handled separately.
- Improved timer startup/recovery and native booking ownership; no live arrival time is invented where the required data is unavailable.

These changes are verified in offline Lua and addon-state regression tests. Actual client behavior is still for players to verify.

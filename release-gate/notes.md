# Nexus Quest Tools 1.5.2373 — WoW Forever

## Level Guide, quest chains, and remaining XP

- The Guide now keeps supported, feasible work in the leveling forecast after a quest enters the log. For the covered fixed-kill and single-item quests, remaining work and XP/hour update from the player's actual progress. Item progress must agree with the carried inventory; a full counter without the actual ready state does not promise a hand-in.
- Corrected paid prerequisite chains, optional referrals, same-profession alternatives, faction/race eligibility, and quest-log progression for many source-backed Alliance and Horde quests. The updates cover Westfall's People's Militia and Defias chains, Unsent Letter/Stockade, Mulgore Rites and Tauren wells, Scholomance, Sunken Temple, the Plaguelands, Camping, Skyborne, and other reviewed quests.
- Reconciled shared physical quest items so the same material cannot count toward two simultaneous paid turn-ins. Improved verified multi-item hand-ins; a stale or partial native objective state cannot claim a ready payout while required physical items or objectives are missing.
- Kept capital-city pickups and hand-ins separate from outdoor zone ranking. Corrected Deadmines and other supported dungeon membership and exterior recipient information; unknown interior maps do not imply false outdoor routing.
- Actual visible current quest offers remain inspectable even when a source-only forecast cannot establish a quest's availability or timing. Corrected exact Camping profession and trainer variants and current source actor/map requirements, including capital-only trainers, eligible introductory branches and actual visible current offers. Corrected Zephras/Skyborne source-backed mixed objective readiness, class notes, faction elders, and accepted local handoff estimates without timing unknown cave, transport, or scripted work.
- Existing player progress and held quests remain visible; unsupported or incomplete evidence does not create a made-up route, reward, XP rate, or timing. All 18 character/faction leveling profiles were rerun against the final cumulative source and matched their independently checked current ranking and forecast fields.

## Walking and travel routing

- Added supported source-backed dry public approaches for Thunder Bluff's west and north lifts in both directions, and the Darnassus–Rut'theran portal in both directions. Follow the marked walking approach; use transport yourself. Actual observed grounded far-side positioning triggers a route refresh. Unknown transport duration remains unknown.
- Hardened arrival checks for stacked terrain, raised docks, and Zephras' mapped multi-layer cells. A native two-dimensional pin will not clear simply because the player is close horizontally on an ambiguous or wrong floor.
- Corrected a route liveness issue where tiny real player-position changes along a verified sloped edge could blank both world-map and minimap paths. Existing certified path progress stays visible without starting another terrain solve; the line continues from the player's actual progress.
- Improved pending-route continuation when a player moves between valid adjacent source cells. Target, native chart, source layer, and current route ownership still must match. No straight-line walking fallback or fabricated shortcut.

## Addon reliability and usability

- Hardened friendly nameplate, corpse loot, quest-giver/vendor, gatherer, threat, and next-mob visual ownership and native drawing receipts. If an NQT overlay is not genuinely drawable, stock display is restored where lawful rather than leaving a blank nameplate. Native friendly crowd mocks retain all 140 tested visible plates without redundant layout or HP writes during stationary updates.
- Improved character stats and gear, pet displays, bag item levels and locks, Smart Buff, the kill-to-level widget, player item levels, player XP, and the minimap shortcut's native receipt, deferred refresh, and recovery behavior.
- Improved the existing player-clicked SmartTarget and quest-item controls. Native scripts, state and binding receipts must be current; stale or uncertain state does not create new actions. Existing hardware-only gameplay behavior stays unchanged.
- Improved Nearby Services search clearing and reopening when the native edit box refuses to change: the visible search text and actual filter stay consistent.
- Corrected the Nexus Quest tracker and Blizzard tracker concealment/restore lifecycle. Shared headers, replaced or reparented native frames, protected/unknown states, missed native timers, and event registration recover without forced native layout changes or extra permanent polling.
- Improved portraits, Dungeon Finder's own independent panel, and temporary target sound recovery without changing the player's actions or searches.

## Documentation and browser demo

- Updated the quick-start directions to match the current settings and Level Guide navigation. The browser demo includes representative manual travel approaches, stacked-floor arrival behavior, and interactive remaining-quest-progress estimates. The demo uses sample data and does not access a character or the game client. The demo's separate staging and publication checks follow the matching official addon release.

## Verification
- 419 exact paths; 374 Lua 5.1 modules compile. 578 actual offline fixtures and 804907 assertions passed.
- Deterministic archive, reversible patch. No actual game or SavedVariables accessed.

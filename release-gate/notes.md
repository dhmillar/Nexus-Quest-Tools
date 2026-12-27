## Nexus Quest Tools 1.5.2418 (Forever)

- Minimap routing: keep the last valid route when the game temporarily cannot provide its current minimap position or shape, including the stock round minimap. Keep route ownership and destination checks; clear a genuinely invalid route. Avoid rebuilding the same route on repeated identical tracking notices and reuse only verified hidden, owned line pairs to reduce allocation churn.
- Group Finder: recover display-only leader role and location when the indexed result is temporarily unavailable. Invitation and join actions still require a valid native result and an explicit player click.
- Party quest tracking: retain positively verified watched quests under collapsed journal sections and coalesce player-quest updates so shared progress can advance.
- Quest-start item alerts: verify the current item action and visibility before showing the native click target; retry one ordinary delayed binding and retire stale offers. The configured icon size is unchanged.
- Escort warning: recheck an ordinary delayed quest ID for the same visible manual quest offer; discard stale replacement confirmations. Acceptance remains a player action.
- Level Guide: correct the Horde Scout Support / Valuable Vantages prerequisite forecast, preserving eligible-now XP and time estimates.
- Objective maps: add source-backed historical objective observations for Jarl Needs Eyes and Terror of Desert Skies. These are observations, not guaranteed item drops or spawn locations.

Verified offline against the Forever build 71619 source and native API models. Actual in-game behavior requires player verification. No enemy nameplate changes or automated gameplay.

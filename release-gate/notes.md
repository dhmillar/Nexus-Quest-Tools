# Nexus Quest Tools 1.5.2360 — WoW Forever

## Character Stats in combat
- Keep the NQT stats panel available when opening Character in combat, even if it was not previously opened.
- Keep the existing custom layout when it is already open. Update ordinary readable values on native refresh; clearly mark last-known values with an asterisk and unexposed values with a dash.
- A cold combat open uses the existing custom side panel with a read-only scrollable view. Do not invoke protected actions, alter stock frames, decode protected values, or allow editing in combat.
- Return to the configured layout and live native stats when combat ends; no cross-character cache.

## Kill-to-Level Counter
- Immediately estimate XP per kill and remaining kills when an eligible enemy is selected, using documented WoW Forever level scaling across player levels and target levels instead of requiring an initial kill.
- Account for target level, gray mobs, normal/elite classification, party context, dungeon scaling and rested XP depletion. Modelled values have the concise Est. label. Actual observed matching kill XP remains the higher-priority source.
- Known non-XP targets show No XP. Party estimates assume an eligible shared kill. Raid, unavailable/secret data or unsupported award conditions are not given invented numbers; actual server participation and other bonuses may change the award.

## Verification
- 173 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact patch.
- 195,252 offline assertions/checks. Actual Character stats panel and Kill-to-Level red/green, current native source witnesses and prior feature regressions. No actual WoW client or SavedVariables accessed.

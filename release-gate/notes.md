### Leveling
- Shows the verified local hand-in NPC for 23 ready quests across six areas when the game has not loaded the turn-in marker. No route or XP is inferred. A current dialog or verified map action still takes priority.
- After Gordo’s Task is turned in, Leveling can advance to Doom Weed when the game confirms the new offer.

### OpenMap routing
- Keeps 25 existing same-zone walking routes visible when the native API stops returning an intermediate projection but the pinned path still has independent local map evidence.
- Original route geometry, cost and pin position are unchanged. Cross-zone and uncertain positions remain subject to the previous checks.

### Flight timer
- Adds community-observed countdown estimates for three exact Horde flight directions on Forever build 71346: Everlook to and from Tainted Foothills, and Ratchet to the Crossroads. Personal completed rides take priority.
- Data: [Efficient Games Forever build 71346 observations](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/flights.json), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Requires the exact native itinerary and matching flight-speed perk. Everlook to Summit of Eternity continues to show elapsed time because the full forward trip has not been verified.

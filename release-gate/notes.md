# Nexus Quest Tools 1.5.2331

## Level Guide party planning
- Added **4 players** and **5 players** to the party selector. The actual forecast uses the selected size for native suggested group requirements instead of clamping everything to three.
- Four- and five-player plans retain the known three-player work/loot effort coefficients rather than inventing faster completion rates. The 1–3 player estimates are unchanged; quest reward XP and actual eligibility, quest acceptance and group membership remain independent.
- Confirmed group-quest examples with suggested sizes 4 and 5 show the actual native reward in Plan only when the chosen size meets the suggestion; otherwise the row remains inspectable under Review and NOT COUNTED.

## More accurate Auto Party zone comparisons
- On current Forever build 71619, when Auto cannot verify nearby help (distant, unreadable, or raid roster), the header shows **Auto: Check** instead of claiming Solo. The 132 previously verified group-tagged unconfirmed catalogue identities stay in Review rather than inflating the ranked total.
- Actual offline level-20 Redridge scenario: 21 catalogue starts / 8,815 XP plus two review rows rather than an unverified 23 / 14,015 XP. When a valid nearby player is restored, or the player explicitly selects a group size, the existing comparison resumes. Roster changes update the display; confirmed native offers retain their previous actual party compatibility and progress rules.
- Current Review rows explain the unverified nearby party without pretending a quest has a prerequisite or removing its original quest/route controls.

## Verification
27,522 offline checks/comparisons: 95 actual selector and UI cases; 24,080 exhaustive ordinary quest score tuple comparisons across sizes 1–5; 38 Auto roster/preview checks, 12 confirmed native offer parity checks; 2,809 current group source/preview regressions; 115 filter, 28 confirmed reward regressions; 345 packaged routing checks. All 136 Lua 5.1 modules parsed, deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

# Nexus Quest Tools 1.5.2329

## Level Guide: correct pickup versus work zone
- Four confirmed quest offers now preserve their original pickup contact but assign the estimated leveling XP to the chart where all required kills are performed, for the current Forever build 71619.
- Dalaran Patrols, Costly Menace and The Crown of Will: pickup in Hillsbrad Foothills, work in Alterac Mountains. Avenge My Village: pickup in The Barrens, work in Stonetalon Mountains.
- The actual offline guide shows each distinct work leg, with unchanged XP confidence, quest count, original pickup, party requirements, and no duplicate actionable recommendation. Completion removes the offer. Source/map contradictions and unsupported builds preserve the existing behavior.

## Level Guide: clearer objective instructions
- A Revenge Now Bitter: speak to Felflick and decide what to do with him.
- Sacred Refreshment: fill Galvinquam Leafsyre's drinking gourd at the waterfall and return. If the native item row is incomplete, obtain the gourd first. Instructions retire when completed.
- These use exact current held quest identity and complete native objective vector; they do not add or infer routes, credit, rewards or acceptance eligibility.

## Verification
1,052 offline assertions: 220 prospective work-area UI, identity, XP and source checks; 186 new scripted native/UI controls, 19 source/map checks, 282 prior scripted regressions, 345 packaged routing checks. All 136 Lua 5.1 modules compile; deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

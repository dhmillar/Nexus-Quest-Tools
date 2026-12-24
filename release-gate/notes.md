# Nexus Quest Tools 1.5.2324

## Level Guide: native objective directions and destination-aware item work
- Restored recorded field guidance for 26 exact held quest templates on both Forever 71542 and 71619, alongside the game's reported progress. A complete compatible native counter list, exact quest and typed objective identity, source-matched directions, and correct held/ready state are required. Contradictory, hidden, finished, or unsupported objectives do not become new tasks.
- In the mock Follow Quest fixtures, Riverpaw Gnoll Bounty identifies the camps near the guard tower and Stone Cairn Lake; Downstream explains the tools washed downstream from Eastvale Logging Camp and retains native counts. The next supported objective is shown as progress changes; unsupported objectives retain the normal native text.
- Restored the current-build cross-zone item work continuation for Bracers of Binding, Whiskey Slim's Lost Grog, Deepmoss Spider Eggs, Volcanic Activity, and Super Sticky. These require exact source item/count and work-area identity, verified displayed offer, accepted quest receipt and native work chart. They retain a readable Continue in the work area step after acceptance, with dynamic native progress and receipt retirement on payment.
- If the full material requirement is already carried in bags, the plan no longer adds the unnecessary trip to the work zone. This is a forecast only, not objective completion, ready payment or verified walking route. No bank/account inventory is used; raw confirmed XP and quest eligibility are preserved.

## Verification
- 2,963 offline checks: 2,146 exact held direction and negative identity/legacy checks, 56 actual Follow UI checks, 182 actual pickup, continuation, progress, paid retirement and bag comparison checks, 234 actual work model guard/control checks, and 345 packaged routing checks.
- All 136 Lua 5.1 modules parsed; deterministic 161-file ZIP and reversible source patch, existing route controls unchanged. No actual client or SavedVariables access.

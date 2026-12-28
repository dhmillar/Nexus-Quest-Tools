# Nexus Quest Tools 1.5.2430 (Forever)

## Transport guidance
- Replaced the oversized flight card with a transparent compact header: a centered 24-pixel mode icon, gold quest title, slim outlined countdown, and white destination caption. It follows the visible NQT quest tracker when space and safe coordinates allow, or preserves the saved placement and independent fallback.
- Made flight, boat, zeppelin, Skycutter and other supported transit instructions visually consistent with the existing tracker. Kept Focus Map, skip, dismiss, move and minimize controls where relevant; no automated travel.
- Remaining time fills the bar in the correct direction. A tilde marks proven estimates; detailed timing provenance is in the tooltip, not a second bulky footer. Unknown flight durations remain explicitly elapsed, not guessed. Vessel guidance stays at boarding until reliable native evidence confirms travel or arrival; no fabricated sailing timer.
- No change to the .2429 routing solver, graph, minimap, or continuity source.

## Verification
Actual Astra 6.3 medium authored both transport iterations against the supplied visual reference and latest .2429. Independent actual Lua test replay verified 95 cases, including real planner integration, safe tracker placement, early landing, unknown timing, long and narrow text, and 250 updates without added frames. Offline verification only; vessel identity and in-game appearance remain unconfirmed.

## Smart Debuff (Poison)
- Show the separate Cure Poison warning during combat when native APIs explicitly permit a readable dispellable poison and verified party/raid member identity. Keep Smart Buff and Mark/Thorns separate; never write combat cast attributes or infer hidden aura information.
- Prepare a secure, explicit combat cleanse before combat. Select the friendly target, hold Alt, and click the separate Cleanse target button. The manual action is independent of the warning and remains usable if native aura information is unavailable. It targets the selected living friendly unit, not the warning name, and never casts automatically. Outside combat clicking the confirmed warning still performs the existing cleanse action.
- Tested 48 combat cases (baseline 32), all 76 current regressions, explicit click and refusal controls; a 200-event aura burst coalesces to one scan and 200 power events do not rescan poison. Actual live aura visibility/casting is unverified.

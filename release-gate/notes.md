# Nexus Quest Tools 1.5.2426 (Forever)

## Minimap route continuity
- Keep the current, positively validated navigation owner across ordinary nearby-quest ranking refreshes when the quest, area, objective role, and native watch authority are still the same. A new ranking table no longer invalidates the old route by itself.
- Keep the most recently drawn, same-pose route during a temporary ordinary-nil facing reading after movement in rotating minimap mode, without presenting stale distance or ETA.
- Continue to trim progress along retained geometry; do not restart or cancel a planner job solely because an unchanged owner was recounted. True owner, credit, floor, chart, provider, pin, access, and incompatible body changes still retire the old path.

## Gatherer world markers
- Track each distinct positively identified native gathering-object focus, rather than allowing an earlier target to disqualify later targets.
- Use a currently exposed native object token when the soft-interact alias is still settling: the exact game-object GUID, positive native token and native identity match must agree. Preserve the selected graphic, size and offset, and keep the existing preview.
- When Lueur is loaded, NQT can display its own enabled marker on an already exposed native object instead of silently pausing. Do not write or restore native CVar ownership while Lueur is loaded or its status is unavailable. Both enabled effects may be visible; NQT does not disable or modify external addon visuals.
- Preserve manual feed/stock-icon preferences, including mid-acquisition and mid-restore transitions; inaccessible, secret, contradictory or recycled native hosts remain ineligible.

## Escort confirmation
- Recognize both ordinary home and instance group/raid membership, even when the default active category has not settled.
- For the same native manual quest offer, retry the existing stock Accept-button guard during bounded late initialization. Keep the group-only default and explicit user Yes/No, leave the native party popup and stock non-escort behavior unchanged, and never replace an unavailable, protected, or foreign handler.

## Verification and scope
Reproduced the recurring loss in the previously shipped source using actual addon Lua and source-backed route inputs. Exact archive tests are offline, using native-shaped fixtures; they are not confirmation of behavior in the live WoW client. No gameplay automation or changes to enemy nameplates.

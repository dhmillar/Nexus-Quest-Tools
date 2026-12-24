# Nexus Quest Tools 1.5.2339

## Gatherer recovery
- If WoW refuses to restore a previously owned Interact setting, Gatherer can still display an already exposed, ordinary native gathering marker instead of shutting off and repeatedly trying to change that setting.
- The original restore ledger remains intact, retry attempts are bounded, and an unfamiliar changed setting is respected. Profession gating, native visibility, the selected design and range limitations remain in place. No new CVar or protected-frame authority is added.

## NPC service icons
- Corrects stale service artwork when the native nameplate pool reuses the same token or plate for another NPC without a matching removal event. The addon now hides its old artwork, reclassifies a positively observed replacement out of combat, and recovers the original icon after a brief unreadable native owner without inventing a target.
- Permanently missing native owners are retired on bounded ordinary polls. Icon-size updates cannot revive stale artwork. Existing quest-marker side alignment and stock native quest indicators remain unchanged; no protected native frame or target mutation was added.

## Verification
121,495 focused offline assertions: 1,833 Gatherer lifecycle/profession checks including all 127 bundled verified gathering-node identities, 1,670 vendor ownership/visibility/cold-replacement checks, 634 unchanged applicable historical vendor prefix assertions, and 117,358 final packaged assertions over 14 applicable route/Journey fixtures. The historic vendor fixture's final obsolete local-toggle subscription expectation fails identically on the baseline and candidate and is not counted. 136 Lua 5.1 modules compile; deterministic 161-file ZIP; reversible three-file patch. No actual WoW client or SavedVariables access.

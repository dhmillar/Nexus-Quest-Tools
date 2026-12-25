# Nexus Quest Tools 1.5.2367 — WoW Forever

## Quest markers — late native repaint recovery
- Reconcile the existing exact-owner duplicate quest-mark presentation after the stock nameplate updater repaints, including bulk updates after the ordinary initial event window.
- Coalesce repeated redraw events into bounded addon work. Match ordinary native quest status and distinct available/ready marker type; leave mismatched, unavailable, protected, recycled or unrelated art unchanged.
- Preserve the existing primary quest indicator and service-icon side positioning; no new CVars, no native method replacement, no other addon changes.
- Reproduced the late stock repaint offline against the prior release and tested native direct/bulk redraw, quest-type transitions, protected/secret/foreign wrappers, disable/restore and reenable. The game engine's 3D quest marker is not directly exposed to addon Lua, so no claim of live marker visibility.

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

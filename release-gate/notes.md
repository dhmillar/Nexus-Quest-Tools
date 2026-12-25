# Nexus Quest Tools 1.5.2365 — WoW Forever

## Character panel — combat-safe stat values and complete layout
- Warm a character/form-scoped, session-only display snapshot while permitted and out of combat, even when the character sheet has never been opened. Reconcile safe public values when readable; mark same-context cached values as last known and leave restricted or unknown values unavailable instead of guessing.
- Rebuild both addon-owned character stat sections, including the lower Weapons/Modifiers panel, during a cold in-combat open. Keep the native stock frame unchanged and preserve the existing wide/compact settings.
- Respect native form, resource and specialization boundaries, current stat identifiers and exact movement mode. Never substitute a previous form's numeric values or another movement mode's speed; secret values are not read or converted, and restricted combat formatter calls are not attempted.
- Independently tested first combat open after hidden login, empty native stat list, same-form cache, a new character/form, lower panel layout, live public stat precedence and unreadable swim speed. Combat-locked live-only values remain subject to Blizzard restrictions.

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

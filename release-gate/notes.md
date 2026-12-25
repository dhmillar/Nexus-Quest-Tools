# Nexus Quest Tools 1.5.2362 — WoW Forever

## Leveling stability — restricted auras and Edit Mode
- Stop indexed/spell aura queries before Blizzard rejects restricted or unreadable aura data; preserve normal permitted buff and pet behavior.
- Isolate Nexus Quest presentation from native objective tracker Edit Mode layout callbacks on current Forever builds. Owned visual suppression/restoration remains event-driven, without re-entering the stock layout update.
- Harden the Scarlet quest guide's aura detection under the same public access contract.

Offline regressions exercise the reported warning's native call chain and restricted, unknown and readable aura states. No actual WoW client or SavedVariables accessed.

## Verification
- 176 files, 145 Lua 5.1 modules compile, deterministic bytes and reversible patch.
- 1,400 passing focused and retained assertions; five dedicated baseline failures turn green. Identical pre-existing mock failures were not counted.

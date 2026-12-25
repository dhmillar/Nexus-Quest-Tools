# Nexus Quest Tools 1.5.2363 — WoW Forever

## Routing engine: bridges, caves and overlapping terrain
- New current-build multi-layer walking graph preserves separate terrain surfaces, actual standing offsets and explicit reciprocal connections across cave entrances, bridges, narrow gates and ramps.
- Bloodhoof Village tested route shortened from more than 1,300 yards to about 113 yards; the Southfury bridge connects two previously disconnected dry-route components. Goldtooth tested from outside and from the directly overlapping roof to the correct underground floor.
- Same-zone automatic and manual quest routes share the layered engine; exact native interior child map projection is supported where readable and round-tripped. Unknown/zero elevation never determines a floor by itself; a unique surface or established adjacent continuity can maintain progress.
- Separate dotted breadcrumb links from solid, directly clear walking legs. Clearly labeled direction-only bearing is offered when an exact marker can be read but no walking geometry exists; contradictory body/map evidence, hostile boundaries and instances are not treated as routes.
- Versioned active navigation owner, objective/turn-in stage, native child chart provenance and compact failure telemetry protect against stale target displays. Existing proved normal terrain routes remain available. No automated movement or pin replacement.
- Graph covers the exact supported mainland build; missing native floor evidence remains a limitation, rather than choosing the highest or lowest layer blindly. Expanded optimal multi-modal transit planning and transport popup remain in separate development/verification.

## Verification
- 375 files, 341 Lua 5.1 modules compile, deterministic archive, independently verified seed blobs and reversible source patch.
- 18,157,436 supplemental reciprocal links independently decoded across both mainland worlds. Real graph fixtures and actual offline minimap/world-map renderers tested; no actual WoW client or SavedVariables accessed.
- 218,937 passing offline regression assertions, including actual TOC-loaded Bloodhoof new bridge, formerly disconnected route, wrong-floor/world/reciprocal pose refusals, and all 18 leveling profiles matching every non-runtime-timing field. Eight pre-existing identical legacy mock failures not counted.

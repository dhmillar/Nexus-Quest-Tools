# Nexus Quest Tools 1.5.2566

- Fix Gatherer world-map route overlays disappearing during OpenMap's visible canvas handoff. Use its actual native-aligned stitched or controller surface, explicit art level, alpha/visibility receipts, and bounded viewport clipping. No changes to OpenMap, native map state, quest routing, or minimap calculations.
- Exact .2565 reproduces the source-modeled transparent stock canvas failure; corrected instance passes the independent native-surface lifecycles, world paint refusal isolation, and stationary zero churn. All 18 herbalism maps and 22 paths retained. Actual gameplay is not tested.

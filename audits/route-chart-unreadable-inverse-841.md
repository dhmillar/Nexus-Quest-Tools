# Walking route zone-boundary recovery: unreadable native inverse

**Baseline:** exact public Nexus Quest Tools 1.5.840 Forever ZIP, SHA-256 `720a82028a0dbe229b1a2f47c3565a96005dfed8084e35e6a540c31785003cdd`.

The current native projection can name the destination chart and provide a vector without readable coordinates. Both route renderers already know how to safely clip a verified walk across a chart edge when the inverse provides no vector (or a different chart). They incorrectly opted out of that recovery when the expected chart and a vector were present but the vector returned unusable coordinates. On the minimap, this could also interrupt progress on a solved path when every current segment touches that cross-chart point. On the world map it could omit the adjoining segments without any reason for the route itself to change.

Both renderers now use their existing, guarded zone-edge projection whenever the native inverse cannot provide a usable pair. This is a rendering correction, not a route fallback: it projects existing terrain geometry and respects the same world-space, outdoor, affine-consistency and 650-yard outside-chart limits. It does not add or infer routes, mark an unsupported quest stage covered, or draw across known projection gaps. The stock world-map correction applies to outdoor zone charts, not a continent inverse or third-party stitched canvas.

## Verification

- One deterministic already-solved seam reproduces each failure independently against exact 1.5.840: `NQT_SEAM_CHECK=world` and `NQT_SEAM_CHECK=minimap` fail first.
- The same seam renders on both maps when native inverse coordinates are nil, throwing, opaque, NaN or infinite. A point 700 yards past the edge remains suppressed.
- Existing transient viewport, OpenMap controller/combat transition, shared world route, minimap route, minimap zoom hold, native empty viewport, OpenMap waypoint lifecycle and signed seam suites pass.
- The signed seam fixture still verifies 20 existing walking paths in both directions and both factions, plus eight cliff and one unavailable-projection controls. No live WoW client was used and no additional geometry was certified.

## Blueprint status

Close only the "solved route present but renderer drops boundary segments on an unreadable inverse" category for the tested condition. Endpoint data, disconnected terrain, floor certainty, and exact quest/pin coverage remain independent open work.

# Nexus Quest Tools 1.5.2396

- Friendly pets: extend the existing own-pet visibility control to positively identified other friendly pets, including characters without a currently summoned pet, while leaving unknown/opaque native identity and protected controls alone; retain independently legal suppression when a sibling cannot be changed.
- Friendly NPC captions: improve the low-position compact name display for supported native nameplate layouts without altering protected root anchors or quest icon behavior.
- Flight timer: recognize ordinary native taxi endpoints even when the flight map retains an inactive chart, ignore explicit non-taxi layer rows without guessing missing endpoints, and preserve the current route's known timer. Recorded flight times and source-backed estimates remain distinct; estimated duration is not a guarantee of actual travel time. Unknown routes still show elapsed time rather than invented duration.

- Routing display: coalesce duplicate native refresh events for the same stable route and avoid re-anchoring identical map projections. Healthy ordinary routes trim player progress every 0.20 seconds with a full fallback refresh every 1.05 seconds. Caves, active or unreadable third-party map canvases and unsupported strict route proof retain their existing safe timing. Real owner, target, map or floor changes remain immediate.

These changes are validated offline only; actual in-game behavior still requires player confirmation.

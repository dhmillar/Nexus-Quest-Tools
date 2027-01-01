# Nexus Quest Tools 1.5.2606 — native world-route rendering compatibility

- WorldMap route lines now use their documented native Line alpha and their actual parent Frame's effective alpha where available, instead of requiring the Line to implement the Frame-only getter.
- Restore a compatible previously parked private world-route bank after reopening the map when native vertex-color reading returns the documented ordinary no-value. Still reject zero, opaque, denied, missing, malformed, or mismatched ownership/geometry.
- Route solver, movement threshold, Walking, QuestMenu, Gatherer, Flight, SmartBuff, database/terrain data and all other runtime modules are unchanged. This release does not include the pending camera, QuestMenu or gathering reminder changes.

The offline actual-source native fixtures reproduce and correct concrete rendering failures. This is not an in-game confirmation that all reported flashing is gone. A separate pre-existing rapid autoFocus/manual same-ID toggle combined with movement and repeated map reopen has 2 stock/1 OpenMap world blank samples (no minimap blank), unchanged in baseline and alpha-only candidate. That case is not claimed fixed here.

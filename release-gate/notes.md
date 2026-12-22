### Stormwind routing compatibility

Fixes an incorrect map check in Nexus Quest Tools 1.5.2133 that could reject the native Stormwind map before drawing the line on World of Warcraft: Forever build 1.60.1.71542. The addon now matches the map ID, parent, and exact chart bounds even when the map flags are zero.

Offline replays verified a native waypoint, a marked approach, and a selected quest on both map displays, along with rejection of stale or mismatched data. This keeps the same limited outdoor Stormwind coverage as .2133; it does not add cross-zone routes. Not tested in the live game client.

# 1.5.2612 — Dungeon performance and Guide pause
- Stops outdoor terrain routing calculations, automatic quest tracking, and outdoor gathering-route overlay work while in dungeons, raids, loading, taxi, or uncertain native context. Resumes only when valid outdoor context returns.
- Pauses new Level Guide, Suggested, Search and reward calculations in those contexts while retaining safe same-character cached pages and read-only Top 10 details. Native manual quest controls remain independent.
- Retains terrain data already loaded in memory; this is a work pause, not memory unload.
- Announcement V61 and the existing route-presentation producer remain unchanged. Offline tests green, including actual merged native-shaped route and Guide controls. Actual in-game behavior/FPS still require player verification.

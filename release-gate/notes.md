## Nexus Quest Tools 1.5.2599
- Avoid redundant GUID reads on ordinary UNIT_AURA events after the existing own-pet refresh when no named-pet receipt exists.
- Preserve all own and named pet aura rendering, token/GUID comparison permissions, late native discovery, removal/recovery, owner retirement, and CVar ownership.
- In the offline 600-event own-only/dungeon event fixtures the redundant GUID reads fell from 600 to zero; actual aura reads, visuals and retained frame counts matched. Not a measured live FPS improvement.
- Routing and all other prior runtime unchanged. Unreleased route drafts excluded.

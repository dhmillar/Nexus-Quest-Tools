Route continuity and minimap/world-map redraw stability

- Retain committed route geometry across ordinary temporary objective-marker and solver gaps while moving. Reproject the last valid route when compatible, without inventing distance or navigation evidence.
- Stage replacement strokes before retiring the old route on both maps, including partial/rejected redraws. Maintain explicit clear, changed floor or invalid geometry handling.
- Offline paired exact 1.5.2432 replay reproduced 1,248/1,250 automatic-quest and 252/1,250 selected-quest blank updates on both maps; candidate had zero on both. 2,158 further assertions plus 279 paired historical cases, 374 Lua files compiled; all 419 archive members checked. Native game behavior and frame rate are not verified.

# NQT 1.5.2605 — route ownership and native transition continuity

- Maintain a compatible physically drawn quest route through ordinary native quest-owner transitions and short incomplete marker changes only while the actual current signed path, owner, marker and body remain positively verified.
- Correct rapid quest A→B→A or A→B→C selections while native map or body reads change. Recheck current actual owner before beginning replacement work; preserve an existing current scope instead of unnecessarily starting it twice.
- Protect minimap continuity when the world map genuinely closes during native reads. Do not treat hidden, opaque or refused native world geometry as positive visibility, and do not draw stale cached geometry after the currently selected marker disappears.
- Preserve the 50-yard ordinary outdoor route-retention threshold from 1.5.2604, strict changed-target/floor/taxi safety and existing WorldRoute and Walking modules.
- Gatherer, Flight timer, Smart Debuff and all database/runtime modules other than Route and version TOCs remain unchanged. Offline native-adapter tests are not a claim of live flashing or FPS improvement.

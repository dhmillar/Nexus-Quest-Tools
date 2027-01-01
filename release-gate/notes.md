# Nexus Quest Tools 1.5.2609

- Improve minimap/world-map route front retention during ordinary native source or visibility changes, particularly on OpenMap. Keep an already visible compatible route until the actual replacement is available. Preserve the 50-yard off-path behavior.
- Exact offline full-terrain OpenMap movement traces went from 9 world blanks in 1,200 samples to zero; stock map remained at zero. All 1,499 historical/latest source tests and 110 merged direct/shared tests passed, plus targeted independently verified native controls.
- Modeled normal processing cost was nearly unchanged (+0.009% stock, +0.487% OpenMap); the extreme repeated source-toggle stress scenario increased modeled VM work by 16.5% while removing its observed blanks. This is not a measured live FPS improvement.

Only Route and WorldRoute changed. Walking, quest data, Gatherer, nameplate options and prior features remain unchanged. No in-game confirmation is claimed.

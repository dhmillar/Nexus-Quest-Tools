# Nexus Quest Tools 1.5.2315

## Kill-to-Level Counter
- Redesigned the widget to show only two large centered values: kills remaining and XP per kill. Removed the colliding title, target label, XP remaining footer and progress bar from the visible widget. Target/calibration detail remains in its tooltip.
- General settings now offer Square or Circle with a thick, layered metallic/teal button-style border. Position and calibrated observations persist when switching shapes. Drag the widget to move it; hover for the resizing grip. Both shapes keep equal dimensions while resizing. Existing rectangular sizes migrate to an equal-area bounded square.
- Preserved the prior native kill-XP calibration and event engine exactly; no new gameplay automation.

## NPC quest indicators
- On the exact current Forever 71619 nameplate driver, the friendly soft-target cursor can precede the interaction cursor and draw a small duplicate quest symbol even when the other cursor is suppressed. Reconcile only a verified ordinary stock NPC quest-status cursor after native repaint, with exact identity and unmodified native ownership checks.
- The large native world quest marker, service icons/offsets, nonquest icons, and protected/opaque or foreign frames are untouched. No new CVar changes or gameplay actions.
- 1,091 focused offline assertions (914 widget/settings and 177 native cursor/placement), plus 23 paired historical vendor suites matched. 136 Lua 5.1 scripts compile; deterministic reversible 161-member addon ZIP includes the new 32-bit alpha shape atlas. Actual game client testing was not performed.

# Nexus Quest Tools 1.5.2377 — WoW Forever

- Improved duplicate quest marker handling when the native interaction cursor prioritizes loot for an active quest recipient; retained the primary world quest marker, and repaired stale callback and event ownership.
- Improved Kill-to-Level widget recovery when temporary frame, font, texture or sizing updates are refused. Bounded retries restore the display without changing the XP calculation or saved layout.
- On current Forever builds, keep the native quest log click handler intact instead of wrapping it; observe ordinary quest focus through a secure post-click hook. This is preventative NQT-side compatibility hardening, not a repair to OpenMap's separately reported tracker aura-taint issue.

Offline verification: 20 marker, 13 kill-widget, 10 quest-menu scenarios passed; all 374 Lua 5.1 modules compiled and all 419 archive files verified. No actual WoW client tested.

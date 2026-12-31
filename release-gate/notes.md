# Nexus Quest Tools 1.5.2560

- Replaced Gatherer's in-world draw pipeline with the MIT-licensed Lueur 2.3.0 native attachment, layer creation, presentation and animation lifecycle, using NQT's existing arrow, circle and triangle assets. Removed the old exact-file-path readback dependency for successful native texture writes in the world renderer; settings preview retained.
- Resolved positive native object aliases after intermittent direct lookups. Explicit first-time Gatherer enable requests the native feed; previously selected native preferences and external Lueur ownership remain respected.
- Corrected other-player pet filtering to use the documented zero-argument nameplate census and ordinary positive owner identity when no named-pet exception is configured, without requiring a readable pet name.
- All 419 package files verified; 374 Lua modules compiled under Lua 5.1. Offline native API fixtures reproduce prior failure paths; actual WoW client rendering remains unverified.

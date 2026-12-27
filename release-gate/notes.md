## Nexus Quest Tools 1.5.2423 (Forever)

- **Gatherer:** When Gatherer is enabled, request the native gathering-object feed needed to expose the current native object's nameplate. This is the same underlying public game setting used to obtain object hosts by Lueur. The new setting is enabled by default while Gatherer is active, and can be independently unchecked from Settings > Gatherer.
- Restore the prior object-feed preference when Gatherer is disabled. Honor subsequent manual changes and explicit opt-out, without changing NPC or enemy nameplate/icon settings. Native gathering-object artwork may remain visible; no native nameplate art is hidden or modified. If Lueur is loaded, preserve the existing conflict pause rather than fighting over the native feed.
- Use only ordinary, positively identified, accessible, current game-object identity and legal native geometry for the graphic. A missing or blocked native host is not fabricated, and no automatic gameplay or protected-client workaround is introduced.

Offline tests reproduce the missing native object host when the feed is off, and the Gatherer marker when the feed is safely enabled. Actual in-game confirmation is required.

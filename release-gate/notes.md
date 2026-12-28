## Routing
- Avoid an unnecessary world-map route withdrawal when the native pin momentarily returns no coordinates during a painting validation.
- Only a freshly confirmed matching native pin may retain its already validated route. A changed, removed, restricted or persistently unavailable pin still withdraws the line. No guessed coordinates or additional minimap changes.

## Quest objective announcements
- Allow one bounded final confirmation when a witnessed held objective progresses from partial counting to its exact required count after using an early follow-up.
- Announce only when the native completion flag is positively confirmed. Preserve existing audience, throttling, duplicate and restricted-state checks.

Offline testing only. Actual in-game route rendering and chat delivery remain unverified.

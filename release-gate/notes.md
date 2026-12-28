## Routing
- Recheck both current viewport rectangles once if an ordinary layout reading temporarily returns no values while a compatible world-map walking route is already drawn.
- Retain only valid and freshly confirmed geometry. No cached or guessed bounds, and genuine invalidation, restricted or persistent missing data still withdraw the route.

## Quest objective announcements
- Preserve the bounded confirmation for a previously held unfinished objective when a different objective within the same quest finishes first.
- Require the matching native full count and finished flag before announcing. Preserve audience, timing, duplicate suppression and permission checks.

Offline tests only; in-game line rendering and chat delivery remain unverified.

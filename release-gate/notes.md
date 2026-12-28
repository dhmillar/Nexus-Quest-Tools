## Routing
- Retain an already validated route when the player position temporarily disappears and returns exactly during the final terrain check. Recheck only the previously committed compatible path, ownership, ground and native reader.
- Keep invalid, changed, restricted or unknown geometry withdrawn rather than publish or guess a route. No distance from an unproved position.

## Quest objective announcements
- Preserve confirmed objective transitions when a short same-party loading transition interrupts a pending general quest-log scan, before any chat entry or send timer exists.
- Require exact previous and current held objective evidence, stable audience, readable supported API state and existing pacing. Existing invalidation, duplicate suppression and restrictions remain in force.

Offline tests only; actual game rendering and chat delivery have not been verified.

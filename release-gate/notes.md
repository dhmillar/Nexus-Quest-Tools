# Nexus Quest Tools 1.5.2370 — WoW Forever

- Restored prepopulated active flight countdowns for direct and multi-stop trips: exact current/destination and intermediate native nodes establish a route even when redundant first/final native endpoint reads are absent. Malformed, contradictory or inaccessible route readings are rejected rather than guessed.
- Repaired the native taxi booking/board-close race while preserving same-character, same-map and actual boarding checks; retained source-backed timing after a valid booking.
- Applies the verified Frequent Flier +20% flight speed (duration divided by 1.2), including compatible learned routes and transit cost estimates; ground/boarding allowances are unchanged.
- Rechecked current MIT InFlight source, existing 71 Forever endpoint observations and 291 directed nominal route legs. No outdated or unlicensed data imported; unknown routes continue elapsed time until a trustworthy duration is known.
- 6,186 focused and retained source checks; independent exact endpoint, booking lifecycle, and transit review 3,224 assertions (overlap possible). Full retained gates matched prior release: 166,459 passing assertions and all 18 profile metrics identical outside runtime; 11 existing fixture failures unchanged from the prior baseline (no new failures).

## Verification
- 377 exact file paths, 343 Lua 5.1 modules compile, deterministic archive and reversible source patch.
- Tested offline only. No actual WoW client or SavedVariables accessed.

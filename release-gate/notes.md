## Flight countdown and Tracking Order

- Keep the first confirmed boarding time even if the client repeats the boarding event.
- Recheck Frequent Flier at takeoff, and do not reuse stale taxi-map or faction data. If a trip cannot be verified, show elapsed time rather than a wrong countdown.
- Keep converging quest branches in order so a shared follow-up does not appear ahead of another earlier step in the same Tracking Order slot.

Validated offline against archived current-build itineraries and both faction catalogs. This release does not add flight durations or change walking navigation.

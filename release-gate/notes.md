## 1.5.2478
- Restored the quiet quest-objective baseline after a party roster becomes readable following login, group changes or world transfer. This prevents the first subsequent completed objective from being silently consumed as initial state.
- Kept the exact native party/instance chat audience and chat restrictions; no replay to an unverified or changed roster, no historical credit announcements, and no alternate retry after an unsupported send.
- Verified against 71619 offline sender/event simulations and denial/duplicate/roster transitions. Actual in-game chat delivery remains unverified.

# Nexus Quest Tools 1.5.2319

## Escort quest confirmation
- Add independently verified, build-specific quest objective witnesses for Forever 71619 and 71542. When a native objective is temporarily unavailable or localized, a positively identified escort quest such as The Great Masquerade can still prompt the player before accepting within a group.
- A retired confirmation cannot act upon a replacement native quest dialog (including a replacement with the same quest ID). Yes and No validate the exact native button, handler, current quest, group, and pending dialog. Normal offers and native acknowledgements remain unaffected. Unknown or restricted state never authorizes an automatic action.

## Gatherer
- Recover late native gathering-cursor artwork when the file-ID mapping was temporarily unavailable. Retry only a positively accessible, unclassified native numeric cursor, with a bounded three-pass budget per world entry or explicit reset. Existing exact object/locale, learned-profession, and native visibility guards remain intact.
- Reconcile the exposed native nameplate list once per second if a marker depends on exactly one available in-range object. If a second node becomes visible without a fresh nameplate-add event, the ambiguous marker is removed; when uniqueness returns it can recover without toggling the feature.
- No protected or hidden-node scans, no interaction automation, no extra CVar writes, and no change to existing marker styling, settings, or range.

## Verification
- 22,217 escort assertions and 10,723 Gatherer assertions (including the retained catalog and native lifecycle suites, with baseline controls for the newly reproduced failures).
- 345 additional packaged routing assertions passed. Deterministic reversible 161-file archive; all 136 Lua 5.1 modules compile. No actual WoW client or SavedVariables access. Actual in-game behavior remains for player verification.

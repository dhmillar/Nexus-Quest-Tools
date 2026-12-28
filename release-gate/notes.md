# Nexus Quest Tools 1.5.2428 (Forever)

## Gatherer
- Retain a bounded set of ordinary unresolved native nameplate ADD hints separately from confirmed objects. When the client's object identity arrives after ADD, marker admission can recover without waiting for an additional ADD or scanning unrelated plates.
- Recognize a proven native game object even when UnitExists returns ordinary false, consistent with the current native nameplate visibility implementation. An exact matching native object GUID, positive object predicate, positive alias match and accessible current native host are still required.
- Continue to reject inaccessible, protected, secret, conflicting and withdrawn or recycled native targets. Preserve all three marker graphics, color/size/position controls, the native feed preference and other addon artwork. No automated gathering or new native feed writes.

## Verification
Actual Astra 6.3 medium authored the source on the official .2426 Gatherer baseline (byte-identical in .2427). Independently verified exact .2428 archive against Lueur 2.3.0's released source and documented current native APIs, including 36 delayed-identity cases, 24 persistent-false cases, adverse/withdrawal and 300-transition controls, plus previous Gatherer regression suites. No live game testing or confirmation.

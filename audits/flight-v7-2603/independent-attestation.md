# Independent Flight V7 receipt
Reviewer independently ran exact FlightCountdown SHA f3bb97bddb6bac991ac28e5cbbe89bc352f457cbac5936ccfbebe2772ad4f95a on actual native adapter. 51/51 green: 30 departure-v6.py and 13 cached-v7.py (overlap with developer), plus 8 fresh in-memory first-board count/leg controls.

Eight fresh cases: zero→2→2 complete; nil→2→2 complete (~7:56 Camp Mojache→Orgrimmar); zero→2→2 partial (TBD exact endpoint-13>_>3203, 80.2 simulated seconds); nil→opaque; zero→2→zero; nil→throw; negative; fractional. Last five uncertain, no learned duration saved. These were executed against exact V7; source bytes and fixture digest for the eight not retained across environment reset, so this is a reviewer attestation rather than independently reproducible fixture artifact. No live game or PC actions.

Reviewer message received by packager during .2603 staging; 51 total, only 8 novel beyond developer coverage, not 51 unique added.

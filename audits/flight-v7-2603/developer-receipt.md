# Flight timer boarding reconciliation, source-only V7

Baseline official v1.5.2600 commit `8b5a9e61794b8a37a7265fff022c4b6070bd1bd1`, tree `616e1cd18d87f1232d15b57f5d1167579e244c3c`. Source baseline FlightCountdown SHA256 `ee6a862900e134d6fe9cca2b82aa2d00c7cc425bf089f98ac61ed99f8656af59`. Frozen V7 source `NQT/FlightCountdown.lua` SHA256 `f3bb97bddb6bac991ac28e5cbbe89bc352f457cbac5936ccfbebe2772ad4f95a`.

Unchanged official Database/ForeverTaxiMeasured SHA `0f09824aa6be118c25ef7d67aff86e72d38ced42a4d6a31f7da7e6e634b59559`; 263 workbook rows (251 known, 12 TBD), 284 directed faction bookings (256 known, 28 TBD). Workbook exact SHA `f06784f652b84ec1737100b1434f6762151305130fd3fd991987e6f71ddf154f` previously verified in shipped `audits/flight-database-2578.md`. Full native-addon split adapter loads real Database manifest and canonical namespace handoff; no Terrain demand. No data changes; no fabricated durations.

Native source reference Gethe/wow-ui-source `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 build71619), `FM_FlightPathDataProvider.lua` blob `36e1861ec64e664951bf49917c3b12db8f5c1b9a` native route count and ordered slots + native click, and `TaxiMapDocumentation.lua` blob `494969ade5be03b3c47808c494a1c535a8b0eb97`.

## Confirmed offline failures and corrections
* Official baseline: modern numeric map open with no route count/partial ordinals; ordinary native route count and slots first become available after same-board actual TakeTaxiNode booking. Destination correct but known workbook exact route duration ignored. Four late route cases red. Exact Orgrimmar→Thunder Bluff now ~3:44, Camp Mojache→Thunder Bluff→Orgrimmar ~7:56 (252+224 seconds). TBD exact 13→3203 learned actual 80.2 fixture-clock seconds only after valid complete ride and reused on next identical booking.
* V2 narrow first-positive-boarding reconciliation within 0.250001 sec, bounded one-shot, same board generation, revision, owner, provider, selected slot, clock and native taxi reader. No periodic route queries during flight (30-tick check).
* V3 retained ordinary partial row native positive name/state contradiction rejected even if count or redundant ordinal reads vanished.
* V4 native opaque/refused first-boarding count marks unresolved, does not learn ambiguous identity.
* V5 positive disclosed count must match verified route receipt; contradictory/withdrawn before confirmation suppresses old generic/partial learning; validated partial stores exact count and ordinary ordinal pattern with `_` unknown rather than old generic endpoint.
* V6 final count must positively match first boarding disclosure; final nil/0/refusal/contradiction cannot convert to timing/learned key. Existing independently proved exact posthook closure intact.
* V7 initial ordinary nil/0 count at boarding still checks every retained ordinary row; rejects positive contradiction or opaque/refused row, does not learn old identity. Exact valid missing-only retains established partial, newly positive second native read can promote with final same positive count only.

## Final exact V7 developer replay
`PYTHONPATH=nqt-recovery130/runtime python nqt-flight-late2600/tests/<fixture> nqt-flight-late2600-v7/NQT/FlightCountdown.lua` from project scratch. Native API adapter exercises actual shipped `FlightCountdown` init, hooks, native events, UI text, clock and persisted in-memory mock only; no actual game, PC, or SavedVariables.
* `late-fixture.py` SHA `697e0d6f8a2c8101ef44f442459c43ad41988804294fc2f1a5098ce433d4b6e0`, 15/15 green.
* `departure-v6.py` SHA `465c24e4527f80ef7771e16f1f44396402558915bb80f156fdb75094595b844a`, 30/30 green.
* `cached-v7.py` SHA `d229d2003dfbe6cbcc0f67a2b61c4f13013acae7fdab8c7a078a21eb3a89d0b2`, 13/13 green (6 fresh first-board retired/opaque/ordinary retained-row cases).
* `prior.py` SHA `68a8ab1cecfd4c5844dd31a6a034a72c149f32706222c13de568ba8519bdafe6` exact original 28/28 + `--matrix`284/284 **complete green**, 256 known workbook duration and 28 TBD exact directed faction bookings. Total developer 370/370 (15+30+13+28+284); prior V4 matrix also green.
* Independent reviewer `/root/gatherer_world_marker_live_regression` exact V7 confirmed 51/51 (same 30+13, eight genuinely new nil/zero→positive count/ordinals, partial, refusal/opaque, invalid count, final withdrawal tests). No new red.

This is offline evidence; actual user's live server timing and exact ordering remain unverified. Source only. No publication, installation, actual game client, PC or user saved data touched.

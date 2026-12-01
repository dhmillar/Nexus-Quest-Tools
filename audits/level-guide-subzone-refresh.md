# .650 Level Guide: same-zone movement refresh

- Exact public base: 1.5.649, archive SHA-256 `2B214E3939A319DD3AEBCC443668ADE1607EE5539B7571BC5E563B8B98DA501A`.
- Candidate archive SHA-256: `CD07390D73450EEFA0F6D8D1501F8D2FEC3958AB7E60F4C160177B8FB10C0F15`.
- Runtime delta: subscribe the open Level Guide to `ZONE_CHANGED` and `ZONE_CHANGED_INDOORS`, using its existing coalesced .23s event refresh; no periodic updater, route database, or quest metadata changes. Bump TOC version.
- Named fail-first UI fixture: `test-level-guide-here-now-handin.lua`. With two independently verified Elwynn hand-ins, move between Marshal Dughan and Tommy Joe Stonefield without changing quest state or chart. Guide must update the nearest recipient on ordinary subzone entry and indoor entry. Check saved plan and existing pin stay unchanged; existing distance-tie and stale Map assertions remain.
- This is an automated WoW UI simulation through the public Level Guide entry point. No live-client visual, performance, or event delivery validation, deployment, or main checkout edits.
Paired gate: 641/641 candidate passes, 0 regressions. Exact named baseline failure and candidate pass captured in exact-gate/run-f77fbfc449844011951724971ea6bcf8/summary.csv. ZIP and staging directory byte-match for all 72 addon files.

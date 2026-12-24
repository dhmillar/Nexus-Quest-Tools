# Nexus Quest Tools 1.5.2330

## Top 10 Zone preview: fast clickable filters
- Four purpose-built filter buttons with live counts: All, Plan (confirmed starts included in the comparison), Catalog (recorded starts if offered), and Review (excluded or conditional rows).
- The entire zone XP subtotal, ranking, quest identity, and original acquisition/route controls remain unchanged while filtering. Map markers and pagination follow the visible rows. Empty filters show a clear message; narrow layouts preserve readable cards and previously supported smaller windows fall back to ordinary quest rows.
- The actual offline level-20 Redridge example shows 23 rows: 21 catalog and 2 review in Solo, with 8,815 estimated XP. Review surfaces the two excluded quests directly. Selecting two players restores 23 catalog rows and 14,015 XP.
- Corrected confirmed group-deferred quest cards: they retain the native payout in the detail, but explicitly show **NOT COUNTED** until party eligibility is satisfied. Known-zero catalog tooltip rewards no longer say unknown.

## Level Guide: acquisition and work-zone accuracy
- Pearl Diving: correct confirmed pickup in Badlands and work in Stranglethorn Vale, where the Vile Reef clams provide Blue Pearls. Full required carried quantity removes the prospective work leg, but no quest credit is inferred. Unreadable bags prompt a check instead of an assumed trip.
- Not My Circus: the current held quest now explains cooking or buying Briny Seafood Stew and reports the native objective count rather than implying a particular gathering location.
- Audited the complete captured current 2,585 quest record dataset, compared metadata, item/kill vectors and signed cross-chart contacts. Kept special/event definitions out of ordinary leveling where evidence did not justify changing them.

## Verification
1,225 offline assertions: 196 current acquisition/source checks; 115 filter/model/responsive/party checks; 28 confirmed versus group-deferred preview checks; 73 existing preview/map/geometry/chain controls; 468 prior scripted action regressions; 345 packaged routing checks. All 136 Lua 5.1 modules parse, deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

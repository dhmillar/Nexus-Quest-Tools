# Nexus Quest Tools 1.5.2318

## Level Guide and Quest Search
- Current Forever 71619 Search now keeps exact signed catalog reward identities that were previously lost when no historical measured payout existed. Inactive, source-backed references display separately as **Catalog ref:** (including nominal zero), not as available or paid XP. The existing held/native rewards continue to take priority. Current known-unpaid identity, title, level, class/race/faction, completion and client-build guards apply; hidden, contradictory, conditional, archived and unsupported evidence is not promoted.
- The full-filter reference calculation matches the level-adjusted source model across the whole catalog and zone filters, without an additional per-quest native flag or log scan. Browsing an inactive quest does not make it available or create a route.
- Selected-map and quest-chain XP can now reprice when the player gains a level, for an unchanged small fully rendered filter with matching native history and current character scope. For example, a modeled 900 XP reference or held estimate at level 17 becomes 725 XP at level 18 without closing the map. One-time payments and completion remain synchronized; an outstanding payout, broad selection, unverified phase, or changed identity is never guessed. Broad map totals still request a fresh visible census; the old numbers are withdrawn. The visible Search list automatically refreshes newly eligible catalog references as the player levels.
- Level cap handling remains explicit. No change to route geometry, new offer eligibility, or actual reward authority.

## Verification
- 304 final offline Lua assertions across signed catalog references, nominal zero, full-filter parity, level transitions, native payout, scope, and retained Search behavior. 345 additional packaged routing-gate assertions passed. All 136 Lua 5.1 scripts compiled; deterministic reversible 161-member archive. No actual WoW client or SavedVariables access.

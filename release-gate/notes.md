# Nexus Quest Tools 1.5.2317

## Quest Search and Level Guide
- Current Forever build 71619 now keeps the selected-map whole-filter completion, earned XP and remaining XP totals synchronized when a verified quest finishes, including off-page members of the selected chain. The map stays open and no hidden full-catalog replacement query is issued. A later native payment credits earned XP once without counting the same completion twice.
- A genuinely held quest can lack verified planner placement. Its signed current-build XP now contributes to Search when two native log samples establish the same visible, non-repeatable quest identity, level and character scope. Examples include Rift Away (10,550 nominal XP at level 58 or 59), Camping 101 variants and other verified current source records. This does not create a zone, route, pickup or Journey ranking; native positive reward takes precedence over the estimate.
- Quest Search uses explicit **Est.** labels instead of the tilde, including a known nominal zero. Unclassified and inactive reference amounts remain distinct from current held XP.
- Hidden, duplicate, stale, unsupported, failed, unavailable, replayable, conditional/unverified and restricted-scope cases never gain current held reward authority.

## Verification
- 521 focused offline Lua fixture assertions: 374 selected-map completion, payment, scope and label checks plus 147 unplaced held quest, native reward, payment and no-route checks. Includes current, legacy and unsupported-build controls, full-filter and zone off-page cases, and ten actual quest/level fixtures.
- All 136 Lua 5.1 modules compiled; exact deterministic reversible 161-member archive. No actual WoW client or SavedVariables access.

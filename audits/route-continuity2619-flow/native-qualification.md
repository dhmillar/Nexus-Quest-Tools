# Separate dynamic experiment — hold for independent review

This is not the OFF-only release candidate. only2619.zip SHA256 9ff556e79e678b63e8c64f26d0979192d2ac630ac0d6a38c71092d54e74294e6 remains immutable. No release, install or live testing. The manifest models the same .2619 version privately, not an upgrade after publication.

## Exact scope

Base is .2618 7795b4affd140f50c155902aeb92cbe87101a1b430c01df2c532cd1e85d5dfa3. forward.patch and reverse.patch span the complete candidate versus .2618. only-forward and only-reverse compare to the narrow OFF-only candidate. braid-forward and braid-reverse are the two-file dynamic delta from braid2619.zip 5460509629ae185a9be6fe15bcaf1a7991e44d4173dcd5488a27695a18b5f881. All roundtrips checked with git apply and exact byte comparison. The full branch carries older experimental dynamic work in CaveWalking, Route and WorldRoute, unlike only2619. verified.txt has all source hashes.

## Reproduce

Verify SHA256SUMS, then in a writable extracted copy run Python 3.12 with Git and lupa.lua51. Each script takes OFFICIAL_2618_ZIP and PINNED_REFERENCE_71619 as its two positional arguments, in this order of scripts:

1. history_modes.py (11 local groups each mode, including explicit dynamic adapters)
2. flowbase.py (official, braid, six new timing profiles in both tracking modes)
3. flowtest.py (package, active candidate, continuity and safety)
4. supplement.py (additional corrected adverse probes for both branches)
5. verify_flow.py (assertions and reversible patches)

The archived history used identical matching official baseline fixtures after verifying harness bytes and freshly ran all candidate groups. The pinned reference is build 1.60.1.71619. All native behavior is modeled, using shipped graph data, synthetic quest IDs and callbacks, sampled stroke interior, parent, alpha and pin geometry. The subsequent independent cloud gate is recorded separately; no live claim.

## Results and limits

Before any successor, at ticks 4/5, planning could drop an already signed dry front when its native chart became an outdoor child of the same parent. frontReady required literal chart equality. The display-only branch in holdFront now requires positive child projection, current matching marker, current provider ground, outdoor body, terrain, owner and existing bank. This does not grant new route or progress authority. A second loss occurred at 25/35 because a pending planning hold spanned an ordinary viewport change. Native clip bounds captured earlier no longer matched. For a dry active bank on the same host, unchanged chart and projection, check actual clipped stroke overlap and owned visible pin position before detachment. The original paired coordinator still verifies replacement surfaces and the pin.

See verify_flow.log. Dynamic braid 768 ticks official 363 lost, earlier braid 300, this candidate 0. Observed mutations 13389, 14019 and 17763 respectively. More regions remain active, no performance improvement claimed. OFF 0 missing. Six additional timing patterns with manual and automatic owners had 0 missing over another 768 ticks. 39 legacy positive handoffs, repeated switches, authority withdrawals and height controls exercised. This does not establish the cause of a particular live report.

The prior neg.py test named bad in only2619 and braid2619 accidentally changed a local called wrong in the replay. This archive uses _G.wrong in the isolated host. It reproduced the original result with actual disagreement after detachment and rejected the inconsistent projection before adoption. The original flips.py test does not have this shadowing issue. See only-neg.log and only-disqualify.log. Ten pre-handoff invalidations reject and nine post-handoff changes retire. A separate deliberately hidden old pin before selection is not a compatible visible pair. With OFF both builds keep lines but the pin remains absent until successor publication (tick 41 in only-restorepin.log). Official .2618 withdrew all three on that chart. ON rejects the externally hidden predecessor. This is a recorded limit, not a success on pre-hidden art. No native visibility is forced.

# Nexus Quest Tools 1.5.2332

## Raid Group Finder reliability
- Restores role, class, search and area filters for grouped Raid listings on the current Forever build 71619 when Blizzard's normal direct leader packet is absent, but the exact leader is verifiable in public indexed member data. The scan uses bounded reads and the actual advertised leader instead of assuming that the first group member is leader.
- Corrects the inverse case for solo Raid applicants: when the indexed player packet is normally absent, a verified directly returned leader packet can populate the class, role and zone filters. The recovered display row cannot send a ready-check whisper until ordinary indexed evidence is available.
- Both recoveries require exact current public listing identity and explicit unlocked native reads. Protected, errored, conflicting and stale results do not trigger alternate reads; existing grouped listings remain ineligible for ready-check whisper. Legacy/unsupported build behaviors are preserved.

## Verification
626 offline assertions: 202 grouped Raid filter and safety checks, 79 solo and contact eligibility checks, and 345 packaged routing regression checks. All 136 Lua 5.1 modules compile; deterministic 161-file ZIP and reversible two-file patch. No actual WoW client access.

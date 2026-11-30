# Dustwallow Marsh: three verified native pin detours shortened

Current game build 1.60.1.71139 and native area chart 1445, World 1. An independently signed, reciprocal dry trace supersedes the old detour for each of three exact native pin pairs. Measurements shown are ordinary walking geometry in the actual route engine, not straight lines or in-game latency.

| Pair | Exact released route | Verified optional shorter route |
|---|---:|---:|
| 1 | 1,531.615 yd | 71.297839 yd |
| 2 | 1,515.695 yd | 71.080048 yd |
| 3 | 1,554.130 yd | 142.832406 yd |

Each pair is verified in both directions for both factions, with the exact same pin on minimap, world zone view and parent map. The runtime compares an optional signed, bounded edge in the regular route search. It is not forced and does not enroll the zone. Maximum eight records and 64 signed vertices per record, reciprocal exact 0.02-yard endpoint tolerance, known outdoor and non-instance status, signed original live floor, current tile/topology digest and existing faction hazard checks. If witnesses fail, the ordinary graph keeps its usual behavior. Terrain proof SHA-256 `d18fc953d08d7ca47ffac4236a7cf81acf7a94deac8e28641f756b2a1ed825fe`.

Tests verify old long-distance routes when the optional data is absent, both-host selection, shifted source and pin, wrong build/chart/floor, unknown floor, unknown outdoor or instance status, current hazard, tile mismatch, ordinary quest scopes, and canceled/replaced pin. Historical 188 route outcomes and 84 direction/faction runs across 21 other measured swamp pairs did not change. Work-slice counts on the exact changed paths drop from 19–35 to one, not a frame-time benchmark. Values do not generalize to other water, terrain, or travel situations.

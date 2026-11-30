# Nat Pagle: two verified dry fishing approaches

Scope: quest **6607, Nat Pagle, Angler Extreme**. Adds two exact held, unfinished item records. No planner, graph, chart, flight, swim, map-pin, class or faction rule change. Validation used improved sealed v1.5.619 ZIP `f8abe6c0da91a630fe92e218242c8b0fa13237d987a6c24eb8acba5cf56f35bb`; simulated native API replay with real Lua resolver, walking and both renderers, not in-game observation.

Efficient Games provided the 71139 quest catalog (CC BY 4.0, SHA `8048fa65bb8ac0ec088b47a6fcd2ee000df05664535ab32a49a52dd80ca6994b`) and actual fishing progress positions from the 71091 objectives dataset (SHA `2654f86da2e4ec76441bc2439b736ed16f85face28a84cbf0aae12c7050f93e8`). Metadata exact records and recorded item progress agree.

| Exact record | Verified land spot | Existing native graph termini to witnessed stand |
|---|---|---|
| Feralas Ahi, item 16967, record 382544 | 1444 .6239/.5253; world 1 (-4800.6, 1105.5); bare terrain Z=87.169, no wall rows | Two dry signed exits from existing group 5422 (both compact Z=90); 13.828 and 18.316 yd of entirely reciprocal, wall-free fine ground after the coarse line ends. |
| Misty Reed Mahi Mahi, item 16970, record 382545 | 1435 .9481/.4402; world 0 (-10293.9, -4397.7); bare terrain Z=0.363, no wall rows | Two dry exits from group 23 (both compact Z=2). The 8–9 yd chord can cut across wet ground; reciprocal fine terrain proves actual dry walks 35.225 and 39.290 yd around that edge. No chord drawn. |

Raw signed tiles (nav SHA / walls SHA):
- World 1 29_41: `d94b441fdd512028819fb764ba6dc313cd9a014a657031226328bac8b56f633a` / `15c0a945aae9ff93261fee8455d02ed56bcfbf64e358cf194bc7cdd71363141e`. Adjacent 29_40: `513738883a2403d7df4972bac80d16278a9a99498fb5c955aa0981acbe7174a1` / `27276d75cd647a8744806c62c3fdcc25c525a82f69a1d4d1db0e323e4303552c`.
- World 0 40_51: `8ae73c38eacc640b133741331a7466b9936cf8818e0ee61140be499129c31351` / `484746255198b4ea72a3a4b08193f2da24855084f4d2a05b57a93fec2e72a380`.

**Regression:** Four controlled origins in each of the two charts, both factions, plus zone and parent views give 32 both-map replays. With native marker withheld, stock leaves all 32 blank. Candidate gives an honestly flagged nearby approach on both maps in all 32, fallback disabled. Each vertex, cumulative distance and exact selected target matches the corresponding native route. Feralas 33.772–192.176 yd; Swamp 33.772–43.098 yd. Two cooperative callbacks per case. Fine walking attestations beyond the rendered endpoint are not drawn or injected into runtime.
**Controls:** Item-only and record-only exact inputs accepted; unknown or mismatched same-count fish identities, completed/not-held objectives and instances remain blank. A different active wet sibling does not replace the local dry target. Invented test faction guards stop both native and standalone equally. An independent map pin keeps priority. No change to class/faction eligibility or current walking restrictions.
**Held:** Sar'theris Striker 16968 / 382546 (Desolace 1443) and Savage Coast Blue Sailfin 16969 / 382547 (Stranglethorn 1434) lack an independently observed dry fishing stand. Their only sampled progress positions mask to terrain/swim/ocean flags 49. Neither becomes a new standalone walking target, and no existing native POI capability is removed. This does not say they cannot be caught from any dry position.

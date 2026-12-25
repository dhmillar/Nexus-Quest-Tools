# NQTDB route data attribution and source

**Shortest Path Forever by cjber and contributors**, version 1.51.1, [source revision 0270155](https://github.com/cjber/shortest-path-forever/tree/02701558e105a57de191dbf7f0e23c76c5434bbc). NQT's derived terrain data and topology indexes are distributed under [GPL-3.0-or-later](RouteData.License.txt).

The [pinned upstream Nav directory](https://github.com/cjber/shortest-path-forever/tree/02701558e105a57de191dbf7f0e23c76c5434bbc/Nav) supplies the Nav0, Nav1 and Nav2991 headers and numbered chunks. All 63 Git blob IDs are in tools/spf-1.51.1-nav-blobs.tsv in this NQT release source. See the upstream [license and third-party notices](https://github.com/cjber/shortest-path-forever/blob/02701558e105a57de191dbf7f0e23c76c5434bbc/THIRD_PARTY.md) and [terrain baker source](https://github.com/cjber/shortest-path-forever/tree/02701558e105a57de191dbf7f0e23c76c5434bbc/tools/baker).

The upstream files describe terrain baked from WoW Forever build 1.60.1.71139 with TrinityCore e3916b2adcf2f8a70ae33817fc57b6c0266e2fb0. From the tagged NQT repository:

    node tools/verify-spf-nav-source.cjs /path/to/upstream/Nav 1.51.1
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteWorld0.lua 0 --source-version=1.51.1 --layer-transit --centerline --separate-transit-flags
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteWorld1.lua 1 --source-version=1.51.1 --layer-transit --centerline --separate-transit-flags
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteTiles.lua 2991 --source-version=1.51.1 --layer-transit --centerline --separate-transit-flags
    node tools/build-nqtdb-dry-components.cjs NQT NQT/NQTDBDryComponents.lua
    node tools/stabilize-nqtdb-components.cjs /path/to/previous/NQT NQT NQT/NQTDBDryComponents.lua
    node tools/build-nqtdb-landmark-pilot.cjs NQT NQT/NQTDBDryLandmarks.lua

NQT retains reciprocal dry base steps. It excludes water, one-way edges, drops, unverified floor transitions and restricted clearance. Narrow edges require a dry centerline in both directions, two dry endpoints and a verified height change. Stacked cells are transit-only; narrow-only cells cannot be guessed as a destination. The stable-label step preserves the old identifier of a component when its unchanged cells still belong to one corresponding region. Actual splits keep distinct identifiers and are not reconnected. The component and landmark indexes derive from the converted grid: they contain no upstream routes or transport records. The continent files encode empty runs, direction masks and signed height deltas. NQT uses its own solver and does not require the Shortest Path Forever addon. The package contains no upstream runtime, transportation data, world textures, or Blizzard client files.

## WoW Forever 1.60.1.71346 compatibility

The routing build allowlist is exact. The verified 71346 client can reuse
the already-verified 71309 outdoor collision atlas. The two Blizzard CASC
roots (71309 aa6d137857a2daef1c796899b9267d40; 71346
0ad1552b7299c829e1bd68f637857b0c) changed 76 file IDs; none classify as
terrain, collision models, or tile placements. All three WDTs and their
14,368 direct file identifiers remain unchanged, as do the map, liquid,
display, and trigger table exports checked for routing. This does not
allow an unknown client build or prove live gameplay coverage.

## Scoped Durotar floor link

The four reciprocal links on the lower dry strip in World 1, tile 1185,
and the limited typed approach samples in tiles 1184, 1185 and 1234
derive from the same attributed GPL-3.0-or-later SPF v1.51.1 terrain
bake. The source chunks are `Nav1_16.lua`
(`b973ca915fb9fadc901b0610deac3a229069f63c`) and `Nav1_17.lua`
(`e3352874b521c87b6a66156005de7d3d072e7fda`). All 63 archived Nav
blob IDs match the pinned source manifest exactly. The addon does
not install or import the upstream router, transports, or client files.
Only the explicitly named reciprocal dry layer-to-layer steps are
admitted, and the competing higher faces remain separate. Ordinary
start/destination admission is unchanged; isolated traces require
compatible live floor evidence. Local admission scores derive from
the exact converted terrain, these typed approaches, and faction
restrictions. This is not generic cave, swimming or phase coverage.

## Scoped Teldrassil coast floor link

The three reciprocal dry links in world 1, tile 1979 and their signed
typed approach records derive from the same attributed SPF v1.51.1
GPL-3.0-or-later terrain. The source is `Nav1_31.lua`, blob
`e0ccbf3d65c07c62e16b988496985df486f5abde`. The exact source trace
is 1055/0 → 1056/1 → 1057/1 → 1058/0; the three physical connections
are distinct from the higher surfaces at these coordinates. Neither
typed terminal is admitted as an ordinary destination or player origin.
This only covers the proven Alliance outdoor approach, not ships,
ports, phase changes, other floor transitions, or all of Teldrassil.

## Scoped Zephras Isle 1.60.1.71542 terrain

The separate `NQTDBZephras71542.lua` grid derives exclusively from Shortest Path Forever's proposed 71542 terrain rebake, https://github.com/cjber/shortest-path-forever/tree/c5f657d7f5b91d584e92b58371e7212191bb08ce, `Nav/Nav2991.lua` (blob 07def7ccf82a952b4a57bec99044f9097f305b2d), and `Nav/Nav2991_1.lua` (blob e567fed5fd85a5bda04da7c9bfbb292b8faec13e). The upstream PR is unmerged. Derived terrain only is distributed under GPL-3.0-or-later; no upstream runtime, road trails, game client files, or concealed coordinates are included. Its 25 tiles were independently decoded with the upstream floor restoration routines, retaining only ordinary dry base cells, excluding extra floors and off-center stands, restricted clearance, one-way links, and unchecked diagonals. The resulting 23,053 nodes and 139,170 reciprocal directed edges are restricted to current build 71542, world 2991 and live chart 2521. Native position, inverse projection, dry footing, and live origin height are required; no route where data or coordinates are unavailable is implied. The older grid and all other build guards remain unchanged. To reproduce the derived grid witness, copy RouteData.Zephras71542.verify.py and NQTDBZephras71542.lua into a scratch directory with the exact upstream Nav2991.lua, Nav2991_1.lua, tools/pack_nav_columns.py and tools/pack_nav_clearance.py from the pinned revision above. Run python RouteData.Zephras71542.verify.py; it independently decodes and compares the full published payload.

## Eastern Kingdoms and Kalimdor 1.60.1.71542 terrain
This independent conservative dry graph is derived only from the proposed
current-build rebake by Shortest Path Forever (GPL-3.0-or-later), commit
c5f657d7f5b91d584e92b58371e7212191bb08ce. Upstream PR 1768 remains unmerged.
The exact 60 source chunks and hashes are listed in RouteData.Mainland71542.source.json.
Source: https://github.com/cjber/shortest-path-forever/tree/c5f657d7f5b91d584e92b58371e7212191bb08ce/Nav
The derived terrain modules use GPL-3.0-or-later. No upstream runtime, client
files, proprietary route trails, or hidden coordinates are copied. Obtain the
pinned upstream files and tools/pack_nav_columns.py and tools/pack_nav_clearance.py.
In a scratch directory rename the source manifest to source-manifest.json,
and run the included convert, verify, component, and split scripts in that order.
The graph retains 736 and 979 source tiles, respectively. Independent decoding
validated 662262 and 910887 nodes, 3958580 and 5737610 directed reciprocal edges,
and all components, including cross-tile links. Clearances, layered or off-center
restricted cells, water, and unverified diagonal steps are conservatively excluded.
The current-build walking engine uses only the new geometry and its own component
indices on ordinary mainland charts; the archived datasets and scoped city
provider remain separate. Same-cell endpoints are routed to validated graph
centers. An unverified final segment is labelled a verified approach only rather
than an exact route. Current native map and foot state remain prerequisites;
positive contradictory height or body position is rejected. No full coverage
or live-client verification is claimed.

## Exact 1.60.1.71619 static dry-geometry parity

Blizzard's public `wowf` build manifests identify build configs
`8974db196b2e67b4609f41ce1a88f552` (71542) and
`2544a6cbf19971cf97258bcc87b3285c` (71619). Their authenticated decoded roots
have MD5s `68e9966c7dfd8acd18bca499f7770ebb` and
`f61686def5abb32f789b2727d9bda249`, respectively. All 917 block metadata
headers, file-data-ID and name-hash arrays match; both roots describe
2,433,339 entries. Exactly 135 content-key entries changed, corresponding to
63 distinct file data IDs. All are identified by the public community
listfile (SHA-256
`87da20f122fc27af8c305caee0610c5fd8a9d91e0cf17b4290e8d3ab5f5b5442`):
DB2 spell, item, condition, cooldown, appearance, creature display/movement,
mount, criteria, conversation, hotfix/global strings records; exception
handler/loader DLLs; and Blizzard's shared Network settings Lua. No
terrain, WDT/ADT, WMO/M2, physics or world-collision file changed. The
Map, UiMap, UiMapAssignment, AreaTable, LiquidType and AreaTrigger exports
are byte-identical. Sources: https://wago.tools/api/builds,
https://us.cdn.blizzard.com/tpr/wow/, and
https://github.com/wowdev/wow-listfile/releases/latest .

The strict static dry graphs admitted on build 71542 may therefore be
used on exact build 71619 only, under the same chart, native position,
faction and grounded proof rules. This does not certify NPC/actor
movement, changed spells or transport, dynamic server phase, city
interiors, layered terrain or any other build. No new graph or game
client assets are bundled. Darnassus and other cities remain excluded
from ordinary-zone admission. Where a readable Nearby Services or exact same-chart native pin
has no verified walk, the existing minimap meter labels the compass
bearing and horizontal map distance as destination-only, without
drawing invented walking geometry.

## Darnassus verified service-area approach overlay (unnumbered candidate)

CityApproachProofData.lua is an original conservative derived subset of the
GPL-3.0-or-later SPF terrain sources at commit
`c5f657d7f5b91d584e92b58371e7212191bb08ce`, with the same attribution,
source files and static build parity described above. It contains 1,258
grounded, centered cells and 3,918 reciprocal directed cardinal dry edges
in three independently connected components, with all competing source
surface heights retained. No raw terrain or runtime third-party route code
is included in the new module. Every included edge has positive reciprocal
signed source evidence; no diagonal, arbitrary corner, water, inferred
doorway, or priced-only edge is admitted. Exact 71542 and 71619 only.

Six service areas have a uniquely recorded center in these components:
Jartsam, Lelanai, Me'lynn, Mydrannul, Alaindia's north location and Jaeana's
north location. Jartsam and Lelanai have actual 71542 player interaction
position reports dated 2026-12-23 from Efficient Games (CC BY 4.0),
https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md .
The source NPC snapshot SHA-256 is
`bb00a3e0fcfd72834f4c0805615c2919c380263093165405fca713ddf48c612a`.
Lelanai's reported vendor gossip and position supply a current vendor
entry rather than a historical innkeeper reference. The other catalog
vicinities are corroborated by Forever Scout player reports
(https://guide.wow4ever.se/en/npc/4159, /4241, /3562, /4169).
None supplies a verified NPC Z or final doorway/interaction connector.

The separate purple CITY APPROACH visual is not an ordinary walking
route, does not replace quest navigation, and never authorizes arrival,
automatic pin removal, cross-component travel or the unverified last
segment. It requires an exact NQT-owned native service pin and positive
live reciprocal position, actual grounded body height and a unique
signed center (or a narrowly measured flat signed centerline). Stock
full-map and minimap projections are independently guarded. Unreadable,
changed or contradictory owners, floors, charts or view geometry
withdraw the display. Unsupported trainer floors, including Darnassus
Druid trainers, retain destination-only pins. No actual game-client
testing or full city-coverage claim.

### Darnassus layered endpoint exclusion

The same independently verified nine attributed static navigation tiles supply 3,281 positively observed multi-surface cells encoded as 1,068 inclusive y-ranges across 88 x-rows. On the supported 71542 and 71619 static-parity builds these cells deny automatic arrival on ambiguous 2D native waypoints. They do not grant a walk route, identify an NPC floor, or establish arrival authority. Explicit user clearing remains available.

## Exact multi-surface terrain supplement, build 71542 / 71619

The independent NQT layered walking engine and supplemental geometry are
derived from the already identified GPL-3.0-or-later SPF 71542 terrain
snapshot (commit c5f657d7f5b91d584e92b58371e7212191bb08ce).
The signed 71619 terrain parity documented above remains the applicable
build gate. The original terrain modules and base graph are unchanged.
The source uses base heights in two-yard units and supplemental floor
heights in whole yards. The importer normalizes both to whole yards and
preserves distinct layer landings, standing offsets, terrain and ceiling
context. Packed clearances distinguish source-certified walking adjacency
from straight dry segment clearance; the latter is deliberately not
inferred from topology. A dotted leg indicates the next connected terrain
point, not an assertion that a literal straight line is clear.

The supplemental files are GPL-3.0-or-later and the exact generation scripts
are included (RouteData.Layered71542.convert.py, .split.py, .verify.py).
Use the existing sealed .source.json as source-manifest.json with the pinned
public Nav modules and upstream decoder helpers pack_nav_columns.py and
pack_nav_clearance.py. Invoke the converter with SOURCE, the directory of
the original bundled current graph (BASE_NQT), and RAW_OUTPUT; then run
the verifier and splitter against that output. No client extraction or
upstream runtime is included. No priced falls, scripted movement, or
invented teleport paths are imported. Raw reciprocal dry/equal-height
steep adjacency and existing faction boundary policy are retained.
An explicitly source-clear one-cell approach stitch connects the
supplement back to the ordinary graph without recursively expanding it.

Independent packed verification, including cross-tile reciprocity:
- World 0: 1,307,365 supplemental node records, 8,095,974 directed links.
- World 1: 1,638,625 supplemental node records, 10,061,462 directed links.
- All 18,157,436 directed links admitted reciprocally by independent decoding;
  10,445,698 carry an adjacency-only advisory designation.
- Exact 71542 derived packed world SHA256 values before splitting:
  world 0 46defe1699c6a0f4b9bd6897977d99417052c89e7ac5886f543417eb2904f87a;
  world 1 9721faa589f1acbd54cf494d16109f8d993b63b3a32dc7f4cd11d144e6831beb.

Representative quest-floor evidence (current Forever public pages) is
scoped to exact quest/objective identity and recorded locations:
- Goldtooth #87, Bernice's Necklace #981, NPC #327: current Forever
  location inside the mine, 41.71/78.03:
  https://www.wowhead.com/forever/quest=87/goldtooth
  and https://wowforever.gg/en/atlas/knowledge/npcs/goldtooth-n327/ .
- Supervisor Fizsprocket #765, item #4819, current Forever Mulgore source
  points: https://wowforever.gg/en/atlas/knowledge/quests/supervisor-fizsprocket-q765/ .
- Fizsprocket's Notes #98424, all three required pages inside the mine:
  https://wowforever.gg/en/atlas/knowledge/quests/fizsprocket-s-notes-q98424/ .
- The Scrimshank Redemption #10, item #8593/object #144053:
  https://www.wowhead.com/forever/quest=10/the-scrimshank-redemption .
  Two reachable candidate cave floors at the recorded XY coordinate
  remain ambiguous; a two-dimensional pin cannot independently establish
  the exact floor. Do not guess or mark completion there.

The addon consumes ordinary exposed position and map APIs, never movement
automation or inaccessible aura data. UnitPosition may omit usable
elevation; unknown/zero vertical data is never treated as a known floor.
A single surface or a positively established reciprocal adjacent
continuation can maintain floor identity, but cold overlapping surfaces
require further evidence. An unverified route ends at a clearly labeled
approach or direction-only bearing, not a false walking path or arrival.

## Multi-modal journeys and directed transport approaches

The transit coordinator uses the bundled measured Forever taxi topology for
71542/71619, filtered by native discovery and faction, and the existing
source-recorded ferry, zeppelin, tram and lift stages. Walking costs use
the above retained reciprocal geometry and faction restrictions. Boat and
zeppelin vehicle anchors are distinct from dry standing locations. Where
a corresponding exact dry boarding/arrival path is not documented, a
bounded search of the source graph may identify a reachable approach, but
the unrecorded vehicle gap is not represented as a walkable edge, a total
ETA, or a shortest-route recommendation. Manual boarding and native
arrival are required before the next leg. No portal shortcut is assumed.

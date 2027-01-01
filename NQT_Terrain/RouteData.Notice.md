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

## Negative-only cell connectivity index (71542 / 71619)

`CaveWorldComponents.lua` is a derived compact index of the already
bundled, attributed static graphs described above. It does not add or
change any route, terrain, movement, or transport edge. For reproducible
source input, use the official NQT 1.5.2371 Forever package, SHA-256
`6b61ddf826d37dc47d9bf1f3dcf74b00f1538eedaf400d5773e0ad872a359ea5`.
The index and generator remain GPL-3.0-or-later under the existing SPF
source attribution and license.

From the addon source directory:

    python RouteData.LayeredConnectivity71542.py <NQT-1.5.2371.zip> <output-directory>

The generator decodes the current-build ordinary components and layered
records, deliberately collapses all coincident floors to one cell, retains
all previous ordinary component connections even when a cell is overlaid,
and merges every declared supplemental neighbor-cell connection. This is
a conservative *superset* of possible static walking connectivity. The
independent decoding verifies all 1,573,149 ordinary nodes and 9,696,190
directed ordinary edges, all 2,945,990 supplemental records and
18,157,436 declared supplemental edges, all sparse source offsets and
all emitted lookup anchors. The same label is never evidence of a
reachable path, compatible floor, or arrival. Different positive labels
can reject a static walking query only once both exact graph nodes have
already been admitted. Unavailable source data, unsupported build or
changed graph source disables the optimization and leaves the existing
solver responsible. Bounded 64-cell RLE anchors limit lookup work.
The source uses no game-client extraction or live-client testing.

## Typed Zephras outbound skycutter dry approaches (71542 / 71619)

`NQTDBZephrasTransit71542.lua` is an exact component index of
`NQTDBZephras71542.lua` (SHA-256
`7a50126f8157ef7af9870ef6ab30a1250570cd033c7a9763b7c45e003f6dfd65`).
It adds no route edge, terrain or floor. The independent decoder checks all
25 source tiles, 23,053 dry ordinary cells, 139,170 directed reciprocal
edges and exactly 298 connected components. Source and data remain
GPL-3.0-or-later under the existing SPF attribution above. To reproduce:

    python RouteData.ZephrasTransit71542.py <NQT-1.5.2371.zip> <output-directory>

The exact current 71619 TaxiPathNode export (see the taxi evidence above),
SHA-256 `b0c6a777dbd934bf299c41feda0ed0a3f4845bbf58b373115724e6c6abb585c8`,
records the outbound vehicle stops on paths 11398 and 11457. The named
quest exits and destinations are independently documented by the live
Forever Wowhead quest records:
- 94946, The Magical City of Dalaran:
  https://www.wowhead.com/forever/quest=94946/the-magical-city-of-dalaran
- 95349, The Earthen Ring:
  https://www.wowhead.com/forever/quest=95349/the-earthen-ring

The moving vehicle anchor is not a walking vertex or standing altitude.
Only the current held, ready and actively tracked exact race/faction
exit quest, current ordinary native body position, signed source floor
and reciprocal outdoor chart permit a bounded dry approach candidate.
Different positive strict components exclude a candidate; a matching
component never establishes path availability. The existing strict
graph search proves the selected dry approach, including every adjacent
centerline and source height, with no fabricated endpoint connector.
Standing at the dry approach is not boarding, landing or quest completion.
No return ride, waiting time, remaining route or automatic boarding is
inferred. After a positive native location change, the route may be
replanned from the actual new position. No live-client tests are used.

## Exact layered negative-only connectivity refinement

`CaveWorldLayerComponents.lua` is an independently derived exact-layer
connectivity index of the same attributed GPL-3.0-or-later 71542 terrain
and signed 71619 parity. It uses the runtime's actual source row precedence:
an overlay replaces the corresponding ordinary base cell, blocked source
rows are excluded, and only positive reciprocal directional layer edges
are joined. Faction and other restrictive runtime policies are omitted
from this static graph, so every actual runtime edge is included; the
layer labels are a negative-only connectivity superset, never evidence
that a walk, a boarding gap, a physical arrival or an optimal route exists.
A missing label, altered source, unsupported build or ambiguous floor
grants no negative authority. The existing coarse cell graph remains a
separately verified fallback. The optional exact refinement is consulted
only where coarse connectivity cannot establish disconnection.

The source graph is unchanged. An independent exhaustive decoder compared
1,609,225 and 2,088,405 actual unblocked source nodes, 11,027,902 and
14,486,994 directed reciprocal layer edges, and all source tile/row
coverage in worlds 0 and 1. It also verified that blocked records have no
exact-layer labels. The optimized delta-key and RLE representation
reproduces every exact source label. Runtime acquisition shares the earlier
coarse graph-byte witness and validates the exact source identities; its
lazy layer reader is valid only within that immediate synchronous scope,
and callers reacquire after yield or owner/source changes.

To reproduce from the exact official NQT 1.5.2371 Forever archive
(SHA-256 6b61ddf826d37dc47d9bf1f3dcf74b00f1538eedaf400d5773e0ad872a359ea5):

    python RouteData.ExactLayerConnectivity71542.py <archive.zip> <output-dir>
    python RouteData.ExactLayerConnectivity71542.pack.py <output-dir>/exact-data.lua <output-dir>/CaveWorldLayerComponents.lua
    python RouteData.ExactLayerConnectivity71542.split.py <output-dir>/CaveWorldLayerComponents.lua <chunk-output-dir>

These portable scripts derive only static attributed graph labels from
the already distributed source geometry. No additional client files,
upstream executable runtime, protected API access or route topology are
introduced. Distribute only the deterministic split form (15 inert data chunks, the
initial data header and final reader), never the monolithic intermediate
plus chunks. All 5,565 encoded strings and the complete shared reader tail
are byte-identical to the sealed monolith. The exact TOC sequence is
CaveWorldComponents.lua, CaveWorldLayerComponentsData.lua,
CaveWorldLayerComponentsData_01.lua through _15.lua in numerical order,
CaveWorldLayerComponents.lua, then CaveWalking.lua. A missing, duplicate,
reordered, malformed or wrong-version chunk disables the optional exact
reader without changing the existing coarse source proof.

### Connector-size coarse connectivity distribution (optional packing)

When connector-sized source blobs are needed, the already attributed
coarse `CaveWorldComponents.lua` source module can also be distributed as
its deterministic split form. All 3,430 encoded cell label and index
strings, and the complete source receipt reader tail, are byte-identical
to the original sealed monolith. There is no additional graph scan or
new route data. A missing, duplicate, reordered, malformed or wrong-version
coarse chunk withholds its static proof; ordinary source search and other
valid navigation providers retain their own authority. The exact-layer
shared refinement requires a current coarse source receipt and therefore
does not claim negative evidence when the coarse assembly is incomplete.

To reproduce, first generate the previously documented coarse monolith
from the official 1.5.2371 archive with
`RouteData.LayeredConnectivity71542.py`. Then:

    python RouteData.LayeredConnectivity71542.split.py <output-dir>/CaveWorldComponents.lua <coarse-chunk-dir>

Distribute only one coarse representation. For the split representation,
the precise TOC sequence after the existing CaveWorld1 chunks is
CaveWorldComponentsData.lua, CaveWorldComponentsData_01.lua through _07.lua
in numerical order, CaveWorldComponents.lua, then the exact-layer data
header/chunks and final reader (if included), followed by CaveWalking.lua.

## Public Thunder Bluff lift dry vicinities (71619 only)

`NQTPublicLiftApproaches71619.lua` is a small GPL-3.0-or-later derived
data table of four existing, unambiguous centered noncave dry graph
nodes. It adds no terrain edge, dynamic car geometry, or floor
transition. These are public-lift **vicinity** points, not exact
boarding or exit landings. Their distances from independently
corroborated shaft anchors are 16.65–26.69 yards. Manual movement to
and aboard the lift is necessary and the remaining gap is unmapped.

Sources and reproducibility:

- The original attributed SPF 71542 terrain and the exact 71619 static
  parity evidence above, including the current official NQT 1.5.2372
  package SHA-256
  `078276f605beee63ee9c77718705245fec620e511ae8f4128da3b98024886c6f`.
  Four current source rows and the exact static component labels are
  decoded directly from this package; the generator never adds links.
- Current build 1.60.1.71619
  [TransportAnimation CSV](https://wago.tools/db2/TransportAnimation/csv?build=1.60.1.71619),
  SHA-256 `d734b9cc688c122e2e57cd0c890a3d0545034d48c8a377dfa4da0df50f5836eb`.
  Tracks 4171 (west) and 47296 (north) independently identify vertical
  motion of 61.498 and 71.476 yards. These animation facts corroborate
  lift identity; the addon does not use them to predict a ride.
- Historical cMaNGOS classic-db public transport spawn records, pinned
  to revision 22b51464f162 in
  [Polestar's factual test fixture](https://github.com/Polestar-Guides/polestar/blob/9f56f01aac0498f838c356a80ffac883a151de69/rust/tests/golden/travel/input/sources/cmangos/22b51464f162/transit.json)
  (SHA-256 `4504f652e13ac771d2a7ba87c7f7a3881e42bee8f3f84446f5a69c467cb3d76d`).
  The fixed shaft records are historical corroboration, not a live
  position provider; no upstream runtime is included.
- Independent matching exact shaft identities and heights are present
  in SPF's pinned public
  [lift boarding source](https://github.com/cjber/shortest-path-forever/blob/c5f657d7f5b91d584e92b58371e7212191bb08ce/tools/lift_boarding.csv),
  Git blob `36ad66be9549e106bf2d19c811b57e38e910f4f2`,
  SHA-256 `6fecca76e7059e82b4a5e88d6be73134bfc7a4c3843947709a5da2289850435f`.
  Those measured native polygon lips are from build 71346. Their
  precise positions are **not** imported as current boarding endpoints;
  the old shaft coordinates and height extremes only corroborate
  the recorded identities.
- Current Forever public [travel route guide](https://www.theoutfitguild.com/travel.html)
  identifies the paired west and north Thunder Bluff elevators as Horde
  travel between Mulgore and the mesas. It does not establish exact
  current boarding coordinates. The exact native build 71619 UiMap and
  UiMapAssignment exports corroborate the two separate ordinary map
  charts (1412 and 1456). SHA-256:
  `1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b`
  and `79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a`.
  These chart bounds establish only a geographical chart witness;
  the runtime must independently obtain native reciprocal projection.

The included deterministic generator independently validates exact
archive and source hashes, static centered single-surface records,
signed dry adjacency, current exact component labels, matching
historical shaft and animation endpoints, and the destination chart
bounds. Reproduce from the official archive and exact factual source
exports using the 1.5.2380 archive (the two previously derived Thunder Bluff
rows remain byte identical in the enlarged source table below):

    python RouteData.PublicLiftApproaches71619.py NexusQuestTools-1.5.2380-forever.zip TransportAnimation.csv transit.json lift_boarding.csv UiMap.csv UiMapAssignment.csv NQTPublicLiftApproaches71619.lua

The runtime still must validate the selected native target, faction,
exact current chart and body height, source node and dry-ground path
before proposing an approach, and observe actual far-side dry
location and elevation before replanning. It cannot infer boarding,
ride completion, an optimal complete route, an ETA, or a connection
across the unmodeled moving lift. No client files or third-party
transport runtime are included. No live game-client test is claimed.

## Public Freewind Post same-chart lift dry vicinities (71619 only)

The same public-lift source generator now also validates the two Freewind
Post shafts in Thousand Needles (native chart 1441). Both ends share a
chart but the exact static graph labels are distinct (471 lower, 4154
upper). The exact current `1.5.2380` ZIP SHA-256 is
`1a54cb89de57b139bbe69fc8584207a989fca12fbe605737f8c231a0f6bfa4eb`.
The three pinned historical/current factual publications and UiMap exports
above are unchanged and independently hashed. The current TransportAnimation
tracks 11898 and 11899 have vertical ranges 129.300 and 129.554 yards;
pinned historical spawn GUIDs 16875/16877 at Freewind are distinguished
from the same object IDs at Great Lift by the exact shaft coordinates.
The prior 71346 boarded-lip records independently corroborate shaft
ownership and height. The newly selected eight total lift dry nodes
(including four retained Thunder Bluff nodes) are ordinary current exact
centered terrain cells, not moving-platform coordinates or new graph edges.
Freewind's four cells are 11.91–20.67 yards from historical shaft anchors.
Great Lift is not added: its sampled current upper and lower candidates
share component 471 and do not establish a disconnected-floor lift route.

Reproduce the complete now-four-pair table using the exact current archive:

    python RouteData.PublicLiftApproaches71619.py NexusQuestTools-1.5.2380-forever.zip TransportAnimation.csv transit.json lift_boarding.csv UiMap.csv UiMapAssignment.csv NQTPublicLiftApproaches71619.lua

The planner must positively prove direct-ground disconnection, exactly
match current dry source/target components, and solve both ground portions
with the native direction-aware provider before it may suggest a walk to
a lift vicinity. It displays no lift ride or total journey timing, and
never claims a lift traversal. Only a positively observed current native
physical body at the distinct dry arrival component (not a chart-change,
unknown/zero altitude, or moving lift), authorizes replanning from the
current physical location. The user boards manually.

## Public Darnassus / Rut'theran portal dry vicinities (71619 only)

`NQTPublicPortalApproaches71619.lua` is a small GPL-3.0-or-later data
table of two existing unambiguous centered dry source cells. It supplies
an Alliance public portal **vicinity**, not a modeled teleport,
boarding endpoint or new terrain connection. The native current
portal trigger centers and radius are retained only as source
corroboration; both signed dry approach points lie outside the
corresponding ten-yard trigger radius. The unmodeled final step into
the portal remains manual. The addon does not trigger a portal and
does not infer successful travel from the current phase, proximity,
historical endpoint or direction.

- Exact official NQT 1.5.2372 (SHA-256
  `078276f605beee63ee9c77718705245fec620e511ae8f4128da3b98024886c6f`)
  supplies the existing credited current static graph and its exact
  layer labels. No link, terrain cell or topology index is modified.
- Exact 1.60.1.71619 public client factual CSV exports
  [AreaTrigger](https://wago.tools/db2/AreaTrigger/csv?build=1.60.1.71619)
  SHA-256 `c42305d819d250a0003159458f458c17f0720ae1561194fdc1283d7e530f8a8e`
  and [AreaTriggerActionSet](https://wago.tools/db2/AreaTriggerActionSet/csv?build=1.60.1.71619)
  SHA-256 `c3e7eca0a39ba67b26f784524943e69bc0581f3c8ff1e6a4c88495609fc9cb6b`
  independently identify current unphased mainland records 527
  (Darnassus chart 1457) and 542 (Rut'theran / Teldrassil chart 1438),
  with radius ten and distinct action-set IDs 18536 and 18537.
  The action-set values do not establish a current teleport destination.
- Pinned historical cMaNGOS classic-db reciprocal exit factual records
  in the [same public test fixture](https://github.com/Polestar-Guides/polestar/blob/9f56f01aac0498f838c356a80ffac883a151de69/rust/tests/golden/travel/input/sources/cmangos/22b51464f162/transit.json),
  SHA-256 `4504f652e13ac771d2a7ba87c7f7a3881e42bee8f3f84446f5a69c467cb3d76d`,
  corroborate opposite portal geography. Both independently current
  unique dry source points are within two yards of the historical
  reciprocal exit witness, approximately 15.16 and 15.55 yards away
  from the opposite exact current trigger. Historical coordinates are
  not asserted to be the live teleport result.
- Current Forever public [travel route guide](https://www.theoutfitguild.com/travel.html)
  confirms this public Alliance portal pair. Current native chart
  metadata is independently corroborated by exact 71619 UiMap and
  UiMapAssignment exports listed above; live native reciprocal
  projection and source-floor position are required before any
  approach.

Reproduce the deterministic independent decoder from the exact
source exports and official archive:

    python RouteData.PublicPortalApproaches71619.py NQT-1.5.2372.zip AreaTrigger.csv AreaTriggerActionSet.csv transit.json UiMap.csv UiMapAssignment.csv NQTPublicPortalApproaches71619.lua

Runtime admission still requires the current exact native target,
Alliance, actual chart and grounded source body, a positively
disconnected direct ground result and actual dry local walk proofs on
both sides. Only actual observed far-side native chart, position and
ground height/source region can trigger replanning from that
location; no fictitious teleport completion, optimal full route or
ETA is inferred. No actual game-client test or other-addon transport
runtime is included.

## Negative-only Zephras native arrival ambiguity mask (71619 only)

`NQTDBZephrasArrivalAmbiguity71542.lua` is a 98-cell sparse exclusion mask
with no heights, floor IDs, new route nodes, edges, costs or affirmative
arrival claim. It derives solely from the already attributed Shortest Path
Forever PR #1768 source revision
`c5f657d7f5b91d584e92b58371e7212191bb08ce`:

- [Nav2991.lua](https://github.com/cjber/shortest-path-forever/blob/c5f657d7f5b91d584e92b58371e7212191bb08ce/Nav/Nav2991.lua),
  SHA-256 `fe386466044c0df03f8e3b44df5b5f82f2e6722bd45afef8c9c70a426455990e`.
- [Nav2991_1.lua](https://github.com/cjber/shortest-path-forever/blob/c5f657d7f5b91d584e92b58371e7212191bb08ce/Nav/Nav2991_1.lua),
  SHA-256 `96b784a50b248102b7be3c154a091b2dade4c527908dd86bc717b84d472e45f6`.

The raw source is build 71542. The signed 71619 terrain/collision and
Map, UiMap and UiMapAssignment parity above is the static source identity
basis; it is not a claim about dynamic live terrain or a positive path.
The mask is deliberately restricted to exact build 71619, world 2991,
Zephras chart 2521, and the exact installed strict source graph and native
pin identity. It only prevents clearing a two-dimensional pin when at
least two distinct-height, centered dry source floor records each have a
reciprocal clear cardinal dry source neighbor, excluding wet, narrow,
one-way, drop and off-center qualifying floor witnesses. One reciprocal
dry neighbor has a source-recorded off-center stand; no neighbor geometry
is included in this mask. The raw census is 25 tiles,
67,583 represented records, 10,852 cells with extra floor records, 98
admitted ambiguity cells and 196 qualifying distinct floors. Both separate
raw decoder implementations reproduce the same 98 cells. Absence is not
proof of uniqueness, reachability or arrival; pre-existing behavior is
preserved outside the admitted negative evidence. The strict Zephras
source graph is SHA-256
`7a50126f8157ef7af9870ef6ab30a1250570cd033c7a9763b7c45e003f6dfd65`.

Build-time reproduction from the exact pinned raw files and already
attributed codec source directory; neither Python script runs in-game:

    python RouteData.ZephrasArrivalAmbiguity71542.py RAW_NAV SOURCE_CODEC BASE_NQT NQTDBZephrasArrivalAmbiguity71542.lua
    python RouteData.ZephrasArrivalAmbiguity71542.verify.py RAW_NAV SOURCE_CODEC NQTDBZephrasArrivalAmbiguity71542.lua

Load this small data module after `NQTDBZephrasTransit71542.lua` and before
runtime readers; do not replace the strict graph or add a second topology.
The original source and derived mask retain GPL-3.0-or-later attribution.

## Gol'dir event-floor approach (71619 only)

Current Forever quest 503 has exact two-objective records: item 3704
(objective 380595) and AreaTrigger 178 (objective 385481), both count 1.
Data from [Efficient Games](https://efficient.games), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), filtered exact
IDs from [current 71619 quest export pinned d342e7ac](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/quests.enUS.json)
(SHA-256 `9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b`).
The [71619 AreaTrigger CSV](https://wago.tools/db2/AreaTrigger/csv?build=1.60.1.71619)
(SHA-256 `c42305d819d250a0003159458f458c17f0720ae1561194fdc1283d7e530f8a8e`)
records a world-0 unphased sphere of radius 5 at
(683.77099609375, -912.14398193359, 174.5). The
[71619 UiMapAssignment CSV](https://wago.tools/db2/UiMapAssignment/csv?build=1.60.1.71619)
(SHA-256 `79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a`)
records outdoor chart 1416 (assignment 46726). The current
[Forever quest entry](https://questing.wiki/wow-forever/quests/503/)
corroborates Horde eligibility and the Alterac Mountains task; historical
comments on [Wowhead's Forever quest entry](https://www.wowhead.com/forever/quest=503/goldir)
corroborate the inn's upper floor, not current terrain geometry.

The exact shipped current mainland layer graph's marker cell (2095,823)
has three coincident surfaces at z172, z158 and z165. Only one represented
nonblocked source stand in the surrounding 3-by-3 cells is within the
existing radius-minus-one safety margin: layer 0 at (2096,823),
(684.7636815920396, -914.6144278606964, z172), separation 3.652 yards.
The marker-cell upper stand is 4.101 yards from the trigger. This exception
is bound to that exact source stand, not a broader range or arbitrary
nearby floor. Runtime revalidates the entire small sphere, true native
quest owner and exact selected event after the key objective is complete,
Horde faction and current build; wrong, incomplete or opaque objectives,
different owners and unrelated marker locations cannot authorize it.
The special floor scope applies only inside this event sphere, so the
separate key objective and other native markers outside the sphere keep
their existing ordinary routing behavior.

No geometry or crossing edge is added. The source solver still requires
reciprocal edges and current faction policy. Its 111.500-yard offline
demonstration has 13 nodes including four existing source-advisory edges;
these are not independently verified live walking edges. No trigger credit,
NPC interaction, guaranteed walkability, or live-client test is inferred.

## Dun Algaz event-floor route (71619 only)

Current Forever quest 455 records three exact objectives: kill 8 creature
2103 (objective 380271), kill 6 creature 2102 (objective 380272), and
AreaTrigger 175 (objective 385480, count 1). Data from
[Efficient Games](https://efficient.games), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), filtered IDs
from the same pinned 71619 quest export (SHA-256
`9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b`).
The same exact [AreaTrigger CSV](https://wago.tools/db2/AreaTrigger/csv?build=1.60.1.71619)
records an unphased world-0 sphere of radius 20 centered at
(-4086.3601074219, -2610.9499511719, 46.01430130005). The exact chart
assignment is Wetlands 1437; Loch Modan 1432 is used for the independent
cross-chart source approach. The [Forever quest entry](https://questing.wiki/wow-forever/quests/455/)
corroborates the Alliance quest and traversal objective.

The existing exact mainland source marker cell (1496,609) has two
represented exterior surfaces, Z44 and Z60. Both are physically within
the event sphere, but only Z44 lies within the existing explicit-source
height tolerance of 3 yards from the trigger center. The other surface
is nearly 14 yards above the trigger. This named event binding applies
the existing source-height rule and radius-minus-one physical sphere
margin; it does not alter any general graph threshold. If the current
native marker reaches a cell with two eligible source surfaces, the
binding refuses to choose one. No graph node or connection is added.

Only the true native held Alliance quest with both exact kill rows
positively complete and its unfinished native event marker inside the
signed sphere can authorize the binding. Kill markers elsewhere or
inside the sphere before kill completion retain the previous ordinary
routing behavior. The original quest marker, owner and native credit are
not changed. Exact source demo from Wetlands node (1496,597,layer0)
walks 98.450 yards to (1496,609,layer0,z44), all 12 edges signed reciprocal
and nonadvisory. A separate exact terrain source approach from Loch Modan
node (1421,595,layer0) is 1,260.174 yards across 143 nodes, 81 cave nodes,
57 existing source-advisory edges. An offline mock native chart change
through the overlapping source chart bounds preserves all 143 trims of
the same path. Neither a live chart boundary, all walking edges, nor
server event credit is claimed from this offline demonstration.

## Emberstrife's Den native item objective (71619 only)

Exact current Forever quest 4743 (Seal of Ascension) contains one item
objective, item 12324 / objective 383672, required count 1. The current
quest record names Emberstrife in Dustwallow Marsh, and current quest
6570 explicitly identifies Emberstrife's Den. The separate
[Forever quest entry](https://questing.wiki/wow-forever/quests/4743/)
corroborates availability to both factions.

Data from [Efficient Games](https://efficient.games), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), filtered
factual IDs and coordinate observations from the pinned 71619 exports
at commit `d342e7acbd9e20495b244eaaf2feb331f4a72f53`:
[quests.enUS.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/quests.enUS.json)
(SHA-256 `9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b`);
[creatures.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/creatures.json)
(SHA-256 `fad4d6c9b24d68b4833362592c1dd6b004ffdcee0ea1c65df80670a8b089a62f`);
[objectives.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/objectives.json)
(SHA-256 `862d4c0dc17cfdfff8202d3c545a3b46ba804ed538f49618104f2b38509c43de`).
The creature export records one observation/death of NPC 10321
at native chart 1445 (.5693,.8733), world (-5089.7,-3964).
The objective export records one item-gain position at
(.5714,.8698), world (-5077.7,-3974.7). Neither observation is
a measured spawn point, loot-table drop rate, or Z coordinate.

The unchanged exact 71619 UiMapAssignment export maps chart 1445
to mainland world 1. Current terrain at the actor marker cell
(968,641) has a unique cave surface Z40 and coincident mountain
surfaces Z212 and Z216. The rounding-adjacent (968,640) cell has
one cave surface Z40 and mountain surface Z236. The gain marker
cell (970,639) has one cave surface Z38 and mountain surfaces
Z224, Z226 and Z233. The actual selected native marker must match one
of those two documented coordinate receipts under the existing
rounded-coordinate tolerance and the current exact held singleton
quest objective. The binding does not generate a destination or select
a cave floor where multiple eligible floors exist. Optional native
objective/item IDs may be absent only when the exact current singleton
native shape independently matches, and any supplied contradictory
ID, wrong phase, build, owner or faction change revokes this path.

The exact source graph supplies the existing walking geometry.
Offline demos from exterior source node (984,661,layer0) give a
353.011-yard route to actor marker cell (968,641,layer0,z40) for
both factions, and a 330.408-yard route to the gain-marker cell
(970,639,layer0,z38). These source chains contain 17 and 15 existing
advisory edges respectively. The renderer retains their existing
advisory styling; those edges are not independently verified live
walkability. No NPC interaction, item use, loot, credit, or live
game-client result is claimed.

### Exact held starter-cave item objective identity (71619)

The existing Goldtooth (#87, Alliance) and Supervisor Fizsprocket
(#765, Horde) coordinate receipts and terrain topology are unchanged.
The pinned Efficient Games current-build quest export cited above
contains singleton item objectives 380146/item 981 and 380482/item
4819 respectively, quantity one, and the matching quest titles. The
item names and faction context are corroborated by the public Forever
[Goldtooth](https://www.wowhead.com/forever/quest=87/goldtooth),
[Bernice's Necklace](https://www.wowhead.com/forever/item=981/bernices-necklace),
[Supervisor Fizsprocket](https://www.wowhead.com/forever/quest=765/supervisor-fizsprocket),
and [Fizsprocket's Clipboard](https://guide.wow4ever.se/en/items/4819)
entries. No current item-table export or additional coordinates are
claimed here.

The native generated QuestLogDocumentation.lua interface defines the
QuestObjectiveInfo structure with mandatory text, type, finished,
numFulfilled and numRequired, and optional objectiveType: it does not
require an itemID or objectiveID. CreatureInfoDocumentation.lua
identifies the native class token and class ID. For those two exact
current quests only, a stock row missing both ID fields can match the
already supported cave receipt when the ordinary English native item
caption, zero-of-one incomplete objective, held quest identity, faction,
class token and class ID are consistent. Conflicting supplied IDs or
opaque evidence, additional objectives or completed credit do not
qualify. Earlier explicit-ID route support remains unchanged. This
changes identity evidence only, not layer selection, terrain, or route
rendering; ambiguous cave floors remain unknown.

### Ordered native three-item cave objectives (71619)

The existing three Venture Co. Mine objective boxes (#98424) and
Stormrage Barrow Den relic boxes (#98342, #98396, #98404) are unchanged.
The pinned current quest export cited above supplies exactly three
ordered storage slots (0, 1, 2), one item per slot. Fizsprocket's Notes
requires items 281035/281036/281037, objectives 477614/477615/477616.
The three Cat Spirit variants require items 280502/280679/280680 with
objective IDs 477441/477497/477498, 477548/477549/477550, and
477555/477556/477557 respectively.

The exact English captions are corroborated by the public Forever
[Shredder Operation Instructions](https://www.foreverdb.app/en/forever/items/281035/shredder-operation-instructions),
[Barrens Operations Best Practices](https://questing.wiki/wow-forever/items/281036/),
[One "Gerenzo", of Stonetalon](https://wow-forever.gg/db/quests/98424-fizsprocket-s-notes/),
[Relic of the Fang](https://www.wowhead.com/forever/item=280502/relic-of-the-fang),
[Relic of the Claw](https://wow-forever.gg/db/items/280679-relic-of-the-claw/),
and [Relic of the Silent Shadow](https://foreverquestlog.com/items/280680/)
entries. The three-item current packet is authoritative over the
prelaunch four-item quest listing. The Notes packet's Horde race mask
and the Cat Spirit variants' race masks/category 263 are corroborated
by the public [Druid class quest list](https://db.icy-veins.com/wow-forever/quests/categories/druid/),
[Forever class quest entries](https://foreverquestlog.com/items/280680/),
and [Blizzard's faction/race information](https://news.blizzard.com/en-us/article/24302071/wow-forever-meet-the-new-skyborne).
The native Skyborne race identifiers (95/96, corresponding to mask
bits 32/33) are consistent with existing shipped Forever race mapping
and [Forever client race-record analysis](https://daybreakforever.com/discoveries/world).

When the selected native receipt's own row omits both ordinary ID
fields, the complete ordered three-row snapshot must match the exact
captions, item type, zero/one credit, quantity, any supplied optional
IDs, held title, race/faction, and applicable Druid class identity.
Completed non-target rows are accepted only with consistent one-of-one
credit; a completed target row cannot use another row's unfinished
credit. No extra, duplicate, reordered or contradictory stock rows
qualify. Already supported explicit-ID behavior remains unchanged.
Native race and class identity are cross-checked with their ordinary
catalogue data, and only the existing uniquely resolved cave floor
can be authorized. The patch adds no destinations, map points,
terrain links, movement or interaction automation.

### Badlands Uldaman excavation chest objectives (71619)

Two additional source-backed native objective floor receipts cover
Solution to Doom (#709, both factions) and Reclaimed Treasures (#1360,
Alliance). The pinned current quest export identifies respectively
one Tablet of Ryun'eh (item 4631, objective 380371) and one Krom
Stoutarm's Treasure (item 8027, objective 381404). The ordinary held
quest title and current English item caption must match even when
native optional item/objective IDs are supplied. The public Forever
[Solution to Doom](https://www.wowhead.com/forever/quest=709/solution-to-doom)
and [Reclaimed Treasures](https://warcrafthub.com/forever/quest/1360-reclaimed-treasures)
entries independently identify the exterior excavation chests, with
the latter in the North Common Hall (not the separate Horde quest).

Data from [Efficient Games](https://efficient.games), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), factual
object/item IDs and coordinate observations filtered from pinned
71619 commit `d342e7acbd9e20495b244eaaf2feb331f4a72f53`:
[object_details.enUS.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/object_details.enUS.json)
(Git blob `321e27123c27b09b89f22372566491ada5ed00b0`) directly
identifies Ancient Chest 126260 containing item 4631 and Krom
Stoutarm's Chest 124389 containing item 8027.
[loot.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/loot.json)
(Git blob `83d57d507e6ab3914f6bb3ea10280468f94337c8`) separately
records one matching loot window for each object, at native Badlands
chart 1418 (.3925,.1855), world (-6197.2,-3055.4) and
(.3556,.2344), world (-6278.3,-2963.8) respectively. The exact
71619 objectives.json item gain records cited above independently
agree at those coordinates. These are observed loot-window and
item-gain positions, not exact static spawn measurements or a
drop-rate claim. The current native marker must itself match the
corresponding observed receipt within existing coordinate tolerance.

The unchanged exact source graph resolves current receipt cell
(1231,554) to one cave surface Z214 and coincident surface Z408;
cell (1221,565) resolves to one cave surface Z224 and surface Z412.
Adjacent unrelated cells containing two cave floors remain ambiguous.
The binding requires exact current native objective evidence,
ordinary held quest and English caption, correct faction and class
identity, one incomplete item objective (0/1), and no contradictory
supplied IDs. It does not select the higher terrain, generate a
destination, extend the terrain graph or permit automatic movement.


### Darkmist Cavern — Jarl Needs Eyes

Data from [Efficient Games](https://efficient.games), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), filtered
factual quest/item IDs, quest-bound loot and coordinate observations
from pinned Forever build 71619 commit
`d342e7acbd9e20495b244eaaf2feb331f4a72f53`:
[quests.enUS.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/quests.enUS.json),
[loot.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/loot.json)
(Git blob `83d57d507e6ab3914f6bb3ea10280468f94337c8`),
[creatures.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/creatures.json)
and [objectives.json](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/objectives.json).
Quest 1206 has one 40-eye collection objective (item 5884,
objective 381381). Current loot windows from Darkmist Lurker 4377
and Silkspinner 4379 and the current objective-gain position agree
at Dustwallow Marsh chart 1445 (.3294,.2266), world 1
(-2826.5,-2704.2). The [Darkmist Lurker reference](https://warcraft.wiki.gg/wiki/Darkmist_Lurker)
locates this creature in Darkmist Cavern; its Classic/Forever
location is independent of the exact current coordinate observation.
The existing dry layered terrain graph at the projected marker cell
(1252,799) includes surface elevations 54 and 59 yards and a unique
cave elevation 39 yards. The specific qualifying cave node is
(1252,799,layer 1,Z39); other cave/surface cells are not inferred.
Two independent actual connected nonadvisory paths from nearby
surface positions reach this node via existing terrain edges,
with no generated link. The binding is restricted to the exact
current native observed marker, ordinary held quest/title and
English item caption, positive ordinary class and either faction,
and the unfinished singleton item count 0–39/40 with no contradictory
supplied IDs. It preserves the ordinary policy at the other exterior
loot locations and all unrelated catalog/marker coordinates. It
does not claim these observations are exhaustive spawn locations,
predict drop rates, create a new destination, or permit movement.

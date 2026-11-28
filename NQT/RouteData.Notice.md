# NQTDB route data attribution and source

**Shortest Path Forever by cjber and contributors**, version 1.50.1, [signed source revision db1f032](https://github.com/cjber/shortest-path-forever/tree/db1f032961a0017edea48bcb1da19fbb02e775d1). NQT's derived terrain data and topology indexes are distributed under [GPL-3.0-or-later](RouteData.License.txt).

The [pinned upstream Nav directory](https://github.com/cjber/shortest-path-forever/tree/db1f032961a0017edea48bcb1da19fbb02e775d1/Nav) supplies the Nav0, Nav1 and Nav2991 headers and numbered chunks. All 61 Git blob IDs are in tools/spf-1.50.1-nav-blobs.tsv in this NQT release source. See the upstream [license and third-party notices](https://github.com/cjber/shortest-path-forever/blob/db1f032961a0017edea48bcb1da19fbb02e775d1/THIRD_PARTY.md) and [terrain baker source](https://github.com/cjber/shortest-path-forever/tree/db1f032961a0017edea48bcb1da19fbb02e775d1/tools/baker).

The upstream files describe terrain baked from WoW Forever build 1.60.1.71139 with TrinityCore e3916b2adcf2f8a70ae33817fc57b6c0266e2fb0. From the tagged NQT repository:

    node tools/verify-spf-nav-source.cjs /path/to/upstream/Nav
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteWorld0.lua 0 --source-version=1.50.1 --layer-transit --centerline --separate-transit-flags
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteWorld1.lua 1 --source-version=1.50.1 --layer-transit --centerline --separate-transit-flags
    node tools/import-spf-grid.cjs /path/to/upstream/Nav NQT/NQTDBRouteTiles.lua 2991 --source-version=1.50.1 --layer-transit --centerline --separate-transit-flags
    node tools/build-nqtdb-dry-components.cjs NQT NQT/NQTDBDryComponents.lua
    node tools/build-nqtdb-landmark-pilot.cjs NQT NQT/NQTDBDryLandmarks.lua

NQT retains reciprocal dry base steps. It excludes water, one-way edges, drops, unverified floor transitions and restricted clearance. Narrow edges require a dry centerline in both directions, two dry endpoints and a verified height change. Stacked cells are transit-only; narrow-only cells cannot be guessed as a destination. The component and landmark indexes derive from the converted grid: they contain no upstream routes or transport records. The continent files encode empty runs, direction masks and signed height deltas. NQT uses its own solver and does not require the Shortest Path Forever addon. The package contains no upstream runtime, transportation data, world textures, or Blizzard client files.

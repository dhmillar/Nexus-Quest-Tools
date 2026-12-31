# Herbalism guide route overlays — 1.5.2565

Scope: user-specified [WoW Forever Herbalism Leveling Guide](https://www.wow-professions.com/forever/herbalism-leveling-guide). All 18 distinct source illustrations, 22 separate path components, 1,361 vertices. The two faction Zephras illustrations are the exact same file; the native outdoor chart is 2521. No image, artwork, guide prose, labels, arrows or cave annotation shipped.

Every full-source illustration was fetched once, SHA-256 recorded, then compared against the unmarked map published by the Forever wiki as native game-client art. After compensating source raster dimensions, separate ORB feature extraction, descriptor matching and affine RANSAC measured 62–306 matching landmark inliers per source; median residual was at most 0.72 native reference pixel. Each trace was transformed using that registered matrix rather than assuming one shared crop. Native chart IDs independently matched the addon's 71619 native art registry in LevelGuideZoneRanges.lua.

Extraction detected nearly black directional ink versus white-centered outlined ink with difference from registered art, skeletonized line centers, pruned short arrowhead/label branches, and simplified centerlines within 0.85 source pixel. A visual check of all 18 traced diagrams confirmed no unintended connectors. Two tiny closed joins were restored in Arathi and Hinterlands; Felwood's pale hilltop curve was traced at magnification and checked against source; Tanaris' three verified pieces were joined at identical junction coordinates after discarding lettering spurs. Open near-loops remain open. Stonetalon has three independent alternatives, Dun Morogh and Teldrassil two each. Hinterlands cave X is omitted.

| Zone | Source dimensions | Paths | Vertices | Matched landmarks | Median native px | Source SHA-256 | Reference |
|---|---:|---:|---:|---:|---:|---|---|
| arathi-highlands | 750×490 | 1 | 148 | 62 | 0.721 | `2783acfbc511cf948e59ca6b4eb073373f66e7c9ad1a8bf0eedeef36c9ebfdb6` | [Native reference](https://wow-forever-wiki.com/assets/maps/45.webp) |
| darkshore | 1002×668 | 1 | 50 | 135 | 0.056 | `025686ad1a750df7b8999fde38a9b96eca0080c664bbb11834080ff82e630718` | [Native reference](https://wow-forever-wiki.com/assets/maps/148.webp) |
| dun-morogh | 1002×668 | 2 | 38 | 242 | 0.027 | `9ac583f9085cb8894e1384dc2bb1fef915f4a906cd63f2c5b11b944c24a0a958` | [Native reference](https://wow-forever-wiki.com/assets/maps/1.webp) |
| durotar | 1002×668 | 1 | 31 | 169 | 0.040 | `8180cb47f27ffe85cc3e1f0ad0639069caf52f80f3c60745e65b0812ef8db4f8` | [Native reference](https://wow-forever-wiki.com/assets/maps/14.webp) |
| elwynn-forest | 1002×668 | 1 | 67 | 272 | 0.051 | `d8d1c008c57868b25bef9c9a60454b2b3fc4d198318272cf64299cd05b0a633c` | [Native reference](https://wow-forever-wiki.com/assets/maps/12.webp) |
| felwood | 750×490 | 1 | 116 | 95 | 0.231 | `f79d004bb35916d0e43e3f4a053aba29750ffc64f19a91406d185a403d289a1f` | [Native reference](https://wow-forever-wiki.com/assets/maps/361.webp) |
| hillsbrad-foothills | 1002×668 | 1 | 58 | 244 | 0.042 | `067e9b5ff3b2ffd8dd3b7125e46f1e372d46a0b88cda5284f207875ea73d230d` | [Native reference](https://wow-forever-wiki.com/assets/maps/267.webp) |
| loch-modan | 1002×668 | 1 | 70 | 306 | 0.027 | `3dece636624c34a74467907b26e8e63756ef106abd7d96b5a65e60a5ccfb4838` | [Native reference](https://wow-forever-wiki.com/assets/maps/38.webp) |
| mulgore | 1002×668 | 1 | 40 | 306 | 0.020 | `aca8340e298a5efefdc07852f3a7f741929554e124ef95ad082ab8d471ac0c07` | [Native reference](https://wow-forever-wiki.com/assets/maps/215.webp) |
| searing-gorge | 750×490 | 1 | 139 | 183 | 0.094 | `f23b4371f3f5ad073bfa4182c38aad632b0b9f005335ea123e4ad50e9edb1b4b` | [Native reference](https://wow-forever-wiki.com/assets/maps/51.webp) |
| silverpine-forest | 1002×668 | 1 | 31 | 222 | 0.036 | `6c6fc9ee366e666ed2bf818b44973dd43e600f18c8cbbba6e380d397820fd36c` | [Native reference](https://wow-forever-wiki.com/assets/maps/130.webp) |
| stonetalon-mountains | 1002×668 | 3 | 90 | 167 | 0.026 | `336bbd06b29bb8bf10ca3637dc35847ac610f18f11f4aff383b57c190aa57dd3` | [Native reference](https://wow-forever-wiki.com/assets/maps/406.webp) |
| stranglethorn-vale | 750×490 | 1 | 79 | 71 | 0.135 | `38f7cfe3f1d301a17709ed58c535f86e55ec370b7d4f2d754f1f2fa52cd7142e` | [Native reference](https://wow-forever-wiki.com/assets/maps/33.webp) |
| tanaris | 750×490 | 1 | 134 | 144 | 0.226 | `0527a8be6b1d0c0e7ad62ceabea06d86b02575e96677266d660ae2bdc84ba826` | [Native reference](https://wow-forever-wiki.com/assets/maps/440.webp) |
| teldrassil | 1002×668 | 2 | 90 | 183 | 0.027 | `7fc54023b3c6729767e3a8bc4646c9d07ff74bf45e8b83802ac5096d40550950` | [Native reference](https://wow-forever-wiki.com/assets/maps/141.webp) |
| the-hinterlands | 750×490 | 1 | 94 | 72 | 0.473 | `2ab8561fd2a4e2255d980b1cba985f91c72e513935f77e8698b4acafb1e5cd14` | [Native reference](https://wow-forever-wiki.com/assets/maps/47.webp) |
| tirisfal-glades | 1002×668 | 1 | 54 | 247 | 0.033 | `f83667fc9524c403658e0e14fd68b22f0ef86fe66bc940665ba2281b8ed25b37` | [Native reference](https://wow-forever-wiki.com/assets/maps/85.webp) |
| zephras-isle | 1002×668 | 1 | 32 | 136 | 0.035 | `109615ad1859b26b5035d4c712f2b75b30bd4af521b42d8f307890917d1f4a83` | [Native reference](https://wow-forever-wiki.com/assets/maps/16593.webp) |

## Implementation
- Gatherer → Gathering → Route Overlays, opt-in/off by default. Independent of Enable Gatherer and the object feed. Global NQT pause disables both renderer polling and ink. No requirement for Herbalism profession merely to see the guide.
- Static map routes use only a private canvas overlay, cached by native chart, host and geometry; no changes to Route.lua, WorldRoute.lua, or their pools. Dashed green lines follow the centerline. Minimap uses public map position, cardinal chart size, native view radius, rotation and mask clipping; its pooled lines are updated in place. Native size fallback admits only ordinary missing size followed by forward/inverse agreement. No protected values read or used. Nothing is drawn for unrelated charts or the minimap in instances.
- All 18 charts verified in a Lua 5.1 frame fixture, including 100 stationary refreshes without writes/allocation, 120 movement ticks, map open/close, zoom, native rotation, boundary clipping, chart switch, unknown/secret data, exact independent toggle, global pause, child chart parent, public-size fallback and no allocations on repeat all-zone cycling. Max observed pool 251 line regions across both surfaces. The actual WoW client was not opened or tested.

# Independent Top 10 final gate

Offline only, actual production public LevelGuide + BatchView functions with isolated Lua5.1 native-event adapter and exact bundled 71619 data. No live WoW, PC, SavedVariables, source edits, publishing or installs.

Frozen .2579 Elwynn #47/#60 same scope 2,000 quest-only XP, 4,449 XP/h; final candidate 3,377 (2,000 rewards + 1,377 nominal combat), 7,513 XP/h. Native reward fixture values are not asserted to be official server rewards.

Six independently reproduced defects repaired and verified green:
1. Party level notification stale UI: Quest #52 total 1,580 -> 1,000+ as higher member makes outdoor model unknown.
2. Held item progress stale: #47/#60 3,377 -> 2,816 after partial native log -> 2,000 after finished item event.
3. Lazy Peons #5441 interaction previously invented five kills/325 XP; now known zero combat.
4. Exact group corpse receipt #97539 mode-specific rate 32.0833%, 38 expected kills, 4,057 nominal group XP.
5. Own gray creature #7 yields known zero XP for ten kills before mixed-group restrictions.
6. Rascally Rodents #91743 exact alternate join of objective, item, map, actor and mode evidence yields 24 expected kills/1,140 XP; true overlap with #7 still 24, not 34. Wrong chart, actor removal, conflicting map points, duplicate objective matches and wrong objective count rejected.

Five distinct independent post-repair families passed: unaccepted item bag update; ordinary solo/pair/raid/solo roster and location events with no terrain loads or native writes; actual typed eligibility matrix (wrong zone, dungeon, contradictory quest/objective identity, incomplete vs ready and actual elite); ready revoked then restored under native QUEST_ITEM_UPDATE; all ten public chart entries, equal shared chart zero and scale 120,000, aligned grid/numerics through three window sizes, no census rebuild. At 1340@70%, 750x526@100%, 1800@90%, actual plotted row widths 1671/900/1660.

See final-green.log, 12 independent fixtures (including frozen baseline). Nominal XP and rate estimates, overlap conservative undercount for sequential work; no promise of actual live award or rendering pixel equivalence. Source data supports modeled exact faction and objective identities; no new external data.

Reproduce from scratch root:
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-top10-independent/run.py nqt-release2579-split/source nqt-top10-xp-candidate/source

## SHA256
c914315fd04d25195193f1cccb18bbf5d445cf0f017452a3f82f9b0a637f91c6  nqt-top10-xp-candidate/source/NQT/LevelGuide.lua
4c91746bc29d57780c3d33f9cdbc8aac1f345f0f32d5528408c6cbe4fadb87ff  nqt-top10-xp-candidate/source/NQT/LevelGuideBatchView.lua
f2581771ff76514da203827577974581760ad785aead8f099e212f44ca03f4f8  nqt-top10-xp-candidate/source/NQT/LevelGuideKillXP.lua
73fb05a6b1ff6a48461a991bd2e739fd84f665e4d87efa24b8b283af2dbb887c  nqt-top10-xp-candidate/source/NQT/LevelGuideTop10Chart.lua
1f263797f691edaf14e7d1b56b6677e62f117d2ea9a3fe9d3e6521dcb5ab238b  nqt-top10-xp-candidate/source/NQT/LevelGuideXPProjection.lua
2918ffe9d3cfd34cc212e7423cacfb9cb8bd84b53e56c9782938de33151626e6  nqt-top10-xp-candidate/source/NQT/NQT.toc
8833d4346ce309abc0cee66ab0dbc78e710e2df4cd31501dfa2bc544e91706f0  nqt-top10-independent/run.py
bcfcd94f23957fed0ab3bf23e83e125af4eeafd8773e363057ab81c2e3490e7e  nqt-top10-independent/alternate-exact-loot-source.lua
24be46fbf4d2e71ed954a014f3e99daceb107be78f806db46ba51e17a93e62ee  nqt-top10-independent/bag-event.lua
70d5123e093d6592924690146eec289102aacc0e49d1d7121867bae59f54a130  nqt-top10-independent/chart-resize-axis.lua
940cf08762c32f84f03456259058b8eb891e1de2cdf47ca9cf4b65e534e0bde9  nqt-top10-independent/eligibility-matrix.lua
0244c1a79e83ae254b78f34add46a191ed4863e0782dcf44ffcceea7649a0560  nqt-top10-independent/exact-group-rate.lua
aafd3659a27d8d71dcaa921ffb004e0dedca92c309742cc9fd2b636528dae2bb  nqt-top10-independent/frozen-baseline.lua
8ba476eac5bb99c02b353210caf2e20041a4023696a56515e4d0784aeb3874fa  nqt-top10-independent/gray-zero-group.lua
5ff488f38e164e7daabce1718959ddbfe3f80c6bdd0cfc5ed372ccedc13a1b68  nqt-top10-independent/held-progress-events.lua
74aacfc8ba6bede89cab13153c4fc9554ca926320ea08844806d6e8e0bb642e8  nqt-top10-independent/noncombat-typed-monster.lua
b77a91d747f33b85a8550458c180e6bb4b3ecc98ffee676fc9ca9fe7ff7e7496  nqt-top10-independent/party-level-event.lua
b7badc208b2fc8e3b082d0c485f8c3c85ab7437f3ed268e2d07dc63799b8cd3e  nqt-top10-independent/ready-revoke.lua
64ecf83adadc574c81ef48c0237afe40cadb781bbfa5bbe047c7343968158074  nqt-top10-independent/roster-terrain.lua
9f48f8907042435498b0f893ea0b61d8a45db4219347bd2f55292a102c53985b  nqt-top10-independent/final-green.log

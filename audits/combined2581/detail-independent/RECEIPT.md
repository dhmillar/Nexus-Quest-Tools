# Independent Top10 itemized detail gate

Exact candidate in nqt-top10-detail-candidate/source against frozen .2580 production source. Offline Lua5.1 native mock public OnClick/OnEvent/OnSizeChanged only, actual production modules and packaged data. No WoW, PC, live SavedVariables, publish or installs.

Three independently reproduced defects fixed:
- Real Kodo Roundup #5561 typed monster object was incorrectly labeled Defeat Tamed Kodo despite bundled explicit task to bring five Tamed Kodos. Now neutral without exact kill evidence; exact noncombat interactions remain labeled.
- Real Desolace 30 quest entries sum 81,440 XP; 14 mob entries itemized 10,900 with independent rounding versus chart 10,898, 73 kills. Exact deterministic row integer allocation now sums 10,898 and total 92,338+.
- Existing visible popup stayed at old level7 during actual native PLAYER_LEVEL_UP to8 with deferred census. Now closes immediately, stale new click blocked and receipt cleared.

Actual held #47/#60 popup receives QUEST_LOG_UPDATE then QUEST_ITEM_UPDATE; 3,377 -> 2,816 -> 2,000 while same selected zone/owner, scroll preserved or clamped. Single shared actor row 27 -> 16 -> 0 kills, matching chart and total.

Five additional distinct independent post-fix families passed:
1. Solo->party->raid->solo, ordinary GROUP_ROSTER_UPDATE, accurate 2,160->1,580->1,000+->2,160 totals, unavailable combat in raid stays Unknown, zero terrain and location re-census.
2. 140 wheel callbacks with simulated native synchronous OnVerticalScroll; virtualized content matches exact current entry, <=24 pooled rows, jump buttons, modal scrim dismissal, native Escape cleanup, one UISpecialFrames registration, switch to another zone, zero recensus.
3. Native PLAYER_ENTERING_WORLD, Journey mode, guide close release panel/scrim/receipt without native route action.
4. Native OnSizeChanged through 750x526 at 160% and 100% user scale, larger window: actual popup 812x502.2 / 870x645 / 896x730, all tiles and controls in bounds, scroll viewport not overlapping footer, section offset preserved and no recensus.
5. Exact frozen .2580 rank/order/quest XP/monster XP/kill counts/known/unknown/conditional/rates/timing/visible numeric labels and bar widths all ten row snapshots byte-identical with candidate.

Runtime source changes do not alter forecast XP/rate/eligibility math; stored shared creature models are exposed only for itemization. No fresh real-client screenshot or live behavior claim. Exact fixture and source SHA256 below.

Reproduce from scratch:
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-top10-detail-independent/run.py nqt-release2579-split/source nqt-release2580-top10/source nqt-top10-detail-candidate/source

## SHA256
bf1996ef3019db63ec35fbd6fadf5ff20d1d5369332d1b2a58205881f719f8ea  nqt-top10-detail-candidate/source/NQT/LevelGuide.lua
71d41c9d5448187aa24951b8a551f0310c66db0472156f7b0311c57957e6c5b3  nqt-top10-detail-candidate/source/NQT/LevelGuideBatchView.lua
72e22aab2b3b0057df9ef545c75e512653b945995c4c49f13112ed746e09b012  nqt-top10-detail-candidate/source/NQT/LevelGuideTop10Details.lua
b32a0b6e80b761b435cf54df955e014e62bd7c5de4b89b5cf3af7543762ad8d6  nqt-top10-detail-candidate/source/NQT/NQT.toc
c8583919883d93f4d97d6fa3ec689a592c21bc586a5b88509c148dd9ad379fe6  nqt-top10-detail-independent/run.py
67d22d169ba5ed8c7fe3f30ab2578a1bce04c4996e330edbf2328d7534ab10a7  nqt-top10-detail-independent/frozen-chart-identity.lua
2211b5dd404397094f769af4a9e354d09b58adf2aa84a250318f7c6249e62522  nqt-top10-detail-independent/held-progress-popup.lua
a0cd30e8d2ab40c4bea72223f505bf04a6e01c7550fb958ead5e2723d0a7209f  nqt-top10-detail-independent/partial-roster-popup.lua
17d04a977ec59d6cf52a5f8bb2b6a92731d04eabc25bd585aa4ddfebfc9cd8e8  nqt-top10-detail-independent/popup-resize-layout.lua
808dede30343abffd2c554ed3806132366b8dd18efc7dff1fabb8edb0700a07c  nqt-top10-detail-independent/real-desolace-itemization.lua
3efc284f39523f6f04c8bb5e3da2f6195a4e9792a93cfb8913efffc6dab0d144  nqt-top10-detail-independent/scroll-modal-pool.lua
5f466c617b733af7cdb9f864654f1210c6daf737574cece34a31535f1193b98b  nqt-top10-detail-independent/stale-level-click.lua
163e89c0e96413747a3727b0a44e0d81c3c196e50e6627c09342290ce7bbb29c  nqt-top10-detail-independent/stale-level-open.lua
ca75d450671feba8e23ce7354dcbb7a43e4042832e89154511da2951ac5538d4  nqt-top10-detail-independent/view-lifecycle.lua
e4799ff0f08031c6d2d3d7b815d1428d00c20305c0154171c89a26cac573570f  nqt-top10-detail-independent/final-green.log

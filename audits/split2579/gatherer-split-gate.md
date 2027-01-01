# Gatherer regression gate on actual split package

Independent cloud offline V8 gate rerun with actual split native database startup: 93/93 original runtime fixture cases passed with zero terrain load demands on the cold path. Three warm cases passed with exact full terrain TOC loaded; 81 marker composites passed. Verification receipts: executions 37467 and 36013. The Gatherer runtime remains the exact previously verified SHA256 `4acdf002dc5d211ee7774467feba4d5053124492cd4e4108157557c3681c8b9b` and the three artwork files are byte-identical to .2578:

- `GathererArrowHD.tga`: `2d169853e81024fc56f1d5a93ed9a6dedbb6e2bff2de26bb4667aabb08efff5f`
- `GathererCircleHD.tga`: `13b7cd3e6db24e059768d8ba28456b713aca4721018d9a4df77944da45ec4cdf`
- `GathererTriangleHD.tga`: `c59c50c1fae9358e7b1fc8e80fb6a0ca7dcb91e2f4a9a214ece4df21c933f3e6`

These are offline native-adapter/runtime fixture results, not an actual in-game marker or WoW graphics validation. No client, SavedVariables or native restriction bypass was used.

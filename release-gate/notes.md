## Nexus Quest Tools 1.5.2598
- Reduce temporary Top10 combat forecast allocations by reusing an ordinary protected member accessor and immutable objective-field key list; every native read and forecast retained.
- Offline 600 unchanged native item events allocated about 76 percent less temporary memory in that narrow workload, retaining identical native reads, model/forecast, and post-GC residual. Full log rebuild allocation decrease was only about 0.25 percent. No live FPS guarantee.
- All routing, QuestHUD, Gatherer, SmartBuff and other prior runtime unchanged. Unreleased objective routing candidates excluded.

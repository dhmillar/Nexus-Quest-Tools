## Nexus Quest Tools 1.5.2507 (Forever)
- Quests: reuse a guarded table reader rather than creating a temporary closure for every quest field read. This reduces transient allocations without retaining quest records or changing permission checks or event behavior.
- World map: remove redundant secrecy-result checks for single-value renderer predicates while preserving native permission checks, safe ownership and the previous route's visible geometry.
- Retains the Gatherer and quest-announcement fixes and map/minimap continuity protections.

Offline benchmarks show lower allocation churn and fewer renderer checks, with exact paired output and retained regressions. These changes do not establish sustained in-game performance or confirm that the reported stutter is resolved.

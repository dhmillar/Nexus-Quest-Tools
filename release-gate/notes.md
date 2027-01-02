# 1.5.2619 — Quest route display continuity
- Keeps the initial locked route across compatible outdoor chart transitions and delayed quest changes. Advances only the proven traveled edge; no new solver call for locked movement.
- Retains the previously validated visible path while the replacement pair and destination are prepared. Incompatible authority or true invalidation must still withdraw a route.
- Also corrects modeled dynamic-mode blank intervals during planning, outdoor micro transitions and viewport changes.
- Offline tests only. Live player-reported flashing remains unconfirmed.

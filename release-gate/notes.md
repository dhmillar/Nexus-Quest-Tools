# 1.5.2618 — Locked-route outdoor submap continuity
- Preserves an existing positively validated first quest route when the outdoor child chart resolves back to the same parent zone, path, quest and source.
- Prevents a transient raw chart mismatch from clearing both route surfaces and the destination pin before the existing parent proof is evaluated.
- No general dynamic routing change, no change to quest selection, no inferred floor, no new path authorization. Automatic route recalculation stays off by default.
- Offline reproduced cases only; live flashing still requires player verification. Dynamic routing and unrelated issues remain under investigation.

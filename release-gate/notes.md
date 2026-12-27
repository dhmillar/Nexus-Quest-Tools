## Minimap route continuity
- Preserve the last visibly drawn valid minimap route during an explicit same-owner asynchronous walking-route recalculation. Draw and show the confirmed replacement before retiring the old route; avoid the empty frame that caused flashing.
- Retain the existing safe route trim behind the player, without adding a straight-line shortcut or new route-solving interval.
- Clear genuinely revoked routes when the owner, target, quest phase, chart, floor, or other native authority changes; do not keep stale routes. Ordinary movement, pin clearing, and other existing route behavior remain governed by the native checks.

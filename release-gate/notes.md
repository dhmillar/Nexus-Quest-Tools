## Route display continuity

- Preserve the previous verified minimap and world-map route when an ordinary native rotating-minimap heading is temporarily unavailable, including during zoom, only while the existing movement, owner and terrain checks pass. Keep the last validated orientation and zoom and withhold distance until fresh camera input returns.
- Preserve complete cached single-zone routes of 65–128 edges when they coalesce into no more than 64 strokes, allowing the stock map to reveal adjacent segments while panning. Reuse validated immutable projection tuples for collinear merging, without caching native visibility or ownership receipts.
- Offline geometry, negative controls, and timing comparisons passed; this is not an in-game confirmation.

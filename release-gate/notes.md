## 1.5.2479
- Reduce recurring quest and item-cache work in towns and dungeons. Avoid duplicate quest readiness scans on charts where local distance cannot be projected; quickly ignore unrelated item-cache notifications when no relevant quest item is pending.
- Separate writ bag, classic auction and modern auction refreshes, so auction-results bursts no longer trigger full bag scans. Retain applicable bag and item updates.
- In an offline modeled mixed auction burst bag-slot checks fell from 60,000 to 600, and unrelated item-cache callback deliveries from 720,000 to 360,000. This is not a live FPS measurement; town/dungeon stutter improvement remains to be confirmed.

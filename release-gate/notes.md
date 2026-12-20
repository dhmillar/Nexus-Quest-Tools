## Performance and feature pause
- Master Pause stops the Level Guide’s 48 window event subscriptions and cancels its queued redraw. Ordinary quest receipts still get recorded without running the guide window.
- Turning off quest-start alerts or leftover-item badges detaches their inactive listeners and prevents queued work from running. Bag tooltip quest links and Dungeon Details remain independent.
- Forever 1.60.1.71542 skips loading the older walking survey it cannot use. Walking route availability is unchanged.
- Verified with offline startup and feature lifecycle tests across five modeled client builds. No live memory or frame-rate claim.

## 1.5.2483
- Keep previously drawn, compatible route strokes on the minimap and world map during ordinary temporary loss of either native forward or inverse map projection. Re-use existing signed route geometry and independently validated live player position; do not publish a new route or distance from the exception.
- Restore drawing when a previously painted native map is reopened, only if the same chart, canvas, route owner and independently validated position still match.
- Preserve safe withdrawal for explicit clear/disable, incompatible maps, changed targets, hostile or layered ambiguity and contradictory or inaccessible native data. No new polling, no automatic interactions, and no enemy nameplate changes.
- Offline movement, alternating projection-loss, host visibility, reopened maps and adverse rejection scenarios showed no new blank samples in compatible visible routes. Actual in-game flashing remains unverified.

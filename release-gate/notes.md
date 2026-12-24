# Nexus Quest Tools 1.5.2325

## Level Guide: finish nearby work before leaving, and separate pickup from work areas
- The Level Guide can once again recommend completing one nearby remaining kill before moving on to a remote pickup, for 23 source-matched quest definitions on current Forever builds 71542 and 71619. It requires the matching visible held quest, exact source objective identity and native progress at one remaining, a fresh native reported quest reward, and an existing native objective waypoint within 100 yards direct. As the player moves away or completes the objective, the normal plan resumes. Unsupported or contradictory objective records do not qualify.
- The actual offline Westfall Killing Fields scenario (19/20) now recommends finishing the nearby objective instead of departing for a remote pickup. The native 30-yard direct distance is not a verified walking path; the quest reward is shown as reported XP after hand-in, not new guaranteed credit.
- Corrected current-build cold-log local quest step assignment for Bracers of Binding and Deepmoss Spider Eggs. These can remain in the original quest giver's catalog area, but their verified work chart is different. On a matching native held item count, title, objective identity and work-map marker, the original zone no longer lists their objective as local work; the objective is available as a local step in the correct destination zone. Original offer and turn-in identity are unchanged. When native evidence disagrees, the existing fallback is retained.

## Verification
- 2,022 offline checks: 1,548 near-final source and UI checks; 42 identity, fallback and legacy parity checks; 87 exact held work chart and local step checks using the actual bundled objective reader; 345 packaged routing checks.
- All 136 Lua 5.1 modules parsed; deterministic 161-file ZIP and reversible patch. No actual client or SavedVariables access. No new route or XP authority.

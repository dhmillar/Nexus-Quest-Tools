# Nexus Quest Tools 1.5.2432 (Forever)

## Dungeon performance
- Reduced redundant quest-log census work on same-frame generic party and quest events, retaining one immediate read and one bounded trailing read of current data. Explicit objective events, real roster changes and declined timer fallbacks remain immediate. No stored payload, changed audience, refused or opaque native state can authorize stale progress.
- Replaced repeated peer-table construction and sorting during published quest validation with direct verification of the same ordinary native membership and connected GUID set.
- Reduced Smart Debuff combat refresh work when the currently displayed poisoned ally receives repeated aura events. Revalidate that ally's actual current identity and aura, check other members if it clears, preserve the existing shared queue for full priority and helpful reminders. No protected writes or action changes in combat.
- Preserved the 1.5.2430 secure Cure Poison controls, 1.5.2431 LFG display and current routing source; no disabled features or new polling timers.

## Offline verification
In a five-person native-shaped event burst, full quest log reads fell from 296 to 57, objective reads from 5,968 to 1,188, and aura reads from 5,880 to 2,040. Independent replay reproduced all counts; CPU time fell from 1.097 to 0.393 seconds for that synthetic workload (the exact number varies with hardware). All 43 paired behavior cases, 39 announcement cases, 48 combat cases, 76 retained Smart Debuff tests and 311 previously sealed party cases passed. No actual WoW client tests. This reduces demonstrated recurring work; actual dungeon stutter remains unverified.

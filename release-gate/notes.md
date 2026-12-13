### Player ILVL
- Fixed an Inspect state that could leave every other party member stuck on “Inspect in use” after the native Inspect window closed.
- Player ILVL now waits only while an actual manual inspection window is visible and resumes the queue promptly when it closes. It respects the game's inspection cadence, range and combat limits, and never clears another inspection.

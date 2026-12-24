# Nexus Quest Tools 1.5.2334

## Flight countdown reliability
- Repairs route timing when an addon replaces the native booking function after the taxi map has already opened. A subsequent visible native board update rebinds only the current public secure hook, preserving exact itinerary and known duration instead of incorrectly falling back to an unidentified elapsed timer.
- Detects late replacements of the early-landing function during a confirmed flight. Observed early landing clears the countdown; a ride with an uncertain hook gap cannot be used to learn a full-route duration. Failed rebinding is throttled and there is no new background taxi-map scan.

## Leftover quest item bag markers
- Restores the centered red trash marker on current, ordinary visible bag buttons when Blizzard, Baganator or EnhanceQoL supplies or replaces a layout method after its initial setup. Old bag buttons are cleared on layout changes, and retired wrapper callbacks no longer repaint twice.
- Keeps the original 30% icon size and the strict existing quest-item eligibility and future-use protection. Unreadable replay flags or native button state cannot authorize a red marker.
- Defers marker creation, hook registration and geometry changes while combat lockdown is active or unreadable. Ordinary stable markers stay usable; layout changes resume after combat. The existing Shift-right-click and tooltips remain intact.

## Verification
12,992 offline assertions: 620 flight countdown, 12,027 bag catalog/marker/lifecycle and independent quest-link checks, and 345 packaged routing checks. All 136 Lua 5.1 files compile; deterministic 161-file ZIP and reversible three-file patch. No actual WoW client or SavedVariables access.

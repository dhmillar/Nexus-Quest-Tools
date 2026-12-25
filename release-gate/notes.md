# Nexus Quest Tools 1.5.2358 — WoW Forever

## NPC service icons
- Restore left-side service-icon placement when current native quest-status evidence is present for a question mark or exclamation mark, including incomplete and ready-to-turn-in quest recipients, native repeatable offers and local subzones.
- Reserve a fixed center clearance for the quest glyph even when the NPC name is short or hidden. Preserve normal centered service icons on ordinary NPCs and the existing native punctuation/duplicate-cursor handling.
- Exact local identity or positive current native relation is required for remote quest-recipient records. No changes to Blizzard's quest marker or interaction behavior.

## Druid: Party Thorns
- Add the **Party Thorns** checkbox beside Thorns under Classes > Druid. Off by default. With Thorns enabled, unchecking Party Thorns means only you receive Thorns reminders or Smart Buff targeting.
- Enable it to include eligible nearby party members (your own subgroup in a raid), with you first. Mark of the Wild behavior remains unchanged.
- Every buff cast still requires your own press or click; existing secure out-of-combat action and combat-lockdown behavior remain.


## Verification
- 173 paths, 145 Lua 5.1 modules compile, deterministic archive and reversible byte-exact patch.
- 178,619 offline assertions. Two previous legacy HUD mock failures identical to baseline and excluded. No actual WoW client or SavedVariables accessed; live confirmation remains with the player.

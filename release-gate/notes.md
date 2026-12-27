## Nexus Quest Tools 1.5.2422 (Forever)

- **Druid Smart Buff and Smart Debuff:** Separate buff selection, the Smart Buff macro and its click target from poison-cleansing reminders. Enabling Smart Debuff no longer replaces a missing Mark or Thorns with a poison action in Smart Buff. Existing owned Smart Buff macros migrate back to a buff-only or idle body when they are safely editable.
- **Poison reminder:** Show the movable and resizable Cure Poison spell icon with the eligible poisoned ally's name. The dedicated icon is clickable only for the exact current confirmed cleansing spell and party/raid recipient. Hide it when there is no eligible poison (except explicit positioning preview). An obsolete action is retired rather than retargeting that click to a different recipient.
- **Combat and restrictions:** Preserve Blizzard's supported secure action and restriction guards. Actions always require a physical click; protected combat lockdown can suspend dynamic targeting and the alert until ordinary revalidation is permitted. No automated cleanses or protected-client workarounds.

All changes are verified offline with exact native-shaped API fixtures; live in-game confirmation remains necessary.

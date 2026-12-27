# Nexus Quest Tools 1.5.2417

- Flight Path: capture the eligible native itinerary even when flight status arrives before route selection information. Show departure, destination and estimated remaining time when the supported recorded route is identified; do not invent a flight duration.
- Level Guide and Top 10: account for additional quest prerequisites in Mount Hyjal, Riverglades and Tirisfal, as well as the Horde prerequisite chain. Follow-up quests no longer inflate current leveling estimates before the appropriate parent quest is complete. Deferred quests remain available for planning.
- Quest HUD: recover delayed inventory item-use information for known summon and encounter quest items. Show the clickable quest item when the player actually acquires the item and native item information becomes available.
- Party quest objectives: recheck the affected current quest when native objective progress or quest data arrives late. Preserve the single final quest-completion announcement and protected chat restrictions.
- Quest-log actions: recover the existing clickable target/mark/ping receiver when its native mouse-click flag has not been enabled, where supported. The player must still click; no automated targeting or marking.

Offline regression testing required before release. Actual live behavior still requires the player's confirmation.

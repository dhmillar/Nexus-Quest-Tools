## Nexus Quest Tools 1.5.1961

- Level Guide handles the verified Tanaris quest-level edge cases and restores the matching Feralas trainer pickups when you return from Quest Search.
- Quest Search shows an explicitly unconfirmed, approximate recorded NPC contact for 12 more Alliance quests when no stronger current pickup is known. These historical contacts do not add pins or routes.
- Clearing a World Map waypoint through OpenMap no longer deletes a newer Blizzard waypoint when the game has not made the newer marker readable yet. Normal clears still work.
- Bag locks follow the actual item when stock bag slots are reused. An outdated lock cannot change the lock on the item that replaced it.
- Vendor page changes clear stale item-level and rarity labels without making the addon rescan the bags. Reused Auction House rows no longer carry a completed-Writ badge into a different or still-loading listing.
- Disabled Hunter Deadzone, Map Coordinates, macro portraits, and bag item-level displays stop their corresponding background work where tested. Turning item levels back on refreshes the current items, and Map Coordinates do not keep sampling while the map is closed.

# Nexus Quest Tools 1.5.2431 (Forever)

## Group Finder
- Doubled listing role icon dimensions from 14 to 28 pixels and added matching class artwork for recognized class tokens. Increased the text size by 20% throughout the filters and listing table.
- Added recognizable native Tank, DPS and Healer role symbols to the role filter buttons, beside the labels and counts.
- Replaced pagination with one continuous vertically scrollable results table, with wheel scrolling and a draggable scrollbar. Reused a bounded row pool; cached scrolling does not create additional frames or rescan listings.
- Preserved exact native listing identity, complete-row selection highlighting, location, class/role/zone/search filters, Ask to Join and explicit user-initiated Invite. A stale, unavailable, filtered-out or replaced listing cannot remain actionable.

Independent verification: 50 actual offline UI checks on the exact current package, including 201 listings, narrow screens, repeated scrolling, selection and control actions. All 374 Lua members compiled. No game-client testing or actual invitations.

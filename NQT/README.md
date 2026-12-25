# Nexus Quest Tools

## Quick start

- Type `/nqt` to open Settings. Use **General → Open Level Guide** or the map-book icon on Nexus Quest.
- **Leveling** recommends an area; **Guide** gives the step-by-step plan; **Review Local Quest** inspects quests; **Top 10 Zones** compares areas; **Dungeons** shows instance quests; **Quest Search** finds quests and chains.
- Use **Auto Macro → Place Target Macro** to place the existing Auto Track macro. Actions remain player-triggered.
- Follow supported travel approaches and use transport yourself. Skipping an optional flight connection keeps a required ferry leg. An unavailable walking route is not replaced by a straight line.
- [Interactive demo and Field Manual](https://nighteternal.net/NQT/) · [CurseForge files](https://www.curseforge.com/wow/addons/nexus-quest-tools/files) · [GitHub releases](https://github.com/dhmillar/Nexus-Quest-Tools/releases/latest).

## Level Guide and Nexus Quest

Level Guide can recommend verified quests on your current map before a comparable courier expedition whose XP is earned on another map. The guide shows both reported totals and explains the extra hand-in leg; you can still choose the courier. It does not estimate a fastest trip without a verified route.

Nexus Quest labels a quest **Failed** when WoW reports that state. It hides only that quest’s inactive objective, item, and target prompts; the quest can still be inspected or manually abandoned. A countdown reaching zero does not by itself mark a quest failed. Other quests and existing tracking or macro choices are left alone.

Nexus Quest leaves completed item counters visible but removes the source buttons for those items. Unfinished objectives retain their targets, and the buttons return if a required item is lost. This does not change your chosen target macro.

When an already-open native world mob tooltip first becomes relevant to a held Nexus Quest objective, the existing native tooltip update now shows the verified quest clue without needing to hover again. This does not expand the set of marked mobs, change loot evidence, or alter the selected macro.

Nexus Quest adds exact held-item guidance and missing manual source choices for Forever build 71346. These notes use the native quest/item text and exact creature templates from [Efficient Games](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0). The two Ashenvale items have separate recorded actors; the dagger source is shown only in the observed solo mode. Existing sources, loot notes, and manually selected targets are preserved. No new rates or route points are implied.

Nexus Quest can show a **Hand-in landmark** (the building, settlement, or other local place) for verified ready quests. It keeps the existing recipient, coordinates, and tracking. On Forever build 71346, the notes match the already-resolved exact NPC and chart to the native quest directions and completion-pane captures from [Efficient Games](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0). These notes do not create new routes or map pins.

## Nexus Quest: Nightmare Incursion targets

Nexus Quest identifies 16 separately tracked defeat objectives on nine held Nightmare Incursion missions across Duskwood, Ashenvale, the Hinterlands, and Feralas. Same-count objectives stay separate (e.g. Lost Daughter vs. Vengeful Son and Dreamfire Hellcaller vs. Dreamfire Betrayer). Use the existing player-clicked target controls; when current verified portrait art is missing, the standard target icon is used. This does not predict when a mission is offered, identify an untargetable phase, create routes or drop rates, or turn rescue objectives into kills.

Source: [Efficient Games Forever quest caches](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), CC BY 4.0, Forever 1.60.1 builds 71139–71346; exact NPC template names/IDs cross-checked individually in the [Forever NPC database](https://db.icy-veins.com/wow-forever/npcs/).
For World of Warcraft: Forever 1.60.1 (interface 16001). Uses the Blizzard quest tracker and a native character-specific action-bar macro. Quest data and tracking are standalone; Questie and QuestieDB are not used.

**Nexus Quest party announcements (on by default):** NQT announces every completed quest in party chat with your chosen Primary raid marker, including quests with no kill or collection objectives. Kill and collection milestones on unfinished quests still show. The final objective and quest completion are one announcement when confirmed together. Turn it off in **Nexus Quest → Announce quest completion in party chat**. It does not replay old completions or post to raids.

**Bags settings:** **Lock Bag Items** enables Ctrl-right-click to toggle a green lock on an exact item. The lock follows its item identity between supported carried bag slots. It blocks manual clicks and drags until you unlock it; it cannot block bulk sales, scripts or unsupported bag replacements, and it never buys back items. **Show Gear Item Levels** puts the current level at the bottom center in the item's quality color. Both options are on by default for new profiles and can be changed independently. Bag locks and gear levels also support Baganator’s live backpack views. Uncommon and better gear in the vendor shop shows its rarity-colored level when item levels are enabled.

Quest-starting item popup (Nexus Quest settings, on by default): when you acquire an item that starts an eligible quest, click its icon above your character to open the standard offer. The icon clears as soon as you accept. Right-click to dismiss without accepting. The addon does not accept quests for you.

## Player ILVL
Open **NQT Settings → General**, enable **Player ILVL**, and select **Open Player ILVL**. The popup lists your party or raid with class-colored names and equipped item levels. Turn on **Show floating ILVL button** for a shortcut you can drag to place. Hover a group member’s character or nameplate to see their equipped item level.

This feature is off by default. WoW must allow an inspection before NQT can show a teammate’s level. Out-of-range, offline, and unavailable results aren’t zero. Inspections pause in combat, and closing the popup stops its range checks.

## Dungeon Finder Tools

1. In NQT Settings, turn on **Dungeon Finder → Enable Dungeon Finder Tools**.
2. Open WoW Forever’s **Group Finder → Browse**, select **Dungeons** or **Raids**, and search in WoW’s window.
3. Narrow those results in the separate **NQT / Group Finder Filters** panel. Filter by role, class, text, or **In Zone**. In Zone uses locations reported by WoW. For raid listings, role and class refer to the listing leader or solo player, not the whole roster.

Use WoW’s result list for native listing actions. In the NQT panel, selecting a solo listing with a single matching activity enables **Ask to join**, which sends one ready-check whisper only when clicked. NQT does not start searches, queue, auto-invite, or send background messages.

As of 1.5.2110, the old resizable Group Finder shell and **Enable Home Filter** automatic opener are retired so Blizzard’s protected search stays independent of NQT.

## World map and minimap
NQT leaves quest and service map markers to WoW and your other addons. Route lines, cursor coordinates, and waypoints you choose are not affected.

## Abandon Quests, Town Services, and Nameplates

In the Nexus Quest toolbar, click the red Abandon Quests icon to review quests WoW rates gray for your character. Each quest shows its known zone and current objective progress or turn-in status. Hover its Abandon button for the full objective list. Abandon one quest or confirm Abandon All for the displayed list. Confirming can remove quest progress or quest items. Non-gray quests are never included. Abandoning is unavailable in combat.

To show Town Services, open **General** and turn on **Enable Nearby Services Window**. It no longer needs a toolbar button. Use its minus button to minimize it, or switch the setting off to hide it. Selecting an NPC still sets a waypoint; browsing does not.

The **Repair** category includes equipment repair observed on supported Forever builds, using the exact merchant, observed location and verified faction context. Matching rows replace a classic-only reference; hover for the evidence label where shown. These are recorded service locations, not a live target or proof that a particular character has access. Sources: [Efficient Games’ pinned Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The Nameplates settings tab has Vendor Icons, Friendly Names, Friendly Bars, and Enemy Player Names. Vendor Icons leave stock NPC names and quest markers untouched and use existing nameplates by default. Expand vendor icon coverage opts in to enabling additional native friendly NPC nameplates, which can change the game’s name positioning. Icon size is adjustable. Set Name size to 0 to hide NQT’s outdoor friendly player names without unchecking the setting. Dungeons and raids use the available native friendly player appearance settings instead. WoW controls the names and bars there, and custom sizes and pet styles do not apply.

## Class settings
Open `/nqt` and choose **Classes**. **Smart Buff** has the shared reminder controls, **Place Smart Buff macro**, and **Pet Bar** settings, including named friendly pets. Pet Bar is available to all classes. **Hunter** has Hunter Deadzone. **Paladin** has **Blessing assignments**, with spell icons for class defaults, named overrides, and blessing choices, and **Warlock** has the **Weapon stone** reminder. You can edit all four tabs from any character. Preferences are shared across your characters, and the addon applies only the settings relevant to the class you are playing.

### Hunter ammunition

Open **Classes → Hunter → Ammunition**. Both reminders start off.

- **Low Ammo Icon** shows the equipped bullets or arrows and your carried count at or below the threshold. Set Icon size and use **Preview / Move** to drag it into place. Right-click the live icon to dismiss this warning.
- **Nearby Ammo Vendor Alert** has a separate threshold. Choose **Pin Vendor** to set a route, or decline to leave your route alone. A verified in-range vendor can also be marked and pinged if the client allows it. Browsing and alerts never buy ammo.

The low-ammo reminder can recognize recorded sellers of your equipped ammunition before you open the vendor. A match joins a documented stock entry to the same nearby NPC and chart on the supported Forever build. Recorded stock is labeled and newer live merchant evidence takes priority. Sources: [Efficient Games’ pinned Forever merchant observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The reminder never buys anything and only tracks or marks after the existing player click.

Use a threshold of 0 if you only want to be reminded when you run out.

## Install or update
Install this build as Interface/AddOns/NQT with NQT.toc directly inside it. For upgrades from AutoTrack, follow the repository migration instructions.

## Action bar and keybind
1. Click the teal AT minimap button (or type /at).
2. Choose Place on action bar, then click the empty slot you want to use. Or drag Auto Track from the Character Specific Macros tab in /macro.
3. Press that slot's existing keybind. To change it, use WoW's keybinding settings. Auto Track does not take over a slot or assign a key for you.

To save or replace a mob, select a living hostile NPC out of combat and press the regular action-bar key or left-click the slot. That press keeps the target selected. AT > Save selected mob and /at set also work.

To recall the saved name, press the slot with no target. The regular recall cannot tell which match another group has tagged, so it does not automatically mark or ping ordinary mobs. Use the Smart Target key to check eligibility before acting.


Right-click the macro slot (or use AT > Edit target name) to type a partial name such as Rap. Save partial uses WoW's native partial name search; Save exact matches the full name. Selecting a matching mob won't replace the partial search text. Selecting a different, non-matching mob and pressing the button still learns its full name. Existing saved names stay exact unless changed in the editor. WoW chooses the match, so use a longer piece if several mobs have similar names. Check **Lock saved name** in the target editor, then save. The normal key will not replace a locked name with the selected mob. Uncheck it and save to restore ordinary learning. Typed names can still be changed deliberately.

To learn from a corpse, select a hostile NPC corpse and press the Auto Track slot once to learn it. The macro keeps the corpse selected and never marks or pings it. With readable target data, captures requested in combat are saved when combat ends. Out of combat you can also use AT > Save selected mob. The next recall searches by the same name and drops a corpse if the game returns one; it cannot make the stock search skip directly to another living match.

With enemy nameplates visible, press the normal macro again out of combat while the selected mob has your primary marker or is tagged by another group. When the client exposes enough information, a teal NEXT label briefly highlights a different, visible, living hostile of the same name that the game reports as not tap-denied. If multiple qualify, the label prefers the one nearest the center of your screen, not the physically closest mob. Click its nameplate manually. NEXT is local to your UI: it does not select the mob, send a group ping, remove a real skull, or transfer it automatically after a kill. You can disable it under AT > Highlight next visible untagged mob. If no valid nameplate or tap information is available, use Tab or click a mob yourself. WoW does not offer a tap-aware macro filter.

The standard action-bar macro keeps a selected mob. It learns a different selected hostile on the usual plain press out of combat, or searches the saved name when there is no target. It never pre-clears a living selected target to try another match. The previous Fresh Target option was removed because it prevented that same normal press from learning. WoW chooses search matches; it does not guarantee the closest.

For the group, AT > Place mouseover Ping (/at ping) and Place secondary marker (/at x) create optional native action-bar macros. Put one in an empty slot, hover the intended living enemy or its nameplate, and press the slot key. AT Ping sends the stock Attack ping; AT X places a real red X (or a blue square if X is your primary) if the hovered unit has no existing marker. They never fall back to your current target, pick a unit, or transfer a skull on their own. WoW restrictions, including group permissions, still apply.

Open AT > Primary marker to choose Star, Circle, Diamond, Triangle, Moon, Square, X, or Skull (the default). Choose a different marker than your group members; Auto Track does not reserve a group marker. Your choice is per character, affects Smart Target and the separate primary macro, and is recognized by the NEXT hint. The legacy AT Skull macro name stays on your bar so its slot and keybind do not change.

Turn on Ping when placing marker for an optional Attack ping on the same eligible target with Smart Target, or when you deliberately use the separate primary marker macro. WoW can still deny a marker or a ping.

Check Mute target macro sounds in the AT options to briefly silence the game's target-select and target-clear sounds during a recall without changing your other sound settings. Use Edit target name in the AT minimap options or /at target to type a name or part of a name out of combat. On an action bar that forwards right-clicks to macros, right-clicking the slot also opens the editor. Clear the name by saving a blank value. There is no floating target button. Blizzard action bars can show a portrait for the saved monster after you select it. Until that monster is seen in the current session, the slot uses its normal macro icon. For a regular key without a modifier, choose AT > Place primary macro (or /at skull), then place it in an empty action-bar slot. The minimap AT button opens settings; right-click it to pause or resume, or drag it to reposition.

## Quest focus
Auto Track regularly focuses the closest unfinished quest with a verifiable objective distance, even beyond the highlight range. Click a quest's tracking circle to override it until its objectives are complete, then automatic focus resumes unless you have an explicit tracking order. Select an already-completed quest from the Completed view or the world map to keep navigating to its turn-in after you close the map. Other manually watched unfinished quests are preserved.

Right-click a quest and toggle its Auto Track exclusion. That choice is saved per character. An excluded quest is left to manual tracking, including after completion, until you re-enable it from its quest menu. If the quest disappears from the tracker, use /at excluded and /at include ID to restore it.

Nexus Quest highlights objectives within 100 yards or when WoW confirms you are inside the objective area, and uses 125 yards for the highlight's exit threshold. Automatic focus compares all quests with a reliable distance, not just highlighted quests. Protected tracking updates catch up after combat.

## Manual quest queue
Ctrl+left-click quests in the Blizzard quest log, on-screen tracker, or the Nexus Quest tracker to add them to your personal tracking order. In the native floating All Objectives tracker, each queued quest shows a large white number in a cyan-rimmed badge over its existing circle on the left. Normal icons return when you remove quests from the tracking order. The title and objective text are unchanged. The maximized world-map quest log uses the same badge over its quest circles, without adding numbers to the objective text. In the floating tracker, Ctrl+left-click changes the order without opening the map. Ordinary left-click still opens the quest. Ctrl+left-click again to remove a quest; use Add to Tracking Order or Remove from Tracking Order on a quest's right-click menu if needed. Choose Reset Tracking Order to clear all entries, or type /at order to list your saved order. Queued quests take priority over nearby automatic focus, even if no distance is available. Finishing a queued quest advances to the next one.

## Minimap walking GPS
Auto Track draws a thin contour of the actual walkable route to the active quest. It stops drawing inside the objective area and resumes after you move out. It uses the game's task-area flag when available and otherwise uses remaining walking distance: hide at 35 yards, resume beyond 52. Walking guidance pauses during swimming, flying, or taxi rides without clearing the destination. It replans when you are back on foot. The contour updates as you move, follows the route's bends, and is a locally scaled preview rather than the minimap's exact zoom.

When an eligible quest, turn-in or map pin has a verified route, NQT draws the remaining walking path on the minimap. The active pin takes priority over the quest queue and automatic focus. No straight-line substitute is drawn when routing cannot verify a path. A known destination may still show a yard estimate; that estimate is not walking distance. In Nexus Quest settings, turn off Routing Engine to release the walking survey and route caches without disabling quest selection. Type /at gps for route diagnostics.









## Optional Smart Target key
Smart Target has no floating screen button. Use the action-bar macro and its slot keybind, or the optional dedicated keybind below.
In WoW Options > Keybindings > Nexus Quest Tools, bind Smart Target (out of combat). A plain press can learn a different selected hostile mob, including a corpse, but does not replace the saved name from a living mob tagged by another group. Smart Target skips known tagged mobs and picks a readable living match on the same press, using the current target, mouseover, focus, visible enemy nameplates, soft target, pet target, or party targets outside raids. Enable enemy nameplates for wider coverage. If WoW does not expose a usable alternate, Smart Target does not blindly reacquire a known tagged match. The regular action-bar macro can still recall by name, but WoW name recall cannot filter by tap status, so it no longer automatically marks or pings. Boss Target Marking and the manual marker macros are separate.


### Full map route
The world map shows the remaining verified walking path when the displayed chart supports it. A known objective may still be marked when no walking path is available, but neither map draws a straight-line substitute. On arrival, both overlays stop drawing directions. Neither map input nor quest selection is changed.
### Nexus Quest

Nexus Quest displays the XP reward to the right of the quest name when the game reports it (for example, 850 XP or 1.2k XP).
Turn on **Enable Nexus Quest** in the AT minimap settings. Use **Lock Nexus Quest** in that same tab to keep the window in place without disabling its controls. Current Zone shows quests in your current area or dungeon. A quest filed elsewhere can still appear if its current objective or turn-in is verified here; stale pins and old pickup locations do not override a confirmed remote location. The left count shows completed quests out of the cataloged outdoor quests for the displayed zone. It updates after turn-in and is separate from the unchanged quest-log count on the right. In Zones, choose All Zones below Current Zone to see each quest once across your whole log, including quests without known zones. In Progress and Completed still apply. All Zones stays selected while traveling; individual zone selections reset to Current when you enter a different zone. An already accepted quest needs a reliable quest-log category, native waypoint/POI, a locally recorded acceptance, or unambiguous starter data bundled with NQT. Ambiguous and unsupported quests are not silently assigned to the current zone.
Drag the header, resize by the bottom-right handle, click the theme name to switch between Map (default, native world-map quest-log artwork) and Minimal (transparent Friz Quadrata), click In Progress or Completed to switch status views, or collapse to the Nexus Quest tab. Hover a quest to see its objectives. Click the quest name to open its details on the world map. Click its left circle to make it active for tracking and GPS; click a pinned circle again to resume normal queue/nearby tracking. Ctrl-click adds/removes it from Auto Track's queue. Right-click the quest or its tracking circle for quest actions, including Add/Remove/Reset Tracking Order, Focus/Unfocus, and Abandon Quest. Abandon requires confirmation and is available only for eligible quests in your own log. Enabling Nexus Quest hides the Blizzard quest display; disabling it restores Blizzard visibility. Quest watches, the native quest log, and Questie are not changed by this visibility switch.

Open or close the full-height zone drawer with the narrow left handle. Tabs stack vertically; when more zones exist than fit, scroll vertically in the drawer. Quest rows show every native objective (including current kill/collection counts) and, when WoW exposes a special quest item for that quest, show the item icon and its hover tooltip. Click a visible quest-item tile to use that item outside combat. Use the stock item action or your bags during combat; Nexus Quest keeps its moving item tiles inactive until combat ends.
Use the top - and + buttons to resize all Nexus Quest text without scaling artwork and item icons. Font size persists across reloads. Minimal has no left bar: use its top Zones button instead. Quest titles show WoW's quest level and its player-relative difficulty color in every theme when those data are available.

The quest list, zone drawer, and Minimal zone menu scroll with the mouse wheel without visible scrollbars.

Nexus Quest defaults to In Progress. The Completed view shows objective-complete quests still in your quest log for the selected zone, even when Auto Track has removed their watch. It does not list quests you already turned in. The status filter does not change watches or your tracking order. Tracking order numbers appear to the left of quest names.

The Blizzard quest display stays hidden if you collapse the Nexus Quest to its tab. Unrelated Blizzard objective modules remain visible. Any native visibility change needed during combat waits until you leave combat.

The stock quest tracker stays visually hidden during native layout refreshes such as Ctrl-click tracking-order changes. The original Blizzard frame opacity is restored when Auto Track no longer replaces it.

Nexus Quest highlights recently updated objectives in amber until completion or confirmed departure, and uses teal for verified quest areas or proximity to known objective locations. Quest grouping, focus, and the tracking order are not changed. If WoW briefly withholds location data, existing highlights are retained in the same zone. Highlights do not require a walking-path provider.

A skull marks a group quest when WoW identifies it as a group quest or recommends more than one player. The quest tooltip shows the recommended group size when it is available.

Use **Dungeons** next to **Zones** to filter Nexus Quest to a dungeon for which you hold quests. The list uses recognizable dungeon locations and quest data, and does not treat all group quests as dungeon quests. In Progress and Completed still apply. Choose **All zones** to clear the dungeon filter.

Zones includes held quests from collapsed Blizzard categories, without changing their visible collapsed state. The list refreshes when quest data becomes available. A held quest with no verifiable zone appears under **Other quests** rather than being assigned a guessed zone.

**Quest Party Progress** is on by default. Click the person icon just left of In Progress / Completed to toggle inline remaining counts for other party members. Inline starts off and does not affect hover or quest retention. The inline view puts your objectives first, followed by a separate Party objectives section grouped by player. Only reported unfinished objectives are listed, and older counts are marked last reported. Hover a Nexus Quest entry to see the counts WoW reports for your party, without sending addon messages. A quest can stay in In Progress while a party member still needs objectives, even after you complete it. After your turn-in it is a display-only entry, with no tracking or map actions. If WoW stops reporting a member, the tooltip marks last-reported counts as unavailable for up to 45 seconds. Leaving the party, disconnects, or reported completion clear pending entries as applicable.

In Nexus Quest, click a ready quest's left tracking circle in Completed to pin its verified turn-in location. Click again to resume regular tracking. Pinning can't show a destination where the game and bundled data don't identify a finisher. The pin ends when you turn in or remove the quest.

### 1.5.23
- Added All Zones to the Map and Minimal Zones panels.
- Focused ready-to-turn-in quests use exact native or verified bundled finisher locations. Guidance stays visible closer to the NPC; lines require a verified path and a reliable map position.

### 1.5.24
- Added the Nexus Quest right-click menu in both themes. Show on Map, Show in Quest Log, and other standard actions use NQT and Blizzard's UI.
- Abandon Quest names the quest and requires confirmation, checks eligibility and verifies the exact staged quest ID again before acting. Party-only quests and blocked in-combat actions cannot be abandoned from Nexus Quest.

### 1.5.25
- Confirmed abandoned quests disappear from Nexus Quest, even if the WoW quest log briefly shows stale data or a party member still has the quest. A confirmed turn-in can still show party progress. Reaccepting a quest restores its entry.

- Current Zone uses the current dungeon when inside a party instance, including named floors. All Zones and explicit filters remain available, and In Progress/Completed still apply.

### 1.5.26
- Nexus Quest shows Ready to turn in instead of your completed objective checklist. When a verified destination is available it shows the map name and coordinates, plus the finisher name when NQT can verify the NPC at that point. The existing party-progress controls still show unfinished party objectives. Looking up a destination does not change watches or GPS focus.

### 1.5.27
- Turn-in rows put area and coordinates above the finisher name.
- Click a verified NPC name out of combat to ask WoW to target that exact name and apply a diamond. Uses a native secure button on a real click, with no automatic targeting or interaction. Targeting and marking still depend on the client, nearby NPC availability, and marker permissions.

### 1.5.28
- Selecting a zone or dungeon with quests ready to turn in but none in progress automatically opens Completed. The manual status toggle still works, and the temporary fallback does not replace the player's status preference.
- The Dungeons picker has All Dungeons. It combines and deduplicates dungeon quests without including outdoor quests; the Zones picker still has All Zones.
- Nexus Quest always uses the compact layout. Font size is still adjustable; the old Compact/Roomy setting is gone.
- Minimal is the default theme for new settings. Existing Map and Minimal selections are preserved.

### 1.5.29
- Quest titles and turn-in NPC names have separate mouse hitboxes. A title opens the quest; a verified NPC name uses the higher-layer secure click to target and mark, and never opens the map if the action is unavailable.
- The same hardware click also sends a native Assist ping for the targeted NPC, subject to range and ping permissions.

### 1.5.30
- The NPC click no longer requires the turn-in target to be assistable. The native diamond and Assist ping are attempted on a living exact-name target, including neutral quest NPCs. A failed lookup still cannot mark or ping the previous target.

### 1.5.31
- Corrects dungeon grouping for The Drowned City and other Forever launch dungeons when the game provides no usable dungeon map or quest category. Uses verified quest and instance IDs as well as the existing native lookup, without guesswork from a generic dungeon tag.
- Adds live search over the entire held quest log, including active and completed quests. Match partial titles, IDs, zone and dungeon names, or objective keywords; Escape clears the query.
- Moves the font-size and dungeon/zone controls immediately below the top status/theme row.

### 1.5.32
- Search Results, All Zones, and All Dungeons show named, collapsible branches with quest counts. Each quest appears once, under its best known area or dungeon. Search favors areas that match the query. Clicking a branch toggles its rows without changing tracking, and Nexus Quest remembers each view’s collapsed branches.

### 1.5.33
- Settings now have General, Auto Macro, Nexus Quest, and Dungeon Position tabs. Dungeon Position controls the map view, automatic opening, and player/party icons.
- Opening the world map inside an instance opens Dungeon Position first when enabled. World Map switches back for that opening. An already-visible Dungeon Journal map takes precedence; otherwise AutoTrack can render floor textures directly from an installed Journal or use the client’s own matching floor art.
- No third-party art is bundled. If neither the client nor the installed Journal exposes floor art, the panel explains that there is no map available.
- Position icons only use the supported C_Map API and a matching native floor. Unavailable, restricted, or wrong-floor coordinates are not shown. Custom Journal artwork has no reliable coordinate alignment; AutoTrack never projects dots onto it from a different map.

### 1.5.34
- Nexus Quest search uses the same font size as its section heading, follows the font-size controls, and has a taller field.

### 1.5.35
- Nexus Quest search starts tucked behind the magnifying glass at the far right. Click it to start typing. Search stays visible while working; click X or delete the query to close it.
- Dungeon Position can draw on Dungeon Journal's live map view when the selected dungeon and visible floor match verified native tiles. It only shows locations the game makes available; opening the map from Dungeon Position settings reports when live positions are unavailable.

### 1.5.36
- Auto Track was renamed to Rankor Tools. Keep the AutoTrack folder in place so existing settings, slash commands, action-bar macros, and keybinds continue working.

### 1.5.37-preview
- Local only. Tries native WoW pins on matching verified art where permitted; the Open Dungeon Map button can report a game-provided area label when the coordinates are unavailable.

### 1.5.39-preview
- The addon now displays as Nexus Quest Tools. Install folder, saved settings, and keybinds are unchanged.

### 1.5.48-preview
- Ctrl-left-click a recognized quest item in the default bags to open its quest details without changing tracked quests. Items with more than one matching active quest are left alone.
- Dungeon Position can show an approximate room on verified native artwork for the Mast Room and Ironclad Cove in Deadmines. This is not a step-by-step location. If Dungeon Journal has another floor open, choose the corresponding Journal floor or use Game floor map.
- Selected room geometry and native tile IDs adapted from [Forever Dungeon Routes](https://github.com/Checkov23/ForeverDungeonRoutes), copyright (c) 2026 Checkov23, [MIT license](https://github.com/Checkov23/ForeverDungeonRoutes/blob/main/LICENSE). Dungeon map art is read from the client, not included.

### 1.5.49-preview
- Dungeon Position now also recognizes Dungeon Journal's standalone window. It still requires matching artwork and either an exact client position or a verified room anchor, and does not show a marker over unrelated dungeon art.
- /nqtdungeon reports which map window is open and the public area labels, so an unavailable position can be distinguished from a missing calibration.
- Ctrl-left-click now opens the native quest details without opening the map. Exact item associations and leftover badges work with stock bags and EnhanceQoL Bags. /nqtbag reports whether the badge setting is enabled, active-quest coverage is verified, and how many badges are visible.

### 1.5.50-preview
- Dungeon Position > Boss Target Marking lets the existing Smart Target key use Skull, then X, on living detected bosses in dungeons or raids where you have marking permission. It uses exact distance if the client reports it for all candidates, then available range checks, then a stable detected unit; it cannot scan undisclosed bosses. Enemy nameplates expand the visible candidates; target and mouseover also work.
- The optional Attack ping uses the same press. The stored mob and the standard character macro are unchanged. Boss marking is opt-in, only on genuine out-of-combat Smart Target presses, and is never attempted automatically or by reading game memory.

### 1.5.51-preview
- Boss Target Marking uses the original Auto Track action-bar macro as well as the Smart Target key. It now selects the boss by exact name before applying the marker and optional ping. The Stockade boss creature IDs are built in so they work even without Journal. Enemy nameplates or a manually selected boss are still required when the game does not expose a boss unit.

### 1.5.52-preview
- Recognizes visible dungeon bosses by verified NPC ID or exact known name even when a nameplate's identity is partly restricted. Stockade can also search known boss names on the existing press, starting with Targorr the Dread and Hamhock, then advancing after a miss. The default macro remains unchanged outside supported instances.
- An unreadable mark state no longer prevents target selection. The macro will skip changing raid icons when it cannot verify which icons are free.

### 1.5.53-preview
- Ctrl-left-click a bag item tied to one verified active quest to search for that exact quest in the Nexus Quest floating log. A collapsed panel opens without capturing the keyboard, opening the stock quest window, or changing quest tracking.
- Boss marking reserves existing Skull/X assignments even when the first boss moves off-screen, and uses the selected boss explicitly for Attack pings. Built-in roster: 292 boss records across 35 dungeon/wing lists, checked against DungeonJournal 2.1.5, plus client boss units and the installed Journal's additional data when available.
- Nexus shows its own verified quest link and character status in the bag tooltip. Teronis' Journal (item 5505) links to Raene's Cleansing (quest 1023). This is not a deletion recommendation.

### 1.5.54-preview
- Boss Target Marking now uses all eight raid icons: Skull, X, Square, Moon, Triangle, Diamond, Circle, Star. It skips occupied icons, stops assigning icons when all eight are in use, and can free an icon when its boss is confirmed dead.

### 1.5.55-preview
- Boss icon priority: Skull, X, Triangle, Square, Diamond, Star, Moon, Circle. Recheck from Skull on every press and reuse a confirmed deceased owner's icon.
- An unreadable copy of a known or reserved owner no longer prevents marking the next boss. If a different unit's marker cannot be checked, leave marks untouched rather than risk overwriting. /nqtboss reports the prepared mark or why it is unavailable.

### 1.5.56-preview
- A confirmed mark removed from the boss you currently target now frees its old icon. The next press can apply the highest free icon to that boss again. Off-screen or unreadable state still does not clear a reservation.

### 1.5.57-preview
- Refresh the action-bar macro on WoW's actual marker-change event. A previously confirmed mark no longer has an extra half-second lock after being cleared on the selected boss; a positive read on a nameplate is valid confirmation too. Unknown or conflicting reads will not release another boss's mark.

### 1.5.58-preview
- Reconcile manual marker removals on visible bosses even when no boss is selected, using the same observable unit identity and marker-change event. If a selected boss's first mark was never confirmed, retry its own reserved icon instead of getting stuck. The macro no longer issues its extra dead-target clear command. /nqtboss also reports available verification for the last attempt.

### 1.5.59-preview
- Prevent the boss action-bar macro from rewriting itself during its active press, including if WoW reports a raid-icon change mid-macro. Removed the optional last-target restore line; a missed exact target no longer tries to restore a different target.

### 1.5.60-preview
- Do not reserve a second icon when the game reports a different existing mark on the acquired boss. Do not create untrackable anonymous reservations.
- Retry release/recovery follows raid icon priority, not Lua table iteration order. /nqtboss distinguishes a press with no marker command from a mark attempt and shows a recent game error if available. Targeting and pings remain unchanged.

### 1.5.61-preview
- Keep uncertain marks on their original owners. A missing icon read does not let Skull move to another living boss.
- Carry the exact native search name into the result when WoW hides the name and GUID from Lua. This keeps repeated presses advancing Skull, X, Triangle without changing the targeting or ping commands.

### 1.5.62-preview
- Smart Target keybind can try multiple unmarked boss names on one hardware press when the client hides its nearby units. Keep pressing to mark one additional boss per press in the usual icon order. The 255-byte macro limit can still require another press for later names. The regular action-bar macro retains its verified behavior.
- Stockade: try the official player-point API on the verified single floor even when the client doesn't report the current map ID, without overriding explicit icon rules. When no live position is available, Dungeon Journal can show a short-lived, clearly labeled last-known landmark for portal entry and uniquely mapped boss pulls. Reloads and roaming Targorr are not position signals.

### 1.5.63-preview
- On the Smart Target binding, try the full Stockade roster using the native secure macrotext action rather than the stored macro's shorter 255-byte format. If no unmarked boss responds, reacquire and ping the last reachable boss without moving its marker.
- The action-bar macro stays at 255 bytes and still probes one new hidden name per press, but now re-finds the last successful boss after a miss whenever the fallback fits.

### 1.5.64-preview
- Match Stockade floor 225 using the verified legacy game tiles or Dungeon Journal's matching map copy, even when Forever returns no map-art metadata. Render the live player point only if WoW provides one. The diagnostic now separates raw coordinate availability from artwork matching. Boss logic unchanged.

### 1.5.65-preview
- Use the fire-cat artwork when the owned Auto Track action-bar macro would show WoW's question mark. Leave a linked mob portrait or manually chosen icon alone.

## Standalone quest reference coverage
Built-in game APIs handle the normal quest log. The small handwritten bag lookup includes Goretusk Liver for Goretusk Liver Pie and Murloc Eye for Westfall Stew, individually checked against:
- https://www.wowhead.com/forever/quest=22/goretusk-liver-pie
- https://www.wowhead.com/forever/quest=38/westfall-stew

These lookups cannot cause an item to be marked safe to discard. No Wowhead database or drop-rate table is bundled.
### Optional drop-rate observations
Data from Everloot (https://everloot.app), CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).
EverlootDrops.lua is the separately licensed adapted data. It holds only NPC/object IDs, item IDs, and observed counts; no game-file layer or install pseudonyms. Snapshots: https://everloot.app/database/download (November 14, 2026) and https://everloot.app/docs/api/rollups-drops (data as of November 26, 2026). Keep the credit and share this adapted data on the same license. Filters: public observations from at least three installs for NPC and object sources. For each item and source type, smaller samples fill gaps only when no source has at least 20 eligible windows. Newer observations replace older ones for the same source unless the older sample is the only one with at least 20 windows. Rates are rounded up for display; a range indicates that different sources have different rates. Counts were not pooled. An absent rate is unknown, not zero. Observed rates per eligible loot window are estimates, not game constants. The November 28, 2026 refresh (04:50 UTC) only adds exact Forever quest objective items from public, confirmed rows with at least 12 loot windows and two successful windows across at least three installs. It retains better previous samples and does not import raw uploads or lower-confidence rows. `tools/refresh-everloot-quest-rates.cjs` checks the complete consecutive API snapshot; `lua tools/audit-nqtdb-loot.lua loot-gaps.tsv` reports the remaining review queue from the actual Nexus Quest data selectors.

## Standalone map pins versus Questie Forever defaults

In Nexus Quest settings, Show standalone map pins is on by default and is independent of other addons. Where Forever reports them, NQT shows available starts, active quest/waypoint pins, ready turn-ins, flight masters, and service POIs. It avoids drawing over detected stock quest pins. The standalone pins appear on the world map, not the minimap. The world map shows cursor coordinates while supported.

Additional observed service pins: 12 innkeeper, 39 flight-master and 51 mailbox records. Coordinates are approximate interaction points, not exact spawns. Known factions are filtered; a mailbox or inn with unknown affiliation does not imply access. Observed quest givers is a separate off-by-default option, with 61 recorded locations. These are prior observations, not proof the quest is offered to your character.

Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). The separate ForeverTownPins.lua data is adapted from https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf (Forever builds 1.60.1.70959, 1.60.1.71037, 1.60.1.71091). Numeric positions and service interactions only; no names or quest prose. Filtered to supported categories and coherent coordinates; observed giver inclusion requires the location across two snapshots.

Audit: Questie Forever 12.15.0 defaults enable quest/available starter-item/object/monster/event/turn-in pins, party objectives, NPC patrol paths, map and minimap icons, world-map coordinates, map controls and next-chain/NPC quest tooltips. It also enables innkeepers, flight masters, mailboxes, meeting stones; most other services are off by default. Fresh Questie allows repeatable, event, dungeon, raid and PvP quests where eligible, not AQ/SoD extras. NQT does not claim full parity: broad remote availability and prerequisite/phase logic, starter-item source pins, complete per-mob/object spawns, party-only map points, patrol paths and full service/meeting-stone coverage still need verified data. NQT does not load or consult Questie for these gaps.


### Additional quest turn-in reference coordinates

Selected turn-in references adapt coordinates from [AllTheThings WoW Addon](https://github.com/ATTWoWAddon/AllTheThings), Forever source snapshot 0b14eb6ccb55d16c48531bed794735bf97100441, verified against the exact Forever quest and entity records. These references are not native GPS pins.

```
MIT License

Copyright (c) 2026 AllTheThings WoW Addon

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

### Supplemental quest endpoint pack
ForeverVerifiedEndpoints.lua is adapted under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) from [wow-completionist-data](https://github.com/danielalanbates/wow-completionist-data/tree/64feae0e472c5b615e72e682ce470df03d485056) by Daniel Bates and contributors and [Warcraft Wiki](https://warcraft.wiki.gg) contributors. The Lua file records applicable Wiki revision IDs; view them via https://warcraft.wiki.gg/index.php?oldid= plus the revision number. Numeric locations use corroborated [Efficient Games](https://efficient.games) Forever observations (CC BY 4.0) where available. NQT selected, cross-checked and normalized this subset; it contains no third-party quest text. Coordinates are fallback references; NQT uses the client to verify navigation pins for these entries.

### Quest mob names and drops

Nexus Quest shows known corpse-drop mobs under the item. Click a listed mob or a verified kill objective to set the exact saved Auto Macro name; this doesn't target, mark, or ping the mob. The saved-name lock and combat restrictions still apply. Hover the owned action-bar macro to see its saved name and any available mob details. The bundled English creature names, observed classifications and levels, and named quest corpse-drop links in `QuestMobData.lua` were adapted from [Efficient Games' live Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/1339ce5600bbc2b12e8f1081e584f548f62fa57f/data/wowf) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Drop-source names are observations, not an exhaustive list.

### Share quests with your party
Open the Nexus Quest toolbar and click the green arrow next to Level Guide. Share All Quests checks your full log, Share Zone Quests uses Current Zone (or your current dungeon), and Share All Dungeon Quests checks every dungeon represented in your log. The batch attempts native offers one at a time; WoW decides recipient eligibility, and party members still accept each offer themselves. Use Stop Sharing in the same menu to cancel the remaining attempts.

Share Verify lists quests party members are confirmed not to have in their logs. Unavailable status is skipped. The same verification applies to bulk sharing. Use Share next to a quest to make a native group offer. Accepting the quest removes that member as a candidate on refresh. When WoW reports that a matched recipient has completed the quest or is not eligible, the addon reports the reason and drops that recipient for the current party session. WoW decides who receives each native group offer; a pending or unanswered offer is not a rejection.
With the party progress button on, a confirmed missing member appears in red with a green Share arrow on the quest row. That arrow makes a native group offer, not a private invite; the game controls delivery. The member returns to the usual progress display when their quest is confirmed.

Share Verify also shows quest level and pickup details, including the NPC and coordinates or the item and pickup area when known. Dungeon and objective context are labeled separately when the start location is unknown.

Share Verify and the inline party rows show Offer pending while a recipient decides. An unanswered offer becomes available to retry after the short wait if WoW still confirms the quest is missing.

Nexus Quest can match exact enUS quest item names from bundled Forever client data before the item cache finishes loading. Unknown rates are not invented, and solo and group quest samples remain separate.

Nexus Quest labels older **loot evidence** by what the record actually measured. Quest-specific archives retain their solo/party mode, build and opened-loot denominator where recorded. Item-only Everloot windows are not checked for quest eligibility or group mode; object observations do not become corpse estimates. Classic and published references are marked as references, not current Forever odds. The exact quest-objective guards for historical fallbacks are from [Efficient Games’ Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest prioritizes observed Forever rates, then published references for exact items and creatures. Supplemental estimates in ForeverQuestFacts.lua use adapted [Efficient Games loot observations](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), filtered to known quest objectives and grouped by game build and solo/party mode. Loot-window samples are estimates, not guaranteed per-kill probabilities.

Nexus Quest adds a short **Next** line to selected active tool objectives, including the correct Felwood moonwell, the Gorishi hive sample, and the supplies still required. The line clears when the exact objective finishes. For the Windfury Cone step, only cones carried in bags count; a supplemental Mortar and Pestle tile waits for all eight. Explicit in-game quest item buttons stay visible. An instruction is not a promise that the character is close enough to use the item. Adapted from [Efficient Games’ pinned Forever quest, objective and item-use records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest also shows **Forever loot samples** on supported item objectives and per-mob portrait hovers. Each sample is tied to one verified quest objective, NPC, party mode and historical client build. The numbers are observed item slots and opened loots, not a probability per kill. “Limited sample” marks a small or single-contributor sample. The exact native quest/item matches and numeric observations were adapted from [Efficient Games’ pinned Forever exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Different builds and solo/party observations were not pooled. A missing sample is unknown, not 0%. Some exact creature sources have a verified recorded region, client build and solo/party context but no usable numeric sample. The creature's Nexus Quest tooltip labels that as a source observation, not a drop rate. The region is where that source was observed, not a pin or guarantee; a newer/unknown client or a different quest objective cannot reuse it.

A **Recorded object sources** row can also explain where a still-needed quest item was observed in an opened container or gathering object. Hover for the exact source, recorded item slots and opened-object count on the supported build and mode. Separate objects stay separate, and the note is not a drop chance, automatic action, or route.

**Recent creature observations** shows additional exact creature/item recordings from Forever build 71346 that did not already have an equivalent sample in the Nexus Quest display. This read-only list preserves the original solo or party opened-loot count and separates same-named creatures by ID. It does not trigger or alter a targeting action and does not estimate a drop chance.

For verified active outdoor objectives, a small orange **!** by a hostile nameplate and a line in its normal hover tooltip show the exact outstanding kill or item. It is intentionally not a blanket highlight for every mob in a zone. Nameplate and tooltip eligibility use native creature, objective, zone, faction and progress checks, with no addon targeting, loot or attack on hover. The outdoor relationships in QuestMobData.lua adapt [Efficient Games native Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); the selected observations do not imply a drop percentage, and unsupported rows do not add a marker.

Nexus Quest calls out **equipped turn-in gear** on verified Dungeon Set upgrades (*An Earnest Proposition*, *Just Compensation*, and *Saving the Best for Last*) on Forever build 71346. The warning appears only for an exact required piece currently in one of the player’s equipment slots. It updates when that slot changes and leaves the stock objectives, readiness, and turn-in controls alone. NQT never equips or unequips gear and does not turn in the quest. Source: [Efficient Games’ pinned Forever quest and item records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

For the same verified Forever b71346 Dungeon Set upgrades, Nexus Quest also points out when a **missing turn-in piece is in your bank**. Each required piece is checked separately; the closed-bank count is labeled last known. It is a retrieval hint, not readiness or proof that multiple quests can each use the same copy. Existing equipped-piece, carried-item, dungeon-source, and coin-cost details stay separate. Uses the [same pinned native quest and item source](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), CC BY 4.0, and the character-bank count (excluding reagent and account storage).

Nexus Quest shows the current **base profession rank** toward skill 20 on verified active Camping 101 objectives, alongside the same exact trainer. Temporary bonuses do not count in this display. If WoW has not reported the matching base skill, the original trainer instruction remains without a progress number or a ready claim. Only the expanded Rank list with relevant instructions listens for changes; no extra polling. See [Blizzard’s Forever Camping guide](https://news.blizzard.com/en-gb/article/24301516/gather-around-the-campfire-in-world-of-warcraft-forever).

Nexus Quest names the correct **riding trainer** on supported active Apprentice and Journeyman objectives. Camping 101 shows the trainer to see once the required profession skill reaches 20, and selected campfire quests name the correct campfire and show the wait step after the sit objective is credited. These directions are adapted from [Efficient Games’ pinned Forever quest and objective records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They do not train skills, change quest readiness, or place waypoints.

Nexus Quest shows how many mount previews are left on verified first-mount and epic-mount quests. It names the recorded quest region, then calls out the reward choice when the last exact native preview is checked. The original preview entries stay visible. These presentation notes do not purchase, inspect, target, track or choose a mount. Exact English quest and objective identities are adapted from [Efficient Games’ pinned Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Ready Nexus Quest rows may identify a previously unnamed exact recipient from a recorded same-build NPC hand-in. For example, the Ragefire Chasm objectives lead back to Rahauro in Thunder Bluff, and Thera Duskwhisper is the contact for the unnamed owl statuette hand-in in Winterspring. These labels do not pin or route the player or replace a known live recipient. Adapted from [Efficient Games' pinned Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can name Ozzie Togglevolt in Kharanos for the ready Alliance quest The Day After, where available for the verified Forever build. Bewitchments and Glamours also has a verified Alliance-only Garion Wendell fallback on build 71139; that does not replace the Horde hand-in. Existing live names take priority and these text-only directions do not pin or route anyone. Adapted from [Efficient Games’ pinned Forever records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Existing Nexus Quest quest-item hovers can explain the next use of fourteen additional verified tools, including readying a sample container, treating wounded soldiers, opening Twilight Cages, restoring pylons, and handling the exact summoning or collection step. Instructions require the held quest’s exact unfinished objective, a carried matching item and its expected item spell on a supported build. They do not add an item button, choose a target, cast a spell, or claim an item is usable out of range. Adapted from [Efficient Games’ pinned Forever quest and item-use records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

On a supported Forever build, a Nexus Quest creature hover for an exact opened-loot sample names the objective item and shows its current progress. Shared creature portraits no longer make different quest items look like the same drop. If that exact requirement completes, leaves the log or becomes unreadable, its previous sample stops showing until the requirement is verified again. Existing item counts, source order, click behavior and observed loot denominators stay unchanged.

Nexus Quest supplies a written next step for forty verified scripted escorts and defenses that have no ordinary tracker counters. For example, follow Belnistrasz to the idol before defending his ritual, distinguish the three OOX escort destinations, and stay with the correct Gizelton Caravan segment. These instructions appear only on a personally held, unfinished supported quest with a readable empty objective list. They do not show whether an escort has already started, select a target, or direct a route. Adapted from [Efficient Games’ pinned Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest also shows practical clues for thirty-nine verified investigations and contacts without ordinary objective counters. The exact active quest distinguishes the barrel and windmill steps for Captain Sander, the pyre and keep steps at Fenris, and each of the three Un’Goro pylons. This is the written manual task on the confirmed held quest, not an automatic action, a map pin, a completed check, or new Level Guide availability. Adapted from [Efficient Games’ pinned Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

When a supported quest is ready and the game supplies no recipient name, Nexus Quest can show a **recorded hand-in** with a name and zone. The label is not a waypoint and does not override another live destination or a stronger existing name. It is based on same-quest native completion dialogue and named actor/zone evidence from [Efficient Games’ pinned Forever records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest adds native approach and interaction notes to selected active scouting and dialogue objectives, including some Mount Hyjal and cross-zone preparations. These are narrative directions (for example, the shoreline anchor in Redridge or the broken cannon in Hyjal), not new waypoints or proof an event has started. Directions only appear for the player’s matching unfinished objective and are adapted from [Efficient Games’ pinned Forever quest records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can show **what to do** on verified game-object steps, such as bringing the correct item, handling each object separately, or opening the right container. These are short directions adapted from [exact native Forever quest records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) provided by Efficient Games under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). These steps do not estimate loot, target NPCs, place pins, or use items. If the exact active counter is unavailable, NQT leaves the game’s objective wording intact.

Performance: coalesces routine quest-watch updates and native map pin refresh bursts, and avoids scanning unopened quest starter candidates or the full loot-item catalog during routine quest progress.

If the built-in tracker has no quest item button, Nexus Quest can show a held item with an on-use spell when the game links the item to that exact active quest. For The Lost Pages, the quest row lists missing manual pages by chapter and shows one manual bind button only for a complete set you carry. This excludes your bank and never binds anything automatically. The exact three recipes come from the [Forever client’s chapter spell records](https://foreverdb.net/spell/20529); matching [native quest and observed item-use data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) is attributed to Efficient Games (CC BY 4.0). Selected multi-stage item quests also show a **Next** instruction based on their exact unfinished objectives. The new totem button requires the matching item and on-use spell in your bags; it never casts for you. Objective and item-use evidence is from the pinned [Efficient Games Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), CC BY 4.0.

### Classic drop-rate fallback

Nexus Quest > **Use Classic drop rates**, enabled by default, shows Classic estimates only when no Forever rate is available, and only for the same quest ID and required item ID. Turning off **Show item drop rates** hides all percentages. A Classic estimate can differ from the current Forever rate.

`ClassicQuestDropReferences.lua` is an independently sourced numeric data table adapted from [CMaNGOS Classic-DB](https://github.com/cmangos/classic-db/tree/04bc47631b680b99cdfeee88488dafb5e871c207) under its [GPL-3.0 terms](ClassicDB.LICENSE.md), with the original [copyright notices](ClassicDB.COPYRIGHT.md). The table contains no upstream quest text, names, or comments. Rebuild it with `node tools/import-classic-drop-references.cjs classic.sql.gz NQT/ForeverQuestFacts.lua NQT/ClassicQuestDropReferences.lua` and the [pinned upstream source archive](https://github.com/cmangos/classic-db/blob/04bc47631b680b99cdfeee88488dafb5e871c207/Full_DB/ClassicDB_1_12_1_z2815.sql.gz). Only direct, ungrouped, unconditional loot rows contribute percentages; grouped and reference loot rolls are not estimated.

Additional portrait models and exact quest/item/corpse associations in QuestMobData.lua are adapted from [Efficient Games Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Existing verified portraits take priority. Loot links are scoped to the observed quest and required item; they are not guarantees for every creature or situation.

ClassicQuestMobReferences.lua is an independent fallback adapted from the same pinned CMaNGOS Classic-DB revision and carries the same [GPL-3.0 notice](ClassicDB.LICENSE.md). It matches exact quest/objective IDs against Forever and includes only quest-only direct creature loot as collect sources. Known Forever records take precedence; an unambiguous Classic model may fill a missing portrait for the same creature ID. Rebuild with `node tools/import-classic-mob-references.cjs classic.sql.gz NQT/ForeverQuestFacts.lua NQT/ClassicQuestMobReferences.lua NQT/LevelGuideData.lua NQT/QuestMobData.lua`.

### NQTDB

Nexus Quest can add a short approach or contact note to matching held exploration goals. For example, one quest category says Stormwind even though the search begins at Sentry Point outside Theramore. Named preview stages stay separate, and the guidance disappears when the matching goal is checked. Directions adapt exact English native quest and objective evidence from the [Efficient Games Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Directions neither add coordinates nor prove a route or change the quest's target or state.

A starter drop can be verified even when its exact pickup position is not. In that case Level Guide and Share Verify can name its observed source and independently matched instance without giving it a route or showing the outdoor entrance as the pickup. The pinned Efficient Games Forever loot, quest and creature/name records remain CC BY 4.0; the exact numeric Classic starter and dungeon identity checks use CMaNGOS Classic-DB (GPL-3.0-only, notices included). `tools/import-forever-starter-witnesses.cjs` optionally emits a TSV audit that separates valid areas, named but unmappable pickups, starter identity uncertainty, and missing actual pickup witnesses. A static starter metadata flag alone is not treated as verification.

Nexus Quest can show separately corroborated outdoor turn-in labels for held, ready quests when no better source is available. Exact Forever NPC hand-in links, faction and close recorded positions are independently checked against Classic quest-recipient facts. Without a same-build completion witness these records are display hints and native-map lookup hints only, not standalone GPS destinations.

When a quest requires using a held item on a specific object, the route engine can fall back to recorded approach locations if no usable native waypoint is available. NQT requires repeat successful casts on the exact objective target in more than one Forever build, and checks that the quest is held, the objective is unfinished and the usable item is in the bags.

The standalone route engine can also use repeated outdoor object-loot approach positions for held, unfinished item objectives. It matches the quest, item and required amount against Forever records; each contributing loot window contains only the matching quest item. Native waypoints always go first. These are nearby observed pickup locations, not exact object pins.

The Level Guide shows dungeon quests visible with your current filters separately from quests in your log and all cataloged quests for the dungeon. The catalog includes other factions, class-specific quests, and quests you already completed; it is not a promise that all are available at once. The **Hide In-Log Quests** checkbox hides held quests from the visible list when checked. **Leveling** and **Top 10 Zones** compare currently feasible leveling work, including separately shown dungeon XP, estimated effort, and the larger future catalog. Pickup counts require a current WoW quest-start pin or an offer from the open NPC dialogue. Static catalog and old observations never count as available by themselves. Zones and dungeons are still browseable without confirmed offers. Where WoW does not report XP, the guide falls back to level and catalog reward data; estimates are labeled. Pix Xizzix weekly objectives use the exact dungeon targets in the Forever build 1.60.1.71139 quest export.

Level Guide uses exact quest/item drop evidence for the current supported group context before generic item evidence. Solo estimates are not reused as party measurements. The work score treats opened-window-only records as a planning proxy, not an exact count of kills or time.

NQTDB also includes exact quest-conditioned Forever corpse rate estimates where compatible current-mode rates were absent. Efficient Games has at least 12 matching opened loot windows and 12 known corpses, with a minimum of two unshared recorded drops; each estimate is computed from one build's measurements and checked against the publisher's documented formula. We do not synthesize odds for unobserved quest items or reuse solo figures for this batch in party mode. Reproduce the gap input using `lua tools/audit-nqtdb-loot.lua rates-before.tsv "" "" before-exact-rates`, then run the pinned exact rates importer.

Vendor Icons place service symbols beside nearby NPC names when WoW supplies a usable nameplate, including a gold key for innkeepers. Vendor Icons can recognize verified Forever merchants by creature ID when the client omits the subtitle. Repair availability comes from observed merchant windows, and Level Guide adds opt-in vendor/repair pins only for matched outdoor merchant locations and known faction. These lookups exclude world objects disguised as NPCs and do not modify default minimap pins.

Verified trainer windows also add exact NPC-ID icons and opt-in Level Guide pins for class, profession and weapon trainers. Class specialties use reported titles; profession specialties use a matching title or the profession required by recorded training services. A trainer with no trustworthy specialty retains its generic icon. Exact fishing trainer IDs can display the fishing icon without a visible title, and explicit Fishing Instructor titles also work. A plain Fisherman title is not proof of a trainer.

The optional quest-start item popup can use an exact NQTDB starter witness if the bag has the item but the client omits its quest ID. A known native quest ID always wins. The fallback works only when the game confirms the exact quest is neither in the log nor completed; it does not accept quests automatically or make up an item’s origin.

A separately verified quest starter can locate an already-held quest in Level Guide when the original quest record has no area. For example, NQT can identify Sorek in Orgrimmar for A Troubled Spirit without assuming that other classes qualify for the unheld quest.

Some endgame quests are described by the Forever client but have no independently verified offer. When a player actually holds one of the verified IDs, NQT can fill in exact objective items and rewards while the game is still loading details. These records never create a quest recommendation, start pin or routing destination on their own.

Level Guide filters out catalog-only internal placeholders such as <NYI>, <UNUSED>, and [DNT] instead of recommending them as playable quests. It still honors actual held quests and live quest-start pins. The offline Forever facts audit compares exact current-build identity, level, race/class masks, area, and item counts without treating unknown historical quests as proved. Run `node tools/audit-forever-quest-facts.cjs <pinned-quests.enUS.json> NQT` with the November 27 build 1.60.1.71139 [Efficient Games export](https://github.com/JIVESCORP/eg-link-output-wowf/blob/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf/1.60.1.71139/quests.enUS.json), CC BY 4.0.

The pinned November 27 Forever client export corrects Treaty Obligations and Fledgling Rescue from level 51 to level 41. Both retain minimum level 40, their exact objective IDs and their client faction masks. Their verified coin rewards are now available in Level Guide. The two numeric corrections can be reproduced with `tools/reconcile-forever-hinterlands-levels.cjs` and the existing quest-rewards importer.

Level Guide objective details use the same verified monster portraits as Nexus Quest for kill and collection objectives. Nexus Quest can also offer the actual enemies for selected counters that credit a different creature: the two screechers for Screecher Spirits, Theldren for The Challenge, and Skyhopper for Bugged. Click the exact creature portrait to set its macro. A verified name can still be targeted when its model is unknown; quest objects and scripted credits are not guessed as targets.

If a quest mob lacks a portrait, NQTDB can supply an actual model listed for that exact Forever creature ID. Where a mob has several equally common appearances, the log shows one of those appearances until a live target portrait is available. Hidden quest-credit units are excluded.

Nexus Quest can name documented loot objects for exact objectives previously missing a source. It requires confirmed positive public Everloot windows or repeat positive Efficient Games observations, plus an exact named object profile. Ordinary and spell-tagged object interactions (such as gathering and opening chests) use the same repeat-observation check. Objects with different IDs but the same display name share a text label, never an actionable object identity. This adds no percentage or map pin and does not expose object names to NPC targeting. The adapted Everloot observations remain CC BY-SA 4.0; Efficient Games profiles and observations are CC BY 4.0. Attribution and snapshot IDs are in the generated section. Rebuild the baseline gap input with `lua tools/audit-nqtdb-loot.lua loot-source-before.tsv "" baseline`, then run the named pickups importer with the public snapshot and pinned records.

Nexus Quest shows the character’s live standing and exact recorded minimum on verified reputation objectives, including Gelkis/Magram, Timbermaw Hold, Argent Dawn, Zandalar and custom Forever factions. If the current bar uses the standard reputation scale, it can show the exact point shortfall; otherwise only the reported rank or an unavailable-state label is shown. These notes do not change eligibility or completion, toggle War, or infer requirements from quest rewards. Minimum-reputation objectives adapt the matching native English builds in [Efficient Games’ pinned Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The **likely quest start** references are a distinct section. They match a single Classic-DB quest starter against the same Forever quest ID, title and level, and use an independent observed position for that exact entity. Native and checked start sources take priority. The relationships come from the pinned CMaNGOS Classic-DB SQL under GPL-3.0-only (see ClassicDB.LICENSE.md and ClassicDB.COPYRIGHT.md); observed Forever locations and names remain attributed to Efficient Games under CC BY 4.0. Rebuild with `node tools/import-classic-start-references.cjs classic.sql.gz forever-npc-exports NQT`. This does not turn a historical reference into a recorded Forever offer or a turn-in.
NQTDB is an internal NQT catalog, not a second addon or a Questie dependency. The supplemental records in NQTDB.lua adapt [Efficient Games Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They include quest interaction points, quest-item uses with observed progress, and outdoor positions where quest objective progress was recorded. Route destinations use these observations only when native pins are missing and held quest requirements match. They are approach points, not a terrain or transportation graph.

### Recorded contacts near confirmed pickup markers

Level Guide gives additional exact approach details before accepting selected quests, when their actions would otherwise be buried in the quest description. These instructions distinguish the giver’s location from the work itself, explain genuine setup steps, and do not claim navigation to unproven terrain or chance encounters. Text adapts the matching native English templates from [Efficient Games’ pinned Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Existing eligibility and observed quest markers still control what the guide recommends.

An otherwise anonymous native outdoor quest marker can show **Look for [NPC] (recorded giver)** in the Level Guide and Steps. NQT matches the exact quest and actor from the pinned [Efficient Games Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)) to the same native chart and marker vicinity. It is a contact hint, not a new verified offer, waypoint, or excuse to skip a prerequisite. Native names still come first.

### Recorded outdoor hand-ins

Level Guide → Steps can show the recorded recipient and zone for supported outdoor quests before they are accepted. These previews use matching quest and NPC completion records from the pinned [Efficient Games Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). They do not mean a quest is ready, reveal a new map pin, or supply navigation. Existing stronger or conflicting contacts keep priority.

## Friendly pet health bars

In Classes → Pet health, enter one or more exact friendly pet names (separated by commas) and choose Add to keep any previously saved names. Save list replaces the stored list, including when it is empty. Extended range is optional and requests up to 45 yards using the general outdoor nameplate setting in WoW. WoW can still stop supplying an individual pet nameplate sooner. Matching pets can show an overhead bar even when you do not have a pet of your own. Show % and the Width and Height sliders apply to both your own pet and named friendly pets. Bars require a usable WoW nameplate.

### Quest routing and bag shortcuts

With routing on, Nexus Quest can suggest a discovered flight connection or a verified Riverglades ferry crossing. Speak to a flight master normally to learn the available connections. NQT suggests transport, but never books or boards it.

Shift-right-click a quest item in your bags to filter Nexus Quest to matching active quests. Ctrl-right-click still toggles an exact item lock.

### Overhead service icons

Left-click an overhead vendor or trainer icon out of combat to target the matching NPC while its nameplate is available. Interact normally once in range. NQT does not replace WoW's overhead quest markers. Under Nameplates, Vendor Icons also keeps editable outdoor NPC names and subtitles at a fixed screen size. The NPC Name Scale slider sets the resting size; hover the text to enlarge it. Game-rendered names without an editable nameplate are unchanged.

### Independent quest selection and routing

**Routing Engine** in Nexus Quest settings is separate from **Automatically focus the closest quest**. Turning the engine off cancels walking calculations and route polling and releases decoded route and projection caches without changing quest selection. Leave the engine on for manual pins or quests, even with automatic focus disabled. The stock waypoint control remains available when the map supports it. Optional HUDs and nameplate settings no longer keep their high-frequency callbacks active while disabled.

To diagnose a visible stutter, use `/nqt perf start`, play the same route or move through the same area, then use `/nqt perf stop`. Peak module time and call counts are local to your game. Compare the same situation with the feature off and on; total frame rate also depends on WoW and any other addons.

### Active supplemental quest tools

Nexus Quest rechecks live quest status before offering or using an addon-supplied quest-item button. Reported failed, disabled, completed, unheld, or unreadable quest states cannot leave an old optional button armed. The explicit Blizzard quest-item slot, a verified current quest log fallback while the held result loads, prior completion of repeatable quests, and native combat handling are unchanged. Item evidence remains tied to supported Forever quest and item observations.

### Exact quest NPC actions

For an unfinished objective, the NPC shortcut is only active while the live quest still allows that action. In Standing Our Ground the follow shortcut uses Aamelia Windfield after the preceding conversation is credited. The matching Alliance Metzen rescue offers an exact nearby-unit shortcut alongside the existing reindeer dust control. These are manual targeting actions, not automatic movement, interactions, casts, markings, or pings for those two exact shortcuts. Quest evidence adapts [Efficient Games' pinned Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### Nexus Quest physical hand-ins

Exact ready-stage descriptions distinguish physical hand-ins that look alike: the same-titled Dalson keys open different objects, the two slime samples belong to different quests, and the cauldron key and bottle must match the named farm. The Stalvan step with packed Flintridge possessions names the Sealed Crate in Stormwind. The respective object-take records come from [pinned Efficient Games Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), on the verified builds only. No added pins or automatic object use.

Ready personal quests may show how to finish at a chest, grave, console, cauldron or another physical object. Instructions adapt [Efficient Games](https://efficient.games) original native quest text and object-role observations ([pinned WoW Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)) and established endpoint references above. No new coordinates or character actions are supplied by these directions.

### Nexus Quest field action credits

For verified held Alterac Valley, Arathi Basin, and holiday quests, a plain event counter can explain the actual action: assault the correct flag, defeat a mine's leader, check a named landmark, use reindeer dust, or launch the right kind of fireworks. It does not queue, use items, select enemies, or imply a holiday is currently active. These instructions adapt [Efficient Games’ pinned WoW Forever templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Selected live Forever field counters can show practical authored directions alongside their original objective. These are not new targets, coordinates, drop sources, or progression overrides. Exact objective and quest-template witnesses from [Efficient Games](https://efficient.games) ([pinned WoW Forever dataset](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)); directions adapt consistent English native quest text for the matching client builds.

For current active Craftsman's Writs, Nexus Quest can show the observed game quest-marker area before the requested goods are finished and remind you to carry the matching writ for normal delivery. A missing-writ warning requires matching native objective progress and a bags-only count; it doesn't change the game's Ready status or the separate Already Completed overlay. Source: [Blizzard's December 8 Forever hotfixes](https://news.blizzard.com/en-us/article/24315281/wow-forever-hotfixes-december-8-2026) and the pinned [Forever 71346 native quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/quests.enUS.json) (Efficient Games, CC BY 4.0).

Nexus Quest also distinguishes selected exact manual scene credits from kill counters: heal and fortify, speak and wait, release or bring someone back, and turn in a shipment or completed writ. A matched native scene keeps its own progress, current quest identity, valid role and allowed build; unrelated combat or collectible rows retain existing targets and choices. Nothing acts for you.

Nexus Quest also guides eleven exact Forsaken item pickups through Tirisfal, Silverpine and Hillsbrad, including the Shadowvale root cellar, Pyrewood Village Inn and Nethander Stead. The notes match the held item objective with a recorded object pickup and the native directions. They leave other existing sources intact and do not turn an object observation into a drop chance or a walking route.

Across the eastern countryside, Nexus Quest describes 34 more verified object-pickup objectives in 26 quests, including the exact Lake Everstill chest, Whelgar's four fragments, and separate supplies at Stonewatch. It keeps the unchanged item counters and any existing corpse alternatives. The hints require a matching held objective; they are read-only and make no claim about odds, availability, or a walkable route.

On supported Forever 71346 held hunt quests, Nexus Quest can show the recorded landmark for the matching unfinished creature counter. For example, the successive Worgen in the Woods quests name different search areas, and the Shen’dar bandit hunt points to the waterfall cave. This is the original quest’s field direction, not a live spawn, pin, new target shortcut, or route. Adapted from [Efficient Games’ pinned Forever quest and creature observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

An active Hunter class lesson can name the exact creature for that quest's Taming Rod, the return trainer, or the next pet-training contact when the game provides no usable directions. The note checks the separately supplied rod only in bags. Carrying the rod does not indicate the tame is complete, and Nexus Quest does not use it, target the creature, or change the game's existing quest item button. The directions adapt [Efficient Games’ pinned Forever quest and item-use exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

On verified Forever 71346 Shaman, Druid and Warlock quests, Nexus Quest names the manual rite, fountain, summoning circle, or training contact needed by the exact held branch. Current counters can advance the instruction from finding or confronting to using or making the offering. No change to targeting, casting, quest completion, map pins, timers or pathing. These directions adapt the [pinned Efficient Games Forever native quest export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### In-world native combat objectives

Nexus Quest warns when a verified unfinished quest step needs a tool that is not in the player's bags. It uses recorded quest-conditioned item use tied to the exact native step, or the same unchanged step and native supplied item on supported builds. The note clears when the tool is carried or the linked step is checked, and does not count bank items or guess that unavailable bag data means missing. This does not use items, add target buttons, or promise where a replacement can be found. Sources: [Efficient Games' pinned Forever quest and item-use exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nearby Services recognizes additional exact training menus on supported Forever builds, including actual class skills, trade skills, riding, pet training, and portals. A recorded menu identifies the service, not whether your character meets the skill or level requirements. Search combines multiple samples of the same trainer and keeps separate NPCs that merely share a name. Additional trainer and faction/location witnesses adapt the [pinned Efficient Games Forever exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The orange objective badge and unit tooltip cover additional exact active outdoor kill targets. The native typed quest and objective, originally named kill target, independently observed creature ID and quest chart have to agree; the unit must actually be attackable. These are progress markers for units already visible, not new map positions, targeting macros or drop rates. Sources: [Efficient Games](https://efficient.games) [Forever quest and creature observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The Nexus Quest quest-item button hover shows the exact use context when a recorded tool is carried and the corresponding snapshotted objective is still active. For verified finished uses, supplementary buttons are removed without overriding Blizzard’s active quest-item slot. Instructions and their exact item/quest records adapt the [pinned Efficient Games Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). No automatic quest item use or target selection.

Nexus Quest can show the exact name to look for on certain held Forever world-object objectives, such as **Mound of Dirt** for the Scythe of Elune or **Ashen Soil** in the loyalist camp. The existing directions identify the correct location when several objects share that name. These notes do not add a target or waypoint. Source: [Efficient Games Forever 71346](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0).

Active Nexus Quest can show the exact minimum live standing for additional verified centaur, Zandalar, Defilers, Timbermaw and Argent Dawn quest objectives. For example, the Magram and Gelkis versions of **Valley of Bones** show their own faction, and the Revered Argent Dawn version of the Naxxramas attunement is kept separate from its other quest IDs. Standing is read from the client, not adjusted by the addon; an unreadable standing or a changed scale is not a guessed point count. This does not claim a raid or quest is available. Native requirement references: [Efficient Games Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf) (CC BY 4.0).

Nexus Quest shows verified preparation beside specific unfinished combat objectives, including the Temporal Displacer at Andorhal's silos, the Staff of the Mountain before fighting Ve'han, and the Brazier of Beckoning for the exact Valthalak-chain boss. Named location notes distinguish Legashi Stronghold and Mount Hyjal when the native data supports them. The directions do not summon a boss, change buttons or macros, or claim a spawn or route. Source: [Efficient Games' pinned Forever 71346 native quest records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0).

### Nexus Quest additional loot sources

Current **Recorded material sources** also lists positively observed sources for supported ordinary ingredients and cloth objectives. Cloth donation variants can share the same observed source records; they are not fresh samples. The exact client build, capture dates, creature, observed zone and solo or party count are shown, with no estimates of drop chances or changes to manual target options. Source: [Efficient Games Forever 71346, Dec 9–12, 2026](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0).

Hover the creature's portrait (or its entry under the extra targets button) to see its already-recorded exact same-mode Forever sample when the previous tooltip had only historical information or none. The same **Recent creature observations** panel remains available; current observations do not create a new target or claim a drop chance. Same-named alternatives without a resolved NPC ID still retain their separately labeled records in that panel.

Nexus Quest shows additional exact **Recorded object sources** for current held item objectives, with the named object and its observed solo or party opening sample. Source: [Efficient Games Forever 71346, Dec 9–12, 2026](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0). The sample is not a drop chance, spawn promise or route. Existing receipts retain their dates and mode.


An exact corpse observation with too few opened loots appears as a recorded source on the existing creature hover, not as an estimated drop rate. For a few objectives whose older observations cannot be represented by a unique target portrait, hover **More recorded loot sources** to see the named source and its original build/mode/counts separately. Neither display changes the target list or your route. Data adapts the [pinned Efficient Games Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Some existing creature choices also show their exact observed item-slot and quest-conditioned opened-loot counts directly on hover, with the original build and party or solo context. These are current source observations, not per-kill rates or new target choices. Adapted from the [pinned Efficient Games Forever data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Open the +N menu on a quest objective and hover over a creature to see evidence for that exact source when available. The hover preserves the observation's original Forever build, solo or party mode, and opened-loot denominator. It does not invent odds or transfer a sample from a different creature. Selecting the target remains a manual click.

Hover **Recent creature observations** for current-build evidence on matching unfinished item objectives. Each exact NPC and solo/party receipt reports item slots and quest-conditioned opened loot windows, not a per-kill probability. The expanded December 9–12, 2026 captures adapt [Efficient Games](https://efficient.games) [Forever 1.60.1.71346 data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Earlier December 9–11 same-build receipts keep their original capture period. These receipts add no target choices or route coordinates.

Some Forever item objectives show an exact collection instruction rather than just a generic loot label. The instruction names the working area or object, and distinguishes collecting from carrying it to the next quest contact. The directions pair native quest text with recorded item finds in the [pinned Efficient Games Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). No inferred drop rate, new GPS pin or automatic interaction.

A verified carry-only follow-up now names its own delivery rather than passing off an older fight as the current task. For example, bring the Arcane Mote to the correct Dalaran contact and carry the earlier trophy to Farholde, Stormwind or Rog’mar. A verified original pickup remains labeled separately where known, and actual acquisition quests still show their intact source options. The note does not claim the item is carried, replace a Ready marker, or promise how to recover a lost item. Adapted from [Efficient Games’ pinned Forever 71346 quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### In-world quest-loot sources

An orange badge and unit tooltip can also identify observed creature loot for the exact item a held outdoor quest still needs. The source is matched to the live objective, hostile creature, chart, supported Forever build, faction and solo/group observation. Finishing that item counter removes its hint. This does not imply a guaranteed drop, drop percentage, exclusive source, known spawn point, automatic target, or complete route. Quest-chest, pickpocket, gathering, summoning and other scripted stages are not ordinary corpse loot here. Sources: [Efficient Games](https://efficient.games) [Forever observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### Nexus Quest costs

If a held quest requires gold, silver or copper, Nexus Quest shows the exact amount the game currently asks for and what you are short, if anything. The value updates when your character's money changes. Nexus Quest never spends anything and does not infer a cost from quest text or reward data.

### Nexus Quest timers

When the game reports a running timer for a quest you hold, Nexus Quest shows the remaining time beside its title, without removing the XP label. The timer is also labeled in the row tooltip. It stops updating when the quest is complete, failed, no longer on screen, or Nexus Quest is hidden or disabled. An authored time window in the Level Guide is only advance notice, not a started timer or an estimate of time remaining.

### Nexus Quest acquisition steps

Held item objectives can give exact native search or preparation instructions: which of multiple tablets is in which ruin, which barrels to inspect, a collection stage that happens after defeating an enemy, or a different area than the quest giver. These notes distinguish the intended gathering action from ordinary creature loot. They do not add drop rates, automated actions, or coordinates. Sources: [Efficient Games](https://efficient.games) [Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

### Nexus Quest item search directions

Nexus Quest can show a separate **Field directions** line for exact unfinished b71346 objectives, such as the Raven Hill mausoleum, the correct regions for the Test of Skulls, Gustberry Lowlands and Dragonmaw Retreat. These are adapted from matched English quest instructions and same-build observed objective progress from [Efficient Games](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They are not recorded spawns, map pins, loot rates, or paths. The setup keeps existing target actions and sampled loot unchanged.

Nexus Quest adds exact **item-source landmarks** such as the Tower of Ilgalar (not the Tower of Azora hand-in), the cave west of Thendal Grove, and the three separate Hydra's Head locations. The directions belong to the matching held, unfinished item objective on Forever build 71346 and do not move any target, route, or map pin. Native quest directions and independently witnessed sources: [Efficient Games Forever 71346](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) (CC BY 4.0). No new drop rates are published.

Additional confirmed held objectives give the exact lake, cave, farmhouse, grove, or camp when only a bare item counter or generic pickup was shown. Others distinguish filling a water tube or sampling a defeated ooze from looting an ordinary drop. Existing creature and object choices remain intact. These directions use [Efficient Games' pinned Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); they do not add waypoints or claim odds.

Exact live item objectives can show the search area or access method from their own quest. These descriptions do not add coordinates, automatic routes, source NPCs, or drop rates. Authored directions adapt [Efficient Games](https://efficient.games) Forever English client observations ([pinned data](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).

Nexus Quest can show **Recorded material sources** for exact held cooking and ingredient objectives. Each observed creature, region, Forever build, and solo or party loot-window count is shown separately. Older observations are labeled. These are ordinary materials, not quest-only drops, per-kill chances, new targets, or routes. Adapted from the [pinned Efficient Games Forever captures](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest checks your bags for selected required supplies before displaying an unfinished outdoor object's next action. If the carried count cannot be read it keeps the original directions. A key or previously recovered quest material already in your bags can point straight to the next cage, grave, or rubbing; a positive count does not promise enough charges or items for every remaining objective. Existing item buttons remain the player's choice. Native quest/item/object identity and method adapt [Efficient Games' pinned Forever quest exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest keeps addon-supplied item buttons tied to the confirmed stage of the Valthalak chain. Gear and preparation hand-ins do not offer unrelated amulet-use buttons; a summoning brazier retires only once all its recorded encounter counters are complete. The final quest separates the summon from the amulet's use on the defeated boss. The client's own quest-item button remains unchanged. Stage facts adapt [Efficient Games' pinned Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

For matched held Forever quests, Nexus Quest gives collection directions for Gaffer Jacks, the two Winter Frontier Fishery quests, Robes of Arcana, the two Luminous Residue quests and the three Undercity ingredients in Unending Torment. These reference native quest directions, not guaranteed vendor stock, current fishing season, or drop rates. Existing vendor, loot-source, and supplied-item actions are unchanged. Directions adapt [Efficient Games’ pinned English Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can explain held class introduction letters, notes, scrolls, and sigils while you carry the matching item. It names the trainer and recorded landmark if WoW doesn't already name the recipient; checking the letter is a reading suggestion, not a new requirement. The note does not add a map point, activate an item, or alter a confirmed hand-in. Directions adapt [Efficient Games' pinned English Forever templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest source hovers can show **Other mode only** for an exact creature and unfinished quest item when no matching observation can be shown for your current solo or party context. The label keeps the original mode, build, item slots, and opened loot windows. It is comparison evidence, never a rate for your current party or a chance per kill. Unverified client builds or unknown party state do not show these samples. Existing source choices and same-mode priority stay unchanged.

Nexus Quest gives the recorded landmark for each of sixteen outdoor Midsummer flames when its exact native quest is already held. It also restores the Wyrmbog egg direction on supported Forever clients: The Brood of Onyxia is an outdoor quest in southern Dustwallow, not an Onyxia raid. These instructions do not create map pins, add combat or drop sources, or predict the holiday schedule. Adapted from [Efficient Games' pinned English Forever quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest shows the recorded manual action for selected unfinished field counters that otherwise show only a credit label. Examples include using the Beacon Torch in an Andorhal tower doorway, filling an explorer's map at Shaper's Terrace landmarks, and placing a Sentinel Owl at the appropriate Darnassus landmark. Exact faction versions of the Arathi Basin and Silithyst objectives show their own location or turn-in contact. These are non-clickable notes; their existing targeting, native counters and controls stay unchanged.

Sources: [Efficient Games Forever English quest exports, builds 71139/71309/71346 and recorded 71346 gossip](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Notes paraphrase the matching objective template and, for Ayessa and Elaadrin's recruitment, their exact observed gossip. No coordinates, loot odds or current event availability are inferred.
The orange world quest badge and unit hover include more exact active outdoor combat objectives seen on Forever build 71346, including Nightbane in Duskwood, the Mosshide near Dun Algaz, the Tarnished in Tirisfal, and targets in the Shen'dar Highlands. A native player-map change now retires the departed chart's badge and hover clues and shows existing clues as soon as the current chart is verified, without waiting for a quest update or adding a background scan. The hover keeps the native progress and adds the verified area clue where the quest names one. Recognizes only the matching live creature and unfinished native objective on a witnessed chart; no new route, automatic target, or drop estimate.

For this added cohort, exact English quest and creature identities plus same-chart corpse and death observations come from [Efficient Games' pinned Forever 71346 exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Area wording paraphrases the native quest text; observations do not establish loot odds.

World unit hover now labels verified next conversations and mount inspections for certain unfinished Forever b71346 quests, including the Elders, Bandarion Keep, Shen'dar Village, and faction capital contacts. The teal line appears for the specific live friendly creature in the observed outdoor chart, not on friendly nameplates or attackable targets. It disappears when you finish that objective. No automatic interaction, route or loot estimate. Uses [Efficient Games' current native quest export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346) and [exact current/older Forever creature sightings](https://github.com/JIVESCORP/eg-link-output-wowf/tree/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf), both [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

For selected active **Forever b71346** quests, Nexus Quest explains how to use a supplied tool to finish the exact pending objective. This includes wards, water samples, required reagents, and golem activation. Each instruction disappears when its objective completes; the note does not check bag possession, press the item, target enemies, or draw a route. The data adapts [Efficient Games’ pinned native quest export](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/quests.enUS.json), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest shows the exact recipient for selected single-item deliveries before the client marks the quest ready. Readable bag-only counts distinguish a carried item from one not in your bags; no inventory claim is made when that count is unavailable. Existing Ready to Turn In behavior, objectives, and tracking are unchanged. Recipient and item matches use [Efficient Games’ pinned native Forever b71346 exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest adds passive instructions for selected exact unfinished Forever b71346 scouting triggers and training criteria. It shows what to inspect or which ability the quest asks the player to use, with no coordinates, key presses, combat actions, PvP queue, or assumption that a seasonal quest is available. Source: [Efficient Games’ pin for the current exact English native quest templates](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/quests.enUS.json), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest names selected world objects listed for the exact unfinished quest item in **Forever b71346**. These notes use the matching native quest and world-object templates, not corpse assumptions, map pins, open counts, live object guarantees, or drop percentages. They disappear when the counter is satisfied or WoW marks the quest ready and do not change existing targeting or loot evidence. Source: [Efficient Games’ pinned Forever b71346 quest and object exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can show selected creature names that the Forever b71346 client lists for the exact unfinished quest item, including the owls for Wicked Wisdom and the Frostmane troll for Call of Earth. Listed sources are separate from recorded loot samples and do not confirm a spawn, chance, or new target. Existing creature portraits and controls remain unchanged. Data from [Efficient Games](https://efficient.games), [pinned Forever client exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can name observed dungeon sources for selected unfinished gear and material objectives (including Shadowcraft, Wildheart, Magister's and Elements pieces). These are recorded group-roll observations in the named encounter on Forever build 71346, not drop rates, guarantees, or new targets. Other verified sources and existing actions stay available. Data from [Efficient Games](https://efficient.games), [pinned Forever export](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); matched to the exact held quest objective.

Hover the text of an unfinished Nexus Quest item objective, or its first creature portrait, to see the same verified loot evidence for that named creature. The tooltip keeps the original build, solo or party context, and opened-loot counts and labels any other-mode evidence as a comparison. This adds no new loot samples, rates, targets, or routes.

Existing Nexus Quest creature portraits and their combat objective text now show the recorded combat area on hover when the current held objective and actor match verified Forever evidence. Named landmarks are shown when that exact record has one. The area describes where the objective was witnessed, not the player's position, a live spawn, or a new waypoint. It stays separate from loot observations, and no targeting action changes. Source: existing exact archived English quest, creature and chart data from [Efficient Games Forever](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest can show the recorded encounter setup beside an unfinished Forever objective. Summon, bait, trap and transformation steps describe the exact native quest instructions, not an automatically targeted creature, guaranteed drop, route, or proof that a required tool is already in the player's bags. Source: [Efficient Games Forever 1.60.1.71346 native quest records](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/quests.enUS.json), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Nexus Quest adds passive tool directions for exact held Forever 71346 objectives: where to fill the four Crown of the Earth phials, how to collect the Xavian, Cliffspring and Eldarath samples, and when to use tools for documented dungeon and raid steps. The native quest/item templates from [Efficient Games](https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/quests.enUS.json) (CC BY 4.0) drive these notes. They do not claim the tool is in your bags, create a target or waypoint, or change loot rates.

Nexus Quest's access clues identify what a documented key opens or where an unfinished objective's source is found, such as a particular shipwreck, chest, room or vault. They use the same exact Forever build and live quest/objective checks as encounter setup. A note does not pin a destination or claim a key is already carried or that a drop is guaranteed.

For an exact observed quest-loot creature, its live unit tooltip can also show the recorded sample: item slots and the separately counted opened loot windows for that one quest, item, creature, build and mode. This is not a drop percentage or per-kill odds. Turn off Nexus Quest's drop evidence setting to keep the orange marker and objective guidance without the sample line. These receipts reuse the pinned [Efficient Games Forever loot exports](https://github.com/JIVESCORP/eg-link-output-wowf/tree/4168be383450c5ffe20ee12fbcd751c2c7ba6c65/data/wowf), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); they do not broaden source or item eligibility.

The native Forever 71346 world quest marker and unit tooltip recognize additional directly observed creature sources for exact currently needed quest items in Durotar, Tirisfal, Arathi, Ashenvale, Zephras Isle and other verified outdoor charts. Includes the separate Prison Break In relics, The Damned's paws and wings, and observed Windsong and Al'Aketh sources. The new sources reuse the existing build/mode/quest/creature proof and receipt display; no new coordinates, automatic targeting, cross-mode or per-kill rate claims.

Source: [Efficient Games' newer December 9–12 Forever 71346 snapshots](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); exact matching quest/item observations scoped to the same creature and native chart.



Nexus Quest can show separate **Recorded Skinning sources** and **Recorded Mining sources** for an exact unfinished material objective. Hover to see the creature or ore deposit, the number of item slots, and the separately counted opened loot windows for that gathering method, Forever build, and solo or party mode. These ordinary-material observations do not count corpse loot or show a drop chance, required skill threshold, route or exclusive source. Sources: [Efficient Games Forever 71346 loot and trainer captures](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), CC BY 4.0.

For nine exact Forever 71346 quest recipes, Nexus Quest advances the existing tool instruction when all required items are verified in your bags. Bank items and unknown counts do not advance the step. This includes sealing a Felvine Shard, using the Skeleton Key Mold at Fire Plume Ridge, and the Heated Ancient Blade phase after Onyxia heats it. It doesn't claim the quest is Ready, predict a random crafting result, or use items for you. Source: [Efficient Games Forever quest and item evidence](https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346), CC BY 4.0.

### In-flight countdown (WoW Forever)

NQT shows one route timer on supported taxi flights, starting with community-measured Forever times when available and preferring measurements from your own completed journeys. Unmeasured journeys show elapsed time and learn only on a confirmed normal landing. No Classic-era estimates or sharing are used. The timer respects the Frequent Flier perk and keeps directions and known intermediate stops separate. The approved display adapters temporarily mask duplicate timers from InFlight, ForeverFlightTimer, and OnFlight; their trackers and settings remain unchanged. See ForeverTaxiMeasured.lua for the MIT dataset notice.

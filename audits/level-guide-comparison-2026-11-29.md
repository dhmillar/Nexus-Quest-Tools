# NQT Level Guide: comparison and verification plan

## What to borrow

| Reference | Useful idea | NQT implementation |
| --- | --- | --- |
| [RestedXP guide documentation](https://community.restedxp.com/custom-guides/) and [Forever changes](https://community.restedxp.com/forever-guides-update-major-update/) | Make the next action explicit, respond to objective progress, and distinguish optional content. Route order is curated for Forever, not just an XP sort. | Keep exploration and recommendations, but add a current-action workflow to the selected quest. No competitor guide content, auto-interaction, or borrowing a Classic route as if it were verified Forever data. |
| [Zygor's Classic catch-up](https://zygorguides.com/blog/new-smart-injection-system-quest-catchup-feature-for-classic/) | Resume on an existing character instead of requiring a fresh one; identify missing prerequisite quests. | Explain why a step is available, locked, or still unverified. Show the first confirmed useful prerequisite and never include locked work in today's XP totals. |
| [Adventure Guide Forever](https://github.com/cjber/adventure-guide-forever) | Closest same-client comparison: zone story chapters, level-aware suggestions and separate log cleanup. It can hand directions to Shortest Path Forever. | Build small Forever-native chapters and use NQT's own verified walking provider. Keep route missing separate from quest missing. |
| [Guidelime](https://github.com/max-ri/Guidelime) | Automatic progress for game-observable steps, manual confirmation for non-quest tasks, and custom packs. Its client support varies by guide pack. | A small typed internal step format. Display manual actions honestly; portable fixtures first, a public authoring format only later. |
| [Azeroth Pilot Reloaded](https://github.com/Azeroth-Pilot-Reloaded/azeroth-pilot-reloaded#readme) | Current-step view, upcoming order, optional parallel tasks, and reversible skip/reset. Not evidence of identical functionality on Forever. | A calm current-action panel, small upcoming queue and undo skip. Do not adopt automatic interactions or spending. |
| [WoW-Pro addon](https://www.wow-pro.com/addon/) | An ordered checklist progresses through accept, objective, and hand-in and points to the relevant target. | Keep the correct action next to the quest detail, update in place from local game evidence, and route only after an explicit click. |

## Existing foundation and observed gaps

NQT already groups zones and dungeons, filters the catalog, estimates experience, tracks a verified giver, and reads current game offers to separate today’s pickups from browse-only leads. That distinction is necessary: the game does not always supply an offer from a remote zone, and an empty server reply is not positive evidence that all catalog quests can be accepted.

The .496 guide treats ready/held quest rows as subject to the same level and XP filters as new leveling pickups. This can hide work already in the player's log and make the guide appear empty. The native quest-log fallback also fails to use the log row's completion bit when the dedicated readiness API is unavailable. And the main guide button, which points to a starter, is not a complete accept-to-objective-to-turn-in workflow.

## Delivery order

1. **Repair the current guide.** Preserve verified, held work and ready turn-ins, even when they yield no leveling XP. Show them separately from new pickups and leveling recommendations. Honor the In Quest Log toggle and check native-log completion safely. Test completion, failed quests, unavailable or protected game values, omission of old catalog-only starts, and updates while the window is open.
2. **Make the next action useful.** Display Accept, Work on Objective, or Turn In for the selected quest from actual state. A verified start can use the existing giver tracking. Held work needs the existing quest objective/turn-in resolver, not the original giver. If no exact resolvable location exists, keep the action text and say so; do not draw a direct guess. Preserve user waypoints.
3. **Build guided local batches.** Group a few confirmed tasks by zone/camp and prerequisite state. Include only positively verified prerequisites or actionable held work, preserve the selected guide and next step as quest events arrive, distinguish manually skipped from completed, and add dungeon and optional-detour labels rather than forcing them. Start with representative verified zones, then expand.
4. **Verify on every version.** Replay new and mid-zone characters, no current offers, completed Stranglethorn, no-XP hand-ins, alternate faction/class gates, stale offer snapshots, unknown rewards, and incorrect/missing route endpoints. Never advertise a supported leveling range, step count, or XP per hour that has not been measured.

No purchase, competitor guide download, or automation of quest interactions is required.

## Blueprint: browse, act, resume

**Browse.** Retain For You, Zones, and Dungeons. A recommendation card should show verified pickups, current held work, ready turn-ins, and optional leads as separate numbers. Show reset-free status on reload. The current **In Quest Log** checkbox stays default checked and hides held rows; when checked, say what is hidden rather than implying there is nothing left. In a later guided mode, apply this filter to discovery only, with active itinerary steps still visible in their own panel.

**Act.** The main action reads **Accept**, **Next objective**, or **Turn in**, based on authoritative quest-state evidence. Put the useful entity or place alongside it when known. Display live count or completion on each visible objective. Highlight a real waypoint on the existing inset/large map where supported. An already-active map pin or another quest's manual tracking stays in control. Never click an NPC, accept a quest, select a reward, spend gold, mount, fly, or switch map focus automatically.

**Resume.** Saved per character: selected journey, stable quest/step IDs, locally skipped steps, optional mode, and schema version. The game remains authoritative for actual completion. Re-evaluate on quest accept, turn-in, removal, meaningful objective update, level-up, and zone change using a coalesced refresh. If a goal becomes invalid, show the first actionable step with its reason. Preserve an existing selection until it is completed, abandoned, skipped, or explicitly changed. A reload resumes known progress; it does not mark an objective done from the player being nearby.

### Data contract

- Quest keys are native numeric IDs and objective keys include slot and typed identity (item, creature, object, or event). Evidence records include client/build, source, faction/class or explicit unknown; coordinates carry map and floor certainty. Store historical metadata separately from the current log and from inferred catalog eligibility.
- Step records use a small fixed vocabulary: accept, objective, turn-in, travel, and manual checkpoint. Each record declares prerequisite links, role (required or optional), and location confidence. Chapters refer to verified quest records; no paid or third-party steps, paths, prose, or art are copied.
- Player-facing states are **available now**, **in progress**, **ready to turn in**, **completed**, **needs prerequisite**, **optional**, **skipped**, and **not verified**. A failed quest is not ready. Unknown status must not become a pickup or contribute to an XP promise. Optional and skipped are never synonyms for completed.
- Prefer native active/turned-in/available observations, then build-matched verified facts. A confirmed native offer can override stale minimum-level metadata. Catalog-only remote entries remain browse leads. Do not infer starter from finisher or choose an arbitrary layer for stacked locations.
- No full scan on each player tick. Build immutable per-build catalog and reverse prerequisite indexes once; process changed quest IDs on events, cache observations by character/zone, and keep route solving out of the renderer. A missing walking route does not remove the valid quest action text.

### Journey selection and route scoring

First establish faction, level, class/race requirements and verified prerequisite edges. Prioritize actionable held objectives and turn-ins near the player, then confirmed available starts; put unfamiliar, group-only, and low-confidence candidates in separate buckets. Treatment of hard prerequisites is conservative: all required parents must be confirmed, alternatives must remain alternatives, and cycles or data gaps stop planning with an explanation. Do not turn an inferred order into a hard dependency.

Within a proven batch, favor same-camp or same-area work, usable starting points, and the sum of verified positive rewards. Prefer known walking distances only where available; distance unknown is not zero. Show category counts (kill, collect, mixed, other) only from reliable objective identity. Do not claim fastest route or XP/hour until there is an actual paired measurement. An explicit completionist mode can include grey tasks without scoring them as leveling XP. Required, optional and future dungeon steps must remain separate; default solo journeys must not quietly insert a dungeon.

### Parallel build and release gates

| Lane | Deliverable | Acceptance |
| --- | --- | --- |
| Reliability and navigation | Fix blank/incorrect guide state and make Track work on held objectives and turn-ins. | Actual guide window shows held grey quest with zero XP recommendation, advances to ready, removes turned-in quest, keeps manual pins, and never returns to the starter once held. |
| Prerequisite planning | Pure, bounded resolver returns the shortest supported chain or a reason it cannot proceed. | Existing character with partial completion, verified ALL/ANY chains, wrong faction, unknown parent, cycles, and dropped quest; no already-completed or unverified task recommended. |
| Forever content and evidence | Independently verified starter, mid-game, and later-band fixtures for both factions where possible; label uncovered areas. | For each first-run fixture: verified stage identities, level gates, native-log transitions, and a documented handling of absent XY or floor. Scope of real coverage published, not implied 1–60. |
| Guided workflow and QA | Separate browse versus active journey, resume, optional tasks, undo skip, dungeon opt-in and log-capacity handling. | State tests across reload and level-up; blocked state explains why; skip does not mark completion; switching zones, manual waypoint and another addon's vanilla UI do not fight the guide. |
| Release integration | No installation dependencies; prior route and guide behavior remains intact. | Baseline comparison plus staged client-equivalent fixtures on both renderers. Release notes distinguish offline tests and live reports, link to rollback, and list any known failures. |

Next integration point is the current-action guide: reliability and explicit tracking can ship without enabling experimental prerequisite queues. Turn pilot chapter or catch-up code on only after it passes its own evidence, UI, and route gates.

## First build status

Runtime: the reliability lane now has passing held/ready progression and Track fixtures. Track is opt-in by click and yields to an existing user pin or another tracked quest. It does not auto-advance game actions. Follow-up work remains: protected or unavailable game state, a new pilot itinerary, and stage-specific maps where an exact target is not yet guaranteed.

Planning only: the strict prerequisite prototype is in tools/guide-catchup-prototype.lua and deliberately excluded from the addon. It cannot treat any-of, historical chains, or missing quest evidence as strict prerequisites. The [guided batch contract](level-guide-guided-batch-contract.md) and its portable tests define the resume, optional, log-full, skip and pin-ownership rules. Neither prototype enables journeys or calls game APIs. The content evidence lane is validating pilot chapters before promotion.

Pilot evidence: [three Forever scenarios](level-guide-itinerary-evidence.md) across nine quest IDs and thirteen state cases now pass the independent data checker. These are pilot fixtures, not installed ready-to-play chapters.

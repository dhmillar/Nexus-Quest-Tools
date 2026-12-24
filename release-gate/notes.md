# Nexus Quest Tools 1.5.2326

## Level Guide: exploration and delivery instructions
- Wake Memories: on the current Forever build 71619, an exactly held, unfinished anchor visit in Redridge now shows the next action at Lake Everstill rather than incorrectly recommending a departure for Mount Hyjal. Carrying the scabbard is not completion of the visit; the exact native event and existing source-backed chart must agree. No new route or marker is claimed.
- Crate Expectations: the selected Browse detail restores the instruction to deliver the shipment to Kaylaena in Mount Hyjal before it expires. The carried crate alone does not satisfy the delivery objective.
- Strange Pylons: the selected Browse detail and local Current Work guide show the remaining pylon locations in Shen'dralas. As an exact native exploration event finishes, that instruction disappears, while the remaining events stay visible. No guessed coordinates or walking route.

## Quest Search: useful context without unreliable map claims
- Healthy Dragon Scale and A Lost Memento show their exact starter item and a concise source-authored clue in the Quest Search map pane on build 71619. The game text describes the scale shed by a plagued dragon hatchling and the necklace's Blackmaw owner; this is not a verified current drop location or present offer.
- Cap of the Scarlet Savant, Leggings of Arcana, and Breastplate of Bloodthirst now explicitly show the 50-gold crafting fee plus four material types and the recipient named by the quest text, Malyfous Darkhammer. The current offer remains unverified, and the giver pin stays disabled. These notes are passive catalogue requirements only, not new plan entries or a claim that the character can accept them.
- The notes appear only for matching current source definitions and selected unheld rows with the expected history/ownership evidence. Stale, hidden, completed, contradictory, or unsupported records retain the existing behavior. Older builds retain their separate verified source guidance.

## Verification
- 849 offline assertions: 229 actual Guide and selected Browse details/identity checks; 275 actual Quest Search UI, visibility, current source and legacy parity checks; 345 packaged routing assertions. Separately corroborated eight quest templates across both 71542 and 71619 publisher snapshots (16 source rows).
- All 136 Lua 5.1 modules parsed; deterministic 161-file archive and reversible four-file patch. No actual game client or SavedVariables access; no new route, XP, or credit authority.

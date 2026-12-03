# Lonebrow's Journal: distinguish the starter from the supplied objective item

The native 71139 quest packet for #1100 lists #5790 as both the provided item and objective. Current item catalogs separately identify #5791, Henrig Lonebrow's Journal, as the quest starter. Because a static quest row alone cannot distinguish the two, Journey and the starter alert require fresh bag metadata for #5791: quest #1100, a quest item, and not active. The quest must be explicitly unheld, incomplete and available. The #5790 objective still belongs to #1100 and does not trigger an item-start alert. Unknown metadata or a mismatched item does not authorize a pickup prompt.

This does not add a pickup coordinate or change the verified Falfindel turn-in. Journey and the secure starter alert were independently reproduced and checked with inactive, active, disabled, unknown and contradictory native status, preserving the legacy paths for other quests.

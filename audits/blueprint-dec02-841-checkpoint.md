# NQT 1.5.841 blueprint checkpoint

Scope: WoW Forever 1.60.1.71139. Baseline: verified public NQT 1.5.840.

- Verified route geometry could disappear on both maps when the client inverse reported the requested chart but returned unreadable coordinates. Existing guarded forward samples now cover this failure only, without adding route geometry. Covered: nil, throwing, restricted, non-finite results, and the existing 650-yard rejection. Twenty surveyed routes plus eight cliff and one unavailable-endpoint controls rechecked. See [route report](route-chart-unreadable-inverse-841.md).
- Level Guide Browse and Journey now release their own internal pickup route for an explicit session disable of that exact quest. The actual Aerie Peak Fledgling Rescue record reproduced the issue. User waypoints and unrelated invalidations remain intact.
- Quest affordance baseline: 5,600 quest records. A synthetic catalog pass found 890 portraits among 1,021 monster-credit pairs and 1,507 portraits among 4,449 item pairs. These denominators include scripted, interaction-only and non-drop objectives; this is not a missing-mob count. A separate pass over 277 native labeled monster-credit rows found 121 supported macro targets, 115 with portraits, 75 recognized interactions and 81 unclassified. No source, XP, or percentage was inferred.
- Remaining targeted evidence checks: the current Forever cache confirms seven named monster-credit pairs without portraits, but multiple pairs are interaction/capture credit. Next: distinguish false combat actions from legitimate targets, then link only native actor IDs and corroborated display evidence. Continue surveying indoor floor and cross-chart endcaps before adding routes. No full coverage claim.

Source: Efficient Games [Forever player-cache archive](https://github.com/JIVESCORP/eg-link-output-wowf/tree/7ade9ee34008a898c5ae9eba388e0b2017b6fcf8/data/wowf/1.60.1.71139), CC BY 4.0. No client automation or imported third-party addon route data.

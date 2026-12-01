# Riverglades: Foreman's Plight (#95943), WoW Forever build 71139

The new route uses two exact signed same-chart trails: Ironbrow to Foreman's Crate, and Foreman's Crate to the quest's distinct ready turn-in. It does not cover arbitrary origins or claim live-client validation.

| Controlled route | Previous | Candidate |
| --- | ---: | ---: |
| Native pins from Ironbrow to crate and back | 5,436.31 yd | 1,426.66 yd |
| Active quest, no native POI | No line | 1,426.66 yd |
| Ready quest, crate to verified Bertrand hand-in | No verified full standalone route | 1,421.92 yd |

The pickup trail uses 684 reciprocal dry WALK edges with 2.328 yd minimum headroom and no step over 1.142 yd. The separate return trail uses 682 edges with 3.204 yd minimum headroom and no step over 0.965 yd. Native cells use layer, reciprocal direction, clearance and grade checks; endpoints and in-route rejoin points are tightly scoped to the verified client build and observed height. Cached lengths come from the package replay, not a live character walk.

Acceptance: true Quest Log selection, both map renderers, both pin directions, same-route rejoin at three tested start points, and 32 wrong-build, wrong-floor, wrong-faction, location and interior controls. Felwood #6162 and the Riverglades #95156 island egress are separate open gaps.

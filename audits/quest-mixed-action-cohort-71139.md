# WoW: Forever 71139 mixed quest actions and real combat

Baseline: exact NQT 1.5.641 f0d7bf893814fa9dfda357c2cf2a1ee86a87a6d1. This patch is independent of the first 13-action cohort and has no overlaps in quest ID. Source: [build 71139 cached native quest objectives and instructions](https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json), CC BY 4.0, SHA-256 A32F4CD30311C9E32223A84228C87FCB017042E251ABEA866DD7BC524C00AE47. Additional witnessed 71139 item-use SHA-256 11C94EE0CDA8DD4B1B5D62C6D0D0227CF452A94369E4957493CE1F416C1D550E: #93404 two uses of item #258296/spell #1265776 advanced counter 2, #96018 two uses of item #271882/spell #1289727 advanced counters 2 and 3. These records prove actions, not drop percentages or model IDs.

| Quest | Exact objective/credit IDs | Evidence |
| --- | --- | --- |
| The Ritual #81885 | 448972/221838 | Start ritual via dialogue with Gregory, not by attacking a credit. |
| Send Me On Me Way #84414 | 452570/229037 | Observe Orthas' departure. Preserve separate item. |
| Your Final Reward #89053 | 459589/239831 | Observe what Saria shows you. |
| Area Denial Skunks #92015 | 463938/249845 | Repel six; instructions specifically prohibit killing. |
| Siegecraft #92328 | 464410/251340, 475063/267917 | Connect cables and adjust gears. Exact 251340 label is Stalker, not a cause to expose a kill macro. |
| Among the Faithful #92528 | 464975/252078 | Investigate the cult's intentions in the village. |
| The Turncoat #92643 | 466639/255013 | Discover the secluded house. The independent talk record remains untouched, and UNUSED #94559 is not inferred. |
| Catching Wind #92840 | 465667/253306 | Apply Index Esoteria to windstone formations six times. |
| Rot and Regret #93404 | 466929/255638 | Apply collected water to Woodwyrd; two matching observed uses, separate item acquisition retained. |
| The Secret Prison #95262 | 470213/264861 | Learn Varian's fate; keep Blazeroar objective #470212. |
| The Honor of the Kor'kron #95454 | 472990/264861 | Read the note; keep Blazeroar objective #472986. |
| Powering the Pylons #96018 | 471842/263435, 471843/263436 | Apply the Empowered Mana Sieve to repair pylons. Both item rows retained; no model for credit. |
| Gatehouse Goods #97222 | 475500/268571 | Deliver shipment outside door. |
| Unending Torment #97292 | 475750/272513 | Apply Hissing Serum; separate item retained. |
| Hillsbrad's Hoard #98059 | 476843/270424 | Place request on bookkeeping table. |
| Brewer's Trade #98071 | 476846/270426 | Deliver wine; keep separate hops collection. |

Full Lua replay of 261 exact build-pinned labeled monster-shaped counters, standalone from .641: genuine macro/portrait outcomes preserve all except the false Siegecraft Stalker (122→121 named, 116→115 portraits), scripted 17→35, unresolved 54→37, interaction NPCs 67 and one stage-action choice unchanged. 5,600 bundled quests, 1,021 nominal monster pairs, and 4,449 distinct item pairs checked; nominal removes only the false Stalker name/model, while collection names and portraits remain 1,508 and 1,494. Distinct from the first 13-action cohort. No new portrait or drop percentage was assigned.

Fail-first via actual Rank Quest HUD frame: exact stock .641 draws a false Stalker hitbox during Siegecraft, reproducing with the existing real frame harness and exact 71139 counter. Candidate removes that hitbox and art without suppressing native 0/1 and 1/1 captions. Full Rank Quest fixture passes, including the two clickable legitimate Blazeroar targets. New mixed-actions guide fixture verifies 18 distinct authorized counters, no assumed combat cost, unaffected separate item rows, locale and protected/mismatched identities, trusted completion/partial live progress, and legitimate fight preserved. Preserve the unfinished ambiguous cases #95108 (cauldrons), #95602 (circles) and #98386 (eggs) until object versus target semantics are known; the use of "destroy" alone is insufficient. No live WoW, deploy, release, or routing changes in this lane.

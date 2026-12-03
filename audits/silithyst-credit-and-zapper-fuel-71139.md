# Exact client-cache corrections for Silithus and Sunken Temple
Efficient Games (CC BY 4.0), English quest-cache output for WoW Forever 1.60.1.71139. Use exact quest/objective IDs rather than the client counter's broad type. Current live data and progress always take precedence.

| Quest | Build 71139 evidence | Runtime treatment |
|---|---|---|
| Scouring the Desert (Alliance) #9419 | Objective #381845 records #17090 for “Return Silithyst.” Client instructions describe delivery to an extractor then Marshal Bluewall. | Action goal, not a mob to kill, target or price as combat effort. |
| Scouring the Desert (Horde) #9422 | Objective #381953 records #18199 for “Deliver Silithyst.” Client instructions describe delivery to an extractor then General Kirika. | Same, independently scoped. |
| Zapper Fuel #4146 | Objective #383373 is Unloaded Zapper #11319, supplied at start. #383374 records five Atal'ai Haze #11318, explicitly collected inside Sunken Temple. Larion is the recipient. | Cold held-quest guide explains both steps without enabling a map pin. Native pending progress and readiness win. |

Exact .847 source is red for old cold states and the staged runtime is green through the guide/detail and target selection APIs. No added route geometry, assumed floor, dropped-item probability, new XP claim, or map write.

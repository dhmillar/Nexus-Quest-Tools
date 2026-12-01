# High Stakes (#96009), Riverglades Alliance: exact route evidence
## Source identifiers
- Efficient Games wowf 1.60.1.71139, CC BY 4.0 NPC snapshot SHA256 8B5D32ABBE6986A4E63E21D17AD6A180B018092993CE72750BB1F2F94EBE2103, records npcs["260070"].offers["96009"] and positions on UI map 2548. Source nqt-eg-coverage-262/1.60.1.71139-npcs.json.
- Efficient Games wowf 1.60.1.71139, CC BY 4.0 objectives SHA256 2FD6EA43823D3430D6988753A9BE6559AF47794D119D8B07C4BB2D8056491AB1, record quests["96009"]["1"].positions. Source nqt-eg-coverage-262/1.60.1.71139-objectives.json.
- Recorded NPC approach (-9075.3,-4962.2), chart 63.31%,80.68%. The 71139 Efficient Games snapshot records offer only, not completed hand-in; independently corroborated end identity (Bertrand Ironbrow, NPC 260070): https://www.wowhead.com/forever/quest=96009/high-stakes and https://www.foreverdb.app/en/forever/quests/96009/high-stakes. The official 71139 dry data covers the exact packaged NPC point, within 0.02yd of the observation.
- Two recorded objective 1 sites for Wood Bundle 271877: (-8562,-3896.6), (-8579.1,-3780.6). No assertion of extra sites or a full turn-in cohort.
## Replay
- Corrected .661 archive SHA256 508859021292F61BFC697A302B72C57408EA66AE067C30A1F6C8FD45F8A758C8 from release-661-pin-scope-qualified.
- Run diag.cjs against next.tsv, then verify.cjs against the local official 71139 raw tiles. verification.json stores measurements and tile fingerprints. 539/597 reciprocal WALK edges, both diagonal flanks, minimum 4.849yd clearance, maximum 1.293yd step, single-layer endcaps. emit.cjs produces only two quest-only survey rows, no duplicate for the rounded anchor.
- test-riverglades-high-stakes.lua uses actual Quests/Walking/Route/WorldRoute modules and exact sites. Baseline no route in both directions; candidate paints 1360.14 and 1514.21 yards to objectives and back, including standalone turn-in. 36 unknown/wrong faction/build/floor/indoor/instance and four manual native pin controls unchanged.
- This delta is NQTDB.lua plus the named test, and does not re-land the native-pin generic fallback fix.

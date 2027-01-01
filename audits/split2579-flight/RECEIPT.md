# Independent flight split validation — NQT .2579

No actual WoW client, game process, Windows filesystem, real SavedVariables or production inspected. No source stage or release changed. Full native adapter runs actual source from nqt-split2578-architecture/source.

Actual split runtime FlightCountdown.lua is byte-identical to installed .2578 ee6a862900e134d6fe9cca2b82aa2d00c7cc425bf089f98ac61ed99f8656af59. Moved ForeverTaxiMeasured.lua hash 0f09824aa6be118c25ef7d67aff86e72d38ced42a4d6a31f7da7e6e634b59559 unchanged. Exact bridge dc5996f889fc0b2919bac5aed35e1d7bf01ed93d41ef28fae620b7c1c59ab0a1, TerrainLoader c4c626b1e08c54155cadaa2f4c4acd7541d15441e331164bcf976a1ea3d7fb47, DatabaseReady db1d093aa9f98a133ee22c916fd83692cbb9f58ebc62ff1dbc48cac5ef6591f8. All eight bridge/loader/TOC/flight/source hashes recorded in gate.log and verified unchanged before/final. There were no runtime changes after initial primary green. A future change to the loader or these sources requires reset.

**Actual native split lifecycle.** The adapter reads every Lua member in the real NQT_Database.toc, in manifest order, under its own addon table; marks native dependency completed; invokes actual NamespaceBridge while Core is natively loading; verifies canonical atlas and seed function identity, moved raw Database fields absent, one-shot global consumed, and opens real TerrainLoader/FlightCountdown. Whole DB is loaded anew for every booking in 284-case matrix. Every flight explicitly calls real EnsureTerrainLoaded while ordinary UnitOnTaxi=true, InCombatLockdown=false and IsInInstance=false; all cold calls refused and native C_AddOns.LoadAddOn remains untouched through boarding, ticks, reload and landing. Separate warm case genuinely loads all native NQT_Terrain.toc through the loader once on ordinary ground, and subsequent taxi still works without redundant load.

Initial primary: Camp Mojache to Orgrimmar actual known itinerary 42>22>23 countdown ~7:56. Five additional distinct attack families (19 more focused cases) passed after exact initial digest:
1. Native nil/zero/opaque redundant ordinals and actual 10-second countdown advance ~7:46.
2. Late no-hover partial native disclosure with separate signature, and positive route/chart/label contradictions refusing wrong timing or writes.
3. Serialized synthetic saved endpoint/exact replay on new Core/Database namespaces; exact↔cold, competing measured paths refusal, and immutable supplied seed priority even against erroneous prior 80-second sample.
4. Early landing and incomplete reload cannot record; reverse and other faction cannot inherit sample; known speed switch normalizes legitimate learned sample to ~1:07.
5. Prior actual Terrain loaded on ground versus taxi refusal/cold invariants and early partial route no write.

All original 263 workbook rows matched exact source (251 known/12 TBD). All 284 complete public modern selected endpoint bookings passed using the full real Database manifest per case: 256 directed known rows no writes, 28 directed TBD/alias receipts record completed flights only. Native split flight gate overall exit zero and 304 actual public fixture invocations (20 focused +284 matrix). The measured flight timer module is unchanged; tests show split integration does not change its source-backed behavior. No live client claim.

Separate independent legacy adapter executed original two older public native fixture files with actual split manifest and bridge (16 scenarios; exit zero). Classic no-global booking hook, cold/partial/ambiguous chart, opaque/conflicting routes, alternative itinerary, unknown complete replay, no-hover unknown, late native hover/copied pin, provider replacement, reload and wrong owner. Native Terrain never requested. Total flight integration runs = 320. Raw outputs gate.log and legacy-gate.log.

Commands:
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-split-flight-validation/test-flight-native-split.py nqt-split2578-architecture/source nqt-timer-live2567-candidate/wow_forever_flight_paths.xlsx
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-split-flight-validation/test-legacy-flight-split.py nqt-split2578-architecture/source nqt-release2572/source/tests

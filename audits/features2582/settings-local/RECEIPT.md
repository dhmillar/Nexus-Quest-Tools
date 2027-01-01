# Main Nexus Quest Tools settings search

Candidate over official .2581 nqt-release2581-final/source. Only Options.lua, new SettingsSearch.lua and one TOC line. Existing public /nqt settings entrypoint used in Lua5.1 offline widget adapter; no PC/client, SavedVariables, pay/publish or source changes outside isolated candidate.

Top-right search directly left of X in the main settings shell (not in LevelGuide). Static index is registered from actual constructed checkbox/button/slider/edit labels, help, settings keys and actual parent category/class. No runtime enumeration, OnUpdate, gameplay calls or programmatic control activation. Case-insensitive token search ranks exact labels above help/category matches. Results show breadcrumb and hover full help. Mouse, Enter, UP/DOWN and wheel select; jump performs existing category/subpage navigation, scrolls the rail and actual target into view and gives a noninteractive gold outline. Query, manual navigation, empty/Escape and close clear appropriate result/highlight state; resize keeps highlighted target visible. Conditional absent Shaman/flight controls explicitly indicated unavailable (cannot jump). Other class pages remain available as existing UI permits.

Exact baseline RED: frozen .2581 actual Options.InitOptions and public /nqt launch had no search control. Final candidate GREEN: 35 public Options cases, six complete inventory matrices at 1920x1080, 1366x768 at minimum 806x340, and 1280x720, conditional Shaman present/absent. All actual interactive descendants of settings pages covered: 125 base controls plus explicit unavailable Shaman; 126 with Shaman controls physically present. Flight-disabled fixture confirms explicit unavailable entry. No rail navigation or scroll controls indexed as settings. Search matched and revealed 11 actual representative settings spanning all relevant categories and nested Druid/Hunter/Smart Buff, including DPS preference, XP bar sizing, Gatherer overlays, Nexus sharing, rank updater and Finder. No setting mutation or action invocations from search. Selected actual manual control still operates normally (used Replace XP Bar and XP width slider). 

Fresh adversarial passes after initial green: wheel and Enter never select an offscreen result, repeated Preview/Move labels retain exact target/section, conditional module missing, disabled master preserved, resizing preserves and re-reveals selected target. Minimum-height selected rail tab itself also scrolls into view. No native-client behavior claim. 

Innervate separate candidate checked by clean three-way merge (diff3 -m this Options.lua, base Options.lua, nqt-innervate2582/NQT/Options.lua); temporary merged exact SHA 209ca0a6f5223838141594486ebd0aeb7aebda256a5a65b7e93b83b8be228c10. Actual min-view test located both Innervate buttons in Classes/Druid and never invoked macro/menu actions. 127/127 actual controls plus one unavailable Shaman on merged non-Shaman fixture. No source overwrite of separate Innervate candidate.

V3 red/green corrections from independent reviewer: card section breadcrumbs distinguish repeated Preview/Move and +/- Size entries and actual section headers become search terms; stale tooltip hidden only if owned by recycled row; neutral static Smart Buff aspect / Weapon stone labels never advertise wrong current Beast/Firestone values; stale mouse-down selection canceled if pooled row changes before release. Conditional unavailable entry carries corresponding signed actual card section breadcrumb. No new UI scans; bounded five-row pool.

Five additional distinct post-V3 families all green: 41 actual group-header jumps (5 XP, 5 dispel, 7 pet, 6 ammo, 3 role, 8 marker, 7 tracking); stale pooled pointer press cancellation and fresh click recovery; dynamic Beast→Hawk and Firestone→Off while stable neutral labels; preserve unrelated tooltip while clearing owned stale tooltip; conditional unavailable sections and no navigation. Independently reviewed public exact candidate all-control sweep125/125 + 10/10 cases including 200 repeated searches without new frames/hierarchy scans. Source-specific reviewer receipt separate.

Measured mock rectangle diagnostic: settings-search-diagnostic.png (approximate fonts/art, explicitly not actual WoW screenshot). Shows shared UI and actual recorded search/result/highlight geometry. Measured TSV and renderer included.

Reproduce:
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-settings-search-candidate/tests/run.py
python nqt-settings-search-candidate/audits/render-measured.py

## SHA256
aed57fcb5df73eaee8bddbf3c82abce18aa4f4a4086ea217e7abdda5f399e5ab  nqt-settings-search-candidate/NQT/NQT.toc
35124a2e136181b14b6339933262e311f8deeb715e19ce68b93db98819636a4d  nqt-settings-search-candidate/NQT/Options.lua
79a270b95bfbe591ee015d3f2b1b801760286bed93c83312f1d8e334a06fffb6  nqt-settings-search-candidate/NQT/SettingsSearch.lua
694b242f484811f26e2cdb531549bf60810b3e00e0f8a7ddec14987dd72d1e7a  nqt-settings-search-candidate/Options.search.patch
e1b83c973bd85dee06283e428d5f610bda726d58e230f17a70bc75ede0549daa  nqt-settings-search-candidate/TOC.search.patch
6ab390c77505f5b60b5b7515997b8ff70c6d6abe24c31aebf484691e5be42415  nqt-settings-search-candidate/tests/public-options.lua
cd8eea614cf2ef02f801d21339d014c56902f4e372f693c79dc1984746343044  nqt-settings-search-candidate/tests/run.py
b91221855e971f1931db50b8eba0d83413706bb1add1fa4c1a91ab4b983f25e8  nqt-settings-search-candidate/audits/baseline-red.log
b9cc0d12b569e4ffaed80954f48057138d0f6dc1e47a2b7c4044716de6e45341  nqt-settings-search-candidate/audits/final-green.log
f0660df057363eff526574c667b473c0f44eb1c798c07676cb1ea70f63400c25  nqt-settings-search-candidate/audits/measured-search.tsv
95a7544e69acd893322be7444d260c20ac3bec4c4150f299334d51bb02f454d1  nqt-settings-search-candidate/audits/render-measured.py
91751ed0a722e4b0772e01bc1ae15550af9212df3833b907b991522656146b40  nqt-settings-search-candidate/audits/settings-search-diagnostic.png

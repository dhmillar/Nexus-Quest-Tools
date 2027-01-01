# Independent Escort / Scripted Event warning V3 gate

Final candidate nqt-escort2581-v3/NQT/EscortConfirm.lua exact SHA f1c5989fd3ec69ce8e40f07f837f483edd9f5582d8d11bc984263098be0f84d4. Frozen .2581 data and Core/NexusSharedQuests. Offline Lua5.1 with mock public native events; no PC, WoW, live SavedVariables, publication or install.

User concrete source: Riverglades #96067 Rock 'em and Sock 'em, exact party-start flag and authored Help Sleebo test his creation. Solo/group offer, accepted, invitation, ordinary #96063 Gaseous Gold negative, source-signed escort #96811 and #648 verified. Warnings advisory only for new lanes; existing explicit manual group Yes/No retained. Native group invitation left untouched.

Independently reproduced:
- #92947 Making Our Move exact native event row Report to Hyusaa is ordinary kill+report; previous generic event misclassified it.
- #96607 The Great Outdoors exact two ordinary native event rows sit campfire/gain Boosted Rest, not a scripted combat start.
- #95508 Unwelcome Guests exact authored survival encounter offer was missed. Final exact ordinary live objective + known ID and current 71619 yields Encounter quest; acceptance does not assert event started; text/ID/build mismatch not accepted.
All three red cases now green, with original eight independent cases green on V3.

Five fresh independent post-repair families passed: foreign modified native handler preserved through refresh/disable, exact Walton offer-only/identity mismatch chain, explicit native instance-group invite readiness vs unresolved membership and known ordinary negative, opaque native objective inaccessible then ordinary escort row recovers once (no finished/opaque false notice), known invite opaque sender/title/ID and canaccessvalue restrictions blocked then ordinary warning. Existing protected/full-log native invitation not inspected or modified, duplicate details/acceptance/invites suppressed, reaccept fresh event allowed, stale manual dialog consent retired on roster/new offer.

Additional integration actual Core + NexusSharedQuests + exact EscortConfirm, source qids: authorized existing ordinary Nexus share #96063 accepted exactly once; #96067 scripted, #96811 escort, #95508 encounter, and actual native QUEST_ACCEPT_CONFIRM each zero native acceptance attempts. No secure/protected bypass or new autoaccept.

44 total cases: 26 exact final developer +13 independent +5 actual Nexus integration. No claim of live notification behavior. Positive already-existing source fixtures or ordinary native adapter records only; unknown uncataloged native invite generic readiness is never called scripted automatically.

Reproduce:
PYTHONPATH=/tmp/nqt-flight-runtime python nqt-escort-independent/run.py nqt-escort2581-v3 nqt-release2581-merged/source

## SHA256
f1c5989fd3ec69ce8e40f07f837f483edd9f5582d8d11bc984263098be0f84d4  nqt-escort2581-v3/NQT/EscortConfirm.lua
dcee556fb396c71b9b1dd1237154506a47c59fc6513ccb7c3039728df5142f33  nqt-escort2581-v3/tests/lifecycle.lua
d6f0987b28cf2a07dff9b069870930b8792a096d3aa36c708ac460a2e18347fd  nqt-release2581-merged/source/NQT/Core.lua
210744cf029449689491f85c7cc79bb96a38d3dbcdd5cdb6914cda9d8638602f  nqt-release2581-merged/source/NQT/NexusSharedQuests.lua
e6aaa8c2bd377ac778d51eca98706547f755406c4c11005f67b687fad39d6553  nqt-release2581-merged/source/NQT_Database/EscortOfferData.lua
575233a9a48ba3f6ee1af14ef2656e8b4e5ae5d44c905523a8739dd6900ad5a6  nqt-release2581-merged/source/NQT_Database/LevelGuideData.lua
2e1ebd99aa687ea39c99152fdfc98917b0093d2af941cffa0d41d7b330e93189  nqt-release2581-merged/source/NQT_Database/LevelGuideObjectiveText.lua
1fe394cb5a4492f8aa111da23f3645dec54538fde65bd9ec5cabc3c512268ee2  nqt-escort-independent/run.py
766f64c6dce86def3193613f2588c5d3264810c5db71bdb90e6702730fdbe9d3  nqt-escort-independent/independent.lua
6548f40fccd38719a94dab705bbf796cab599f838ba3e3ec8803e1c20468c53a  nqt-escort-independent/nexus-integration.lua
4598257d9841e4e9705bbeac48b2b1d111b20dc7a79e63298a37e25aa0e194da  nqt-escort-independent/final-green.log

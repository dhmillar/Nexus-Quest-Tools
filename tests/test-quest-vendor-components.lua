local AT={}
function GetLocale()return "enUS" end
local faction,held,ready="Horde",true,false
function UnitFactionGroup()return faction end
local inv={[278078]=0,[278079]=0,[278080]=0,[278081]=0,[278083]=0}
C_Item={GetItemCount=function(item)return inv[item] end}
local q=97485
local obj={type="item",finished=false,objectiveID=476015,itemID=278078,text="0/1 Incense created"}
local live={obj}
C_QuestLog={
  IsOnQuest=function(id)return id==q and held end,
  GetQuestObjectives=function(id)if id==q then return live end end,
  ReadyForTurnIn=function()return ready end,
  GetNumQuestLogEntries=function()return 1 end,
  GetInfo=function()return {isHeader=false,questID=q}end,
}
for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local name,npc=AT.GetQuestObjectiveVendor(q,278079)
assert(name=="Nida Winterhoof" and npc==3014)
assert(not AT.GetQuestObjectiveVendor(q,278078),"finished product is not sold")
assert(#AT.GetMissingQuestVendorComponents(q)==4)
assert(AT.GetQuestObjectiveVendor(q,278080)=="Nata Dawnstrider")
assert(AT.GetQuestObjectiveVendor(q,278081)=="Mahu")
assert(AT.GetQuestObjectiveVendor(q,278083)=="Naal Mistrunner")
local needed=AT.GetNeededQuestVendorItems({[278079]=true,[278080]=true,[278081]=true,[278083]=true},3014,"Nida Winterhoof")
assert(needed[278079] and not needed[278080] and not needed[278081] and not needed[278083],"this seller's missing ingredient only")
inv[278079]=1;assert(#AT.GetMissingQuestVendorComponents(q)==3 and not AT.GetQuestObjectiveVendor(q,278079))
needed=AT.GetNeededQuestVendorItems({[278079]=true},3014,"Nida Winterhoof")
assert(not next(needed),"owned item not highlighted")
inv[278078]=1;assert(not AT.GetMissingQuestVendorComponents(q),"crafted but native hasn't refreshed")
inv[278078]=0;obj.finished=true;assert(not AT.GetMissingQuestVendorComponents(q),"spent incense must not repopulate shopping list")
obj.finished=false;obj.objectiveID=476016
assert(not AT.GetMissingQuestVendorComponents(q),"contradictory live objective ID")
obj.objectiveID=476015;obj.itemID=278080
assert(not AT.GetMissingQuestVendorComponents(q),"contradictory live item ID")
obj.itemID=nil;obj.objectiveID=nil
assert(#AT.GetMissingQuestVendorComponents(q)==3,"literal cold text with known held quest works")
live={obj,obj};assert(not AT.GetMissingQuestVendorComponents(q));live={obj}
obj.type="monster";assert(not AT.GetMissingQuestVendorComponents(q));obj.type="item"
inv[278078]=nil;assert(not AT.GetMissingQuestVendorComponents(q),"don't show when possession is unknown")
inv[278078]=0;held=false;assert(not AT.GetMissingQuestVendorComponents(q));held=true;ready=true
assert(not AT.GetMissingQuestVendorComponents(q));ready=false
faction="Alliance";assert(not AT.GetMissingQuestVendorComponents(q))
print("PASS actual quest 97485 NPCs and merchant stock highlights only include missing precursors before incense is created")


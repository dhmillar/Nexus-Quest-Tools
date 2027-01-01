AT.db.gathererQuestObjects=true
kind="quest";quest=true
local readCount=0
local function stable(value)
 C_QuestLog={UnitIsRelatedToActiveQuest=function()readCount=readCount+1;return value end}
end
local function replaceProvider()
 C_QuestLog={UnitIsRelatedToActiveQuest=function()
  readCount=readCount+1;stable(false);return true
 end}
end
local function replaceMember()
 C_QuestLog={UnitIsRelatedToActiveQuest=function()
  readCount=readCount+1;C_QuestLog.UnitIsRelatedToActiveQuest=function()readCount=readCount+1;return false end;return true
 end}
end
local function recover(w)
 stable(true);wait(w,3);seen()
 stable(false);wait(w,3);blank()
end
if scenario=="direct-quest-provider-replaced-while-positive" then
 replaceProvider();local w=init();blank();recover(w)
elseif scenario=="direct-quest-member-replaced-while-positive" then
 replaceMember();local w=init();blank();recover(w)
elseif scenario=="borrowed-quest-provider-replaced-while-positive" then
 aliasUnknown=true;censusReady=false;replaceProvider();local w=init();blank();recover(w)
elseif scenario=="fallback-quest-member-replaced-while-positive" then
 fallback();local w=init();blank();replaceMember()
 event(w,"NAME_PLATE_UNIT_ADDED",token);blank();recover(w)
elseif scenario=="quest-off-never-queries-native-provider" then
 AT.db.gathererQuestObjects=false;stable(true);local w=init();blank();wait(w,10);blank();assert(readCount==0)
 AT.db.gathererQuestObjects=true;AT.RefreshGatherer();seen();assert(readCount>0)
 AT.db.gathererQuestObjects=false;AT.RefreshGatherer();blank()
elseif scenario=="quest-positive-opaque-unavailable-recovery" then
 stable(true);local w=init();seen()
 stable(opaque);wait(w,3);blank()
 C_QuestLog={};wait(w,3);blank()
 stable(true);wait(w,3);seen()
elseif scenario=="quest-replaced-getter-herb-profession-priority" then
 kind="herb";replaceProvider();local w=init();seen();wait(w,10);assert(readCount==0)
 kind="ore";herb=true;ore=false;event(w,"SPELLS_CHANGED");wait(w,3);blank();assert(readCount==0)
 ore=true;event(w,"SPELLS_CHANGED");wait(w,3);seen();assert(readCount==0)
elseif scenario=="quest-ordinary-native-loot-fallback" then
 kind="loot";AT.db.gathererLootables=true;replaceProvider();local w=init();seen()
 AT.db.gathererLootables=false;AT.RefreshGatherer();blank()
 stable(true);wait(w,3);seen()
elseif scenario=="quest-stationary-native-reads-parity" then
 stable(true);local w=init();local root=exact("arrow",112,-48)
 local n=readCount;local p,g,c=reads.plate,reads.object,reads.cursor
 for i=1,100 do tick(w,1);assert(marker()==root);seen() end
 assert(readCount-n==100,"quest relation read count changed")
 print("QUEST STATIONARY",readCount-n,reads.plate-p,reads.object-g,reads.cursor-c,texCount)
else error("unknown independent selection V4 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V4",scenario,readCount)

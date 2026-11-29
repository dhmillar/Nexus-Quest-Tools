local faction,race,class="Alliance",4,3
local open=false
local M=1444
function UnitFactionGroup()return faction end
function UnitRace()return "Night Elf","NightElf",race end
function UnitClass()return "Hunter","HUNTER",class end
function UnitLevel()return 49 end
function UnitName(unit)if unit=="npc" and open then return "Gossip-only witness" end end
GossipFrame={IsShown=function()return open end}
local pins,broken,future,held={},false,false,false
local done={}
local chainGates={}
local base="NQT/"
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Map={GetBestMapForUnit=function()return M end,
 GetMapInfo=function(m) return m==M and {mapID=M,name="Feralas",mapType=3} end,
 GetAreaInfo=function(a) if a==357 then return "Feralas" end end,
}
C_QuestLine={GetAvailableQuestLines=function()
 return {{questID=999001,isQuestStart=true},{questID=999002,x=.3,y=.7,isQuestStart=true,startMapID=999},
 {questID=999003,x=.31,y=.49,isQuestStart=true,startMapID=M}}
end}
C_GossipInfo={GetAvailableQuests=function()return {
 {questID=999004,title="The quest the NPC actually offered",questLevel=49},
 {questID=999005,title="Trivial",questLevel=49,isTrivial=true}}end}
C_QuestLog={
 GetQuestsOnMap=function(m)if broken then error("pins unavailable")end;if m==M then return pins end end,
 GetAllCompletedQuestIDs=function()return {}end,
 IsQuestFlaggedCompleted=function(q) return done[q]==true end,
 IsOnQuest=function(q) return held and q==999006 end,
 ReadyForTurnIn=function(q) return held and q==999006 end,
 IsQuestDisabledForSession=function(q)return q==999012 end
}
local function testCurrent(path)
 local A={char={}}
 for _,f in ipairs({"LevelGuideData","LevelGuideZoneRanges","ForeverTownPins","LevelGuideGivers","DungeonCatalog","NQTDB"})do assert(loadfile(base..f..".lua"))("NQT",A)end
 assert(loadfile(path))("NQT",A)
 local function record(name,min,mask,cm)
  return {min or 45,49,357,0,mask or "ffffffffffffffff",4,1,cm or 0,name,{{1,12345,3}}}
 end
 for i=1,18 do A.ForeverLevelGuideQuests[999000+i]=record("Fixture #"..i) end
 A.ForeverLevelGuideQuests[999007]=record("Other faction",45,"aa2aaaaa4e0ab3b2")
 A.ForeverLevelGuideQuests[999008]=record("Human only",45,"0000000000000001")
 A.ForeverLevelGuideQuests[999009]=record("Warrior only",45,nil,1)
 A.ForeverLevelGuideQuests[999010]=record("Min 50",50)
 A.ForeverLevelGuideQuests[999013]=record("One required predecessor")
 A.NQTDB.RecordedStartPrerequisites[999013]={999015}
 A.LevelGuideQuestGivers={[999004]={{M,.32,.45,0,73,"Old Catalog NPC",0}}}
 A.GetLevelGuideQuestLog=function()
  if held then return {[999006]={title="Held",level=49,complete=true,destination=M}} end
  return {}
 end
 local function state()
  local ret=A.BuildLevelGuide()
  for _,p in ipairs(ret.places)do if p.map==M then return p,ret end end
  error("Feralas not built")
 end
 pins={};open=false;held=false
 local p,ret=state()
 -- One explicit correctly scoped quest-line offer is real, unlike wrappers or missing map.
 assert(p.total==1 and p.available==1 and #p.quests==1 and p.quests[1].id==999003)
 C_QuestLine=nil
 p,ret=state()
 assert(p.total==0 and p.available==0 and #p.quests==0 and #A.FilterLevelGuide(ret,"forYou")==0)
 assert(#A.FilterLevelGuide(ret,"zones","Feralas")==1,"manual zone exploration survives")
 for i=7,18 do pins[#pins+1]={questID=999000+i,isQuestStart=true,x=.41,y=.54,questGiverName="Native actor"} end
 pins[8].isOnQuest=true
 pins[9].isHidden=true
 pins[10].inProgress=true
 pins[11].isQuestStart=false
 pins[12].isAccountCompleted=true
 done[999011]=true
 p=state();assert(p.available==0 and #p.quests==0,"ineligible, locked or unrelated entries leaked to pickups")
 done[999015]=true
 pins[#pins+1]={questID=999006,isQuestStart=true,startMapID=999,x=.4,y=.5}
 p=state();assert(p.available==1 and p.quests[1].id==999013 and p.quests[1].status=="Pick up")
 assert(p.quests[1].giver.name=="Native actor")
 done[999015]=nil;pins={};open=true;held=true;broken=true
 p=state();assert(p.total==2 and p.available==1 and p.mix.turnin==1)
 local named
 for _,q in ipairs(p.quests)do if q.id==999004 then named=q.giver.name;assert(not q.giver.x and not q.giver.y) end end
 assert(named=="Gossip-only witness")
 open=false;p=state();assert(p.total==1 and p.available==0 and p.quests[1].status=="Turn in")
 done[999006]=true;p=state();assert(p.total==0)
 print("PASS v457 catalog phantoms gone; live map/gossip, race/class/faction, min, prerequisites, ready hand-in and closed/unreadable evidence")
end
testCurrent("NQT/LevelGuide.lua")


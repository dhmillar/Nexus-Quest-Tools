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
 GetMaxNumQuestsCanAccept=function()return 25 end,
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
 local checks=0
 local function checked(p,total,pickups,exact)
  checks=checks+1
  local seen={}
  assert(p.total==total and p.available==pickups,("total %d/%d available %d/%d"):format(p.total,total,p.available,pickups).." call "..checks)
  for _,q in ipairs(p.quests)do
   if q.confirmed then
    assert(exact[q.id]==q.status,"unexpected confirmed quest "..q.id)
    seen[q.id]=true
   else
    assert(q.status=="Recorded start" and not q.journeyOffers,
        "historical Browse lead cannot be a live offer")
   end
  end
  for id in pairs(exact)do assert(seen[id],"missing confirmed quest "..id) end
  return p
 end
 local function lookup(p,id)
  for _,q in ipairs(p.quests)do if q.id==id then return q end end
 end
 pins={};open=false;held=false
 local p,ret=state()
 -- Only the explicitly scoped quest-line row is live; recorded leads can coexist.
 checked(p,1,1,{[999003]="Pick up"})
 assert(not lookup(p,999001) and not lookup(p,999002))
 assert(lookup(p,999004).status=="Recorded start" and not lookup(p,999004).confirmed)
 C_QuestLine=nil
 p,ret=state()
 checked(p,0,0,{})
 assert(#A.FilterLevelGuide(ret,"forYou")==0)
 assert(#A.FilterLevelGuide(ret,"zones","Feralas")==1,"manual zone exploration survives")
 for i=7,18 do pins[#pins+1]={questID=999000+i,isQuestStart=true,x=.41,y=.54,questGiverName="Native actor"} end
 pins[8].isOnQuest=true
 pins[9].isHidden=true
 pins[10].inProgress=true
 pins[11].isQuestStart=false
 pins[12].isAccountCompleted=true
 done[999011]=true
 p=checked(state(),0,0,{});assert(not lookup(p,999007) and not lookup(p,999008) and not lookup(p,999009))
 done[999015]=true
 pins[#pins+1]={questID=999006,isQuestStart=true,startMapID=999,x=.4,y=.5}
 p=checked(state(),0,0,{})
 assert(not lookup(p,999013) or not lookup(p,999013).confirmed,"predecessor cannot turn an unverified POI into a live offer")
 A.LevelGuideQuestGivers[999013]={{M,.41,.54,0,112233,"Native actor",0}}
 p=checked(state(),1,1,{[999013]="Pick up"})
 assert(lookup(p,999013).giver.name=="Native actor" and not lookup(p,999006))
 done[999015]=nil;pins={};open=true;held=true;broken=true
 p=checked(state(),2,1,{[999004]="Pick up",[999006]="Turn in"})
 local g=lookup(p,999004).giver
 assert(p.mix.turnin==1 and g.name=="Gossip-only witness" and not g.x and not g.y)
 assert(not lookup(p,999005))
 open=false;p=checked(state(),1,0,{[999006]="Turn in"})
 assert(lookup(p,999004).status=="Recorded start" and not lookup(p,999004).confirmed)
 done[999006]=true;p=checked(state(),0,0,{});assert(not lookup(p,999006))
 print("PASS confirmed offers separate from historical Browse leads; live map/gossip, race/class/faction, min, prerequisites, ready hand-in and closed/unreadable evidence")
end
testCurrent("NQT/LevelGuide.lua")

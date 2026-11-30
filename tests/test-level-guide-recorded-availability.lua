-- Actual LevelGuide builder with no active map at first. Confirmed offers
-- and recorded candidates have different counts and respond to quest state.
local A={char={},NQTDB={}}
local level,side,race,class=20,"Alliance",1,3
local done,held,disabled,pins,rawlog={},{},{},{},{}
function UnitLevel()return level end
function UnitFactionGroup()return side end
function UnitRace()return "Human","Human",race end
function UnitClass()return "Hunter","HUNTER",class end
C_Map={GetBestMapForUnit=function()return 1436 end,GetMapInfo=function(m)if m==1436 then return {mapType=3,name="Westfall"} end end}
C_QuestLog={
 GetQuestsOnMap=function(m)return pins[m] end,
 IsQuestFlaggedCompleted=function(q)return done[q]==true end,
 IsOnQuest=function(q)return rawlog[q]==true or held[q]~=nil end,
 IsQuestDisabledForSession=function(q)return disabled[q]==true end,
 GetQuestRewardXP=function(q)return q==701 and 200 or q==702 and 800 or q==703 and 1200 end,
}
function A.GetLevelGuideQuestLog()return held end
function A.RecordedQuestPrerequisitesMet(q,completed)return q~=706 or completed(700)==true end
local function record(min,level,area,mask,classMask,title)
 return {min,level,area,0,mask or "ffffffffffffffff",5,1,classMask or 0,title or "Quest candidate",{{1,111,1}}}
end
A.ForeverLevelGuideQuests={
 [701]=record(17,20,40,nil,nil,"Westfall kill"),
 [702]=record(18,20,44,nil,nil,"Redridge kill"),
 [703]=record(21,21,1581,nil,nil,"Deadmines kill"),
 [704]=record(17,20,40,"0000000000000002"),
 [705]=record(17,20,40,nil,1),
 [706]=record(17,20,40),
 [707]=record(17,20,40),
 [708]=record(17,20,40),
 [709]=record(17,20,40),
 [710]=record(17,20,40,nil,nil,"<NYI> tracker"),
 [711]=record(17,20,40),
}
A.LevelGuideQuestGivers={}
for q=701,711 do
 if q~=709 then A.LevelGuideQuestGivers[q]={{q==702 and 1433 or 1436,.4,.5,1,q+900,"Giver #"..q}} end
end
A.NQTDB.ClassicStarts={[709]={{1436,.4,.5,1,909,"Classic only"}}}
A.ObservedQuestStarts={[1436]={{709,.4,.5,1}}}
disabled[707]=true
pins[1436]={{questID=708,isQuestStart=true,isHidden=true}}
rawlog[711]=true
assert(loadfile("NQT/LevelGuide.lua"))("NQT",A)
local function build()
 local result=A.BuildLevelGuide()
 local byName,byID={},{}
 for _,p in ipairs(result.places) do
  byName[p.name]=p
  for _,q in ipairs(p.quests) do byID[q.id]=q end
 end
 return byName,byID,A.FilterLevelGuide(result,"forYou")
end
local places,ids,ranked=build()
assert(#ranked==0,"recorded leads cannot rank an area without an actual offer")
assert(places.Westfall.leads==1 and places.Westfall.available==0 and places.Westfall.total==0)
assert(places.Deadmines.total==0 and ids[701].status=="Recorded start")
for q=703,711 do assert(not ids[q],"invalid candidate "..q) end
level=21;done[702]=true;done[700]=true
places,ids,ranked=build()
assert(#ranked==0 and places.Deadmines.leads==1 and places.Deadmines.available==0)
assert(not ids[702] and ids[706] and ids[703].giver.map==1436)
pins[1436]={{questID=701,isQuestStart=true},{questID=708,isQuestStart=true,isHidden=true}}
places,ids=build()
assert(places.Westfall.available==1 and ids[701].status=="Pick up" and ids[701].confirmed and places.Westfall.leads==1)
held[701]={level=20,title="Westfall kill",destination=1436}
places,ids=build()
assert(places.Westfall.available==0 and ids[701].status=="In log")
held[701].complete=true
places,ids=build()
assert(ids[701].status=="Turn in" and places.Westfall.mix.turnin==1)
held[701]=nil;done[701]=true
places,ids=build()
assert(not ids[701])
-- A real greeting offer is a live signal independently of map POIs and
-- GossipFrame; it never generates coordinates from the player's position.
pins={}
local open,calls=true,0
local secret={}
function issecretvalue(v) return v==secret end
function UnitName(unit) if unit=="questnpc" then return "Native giver" end end
QuestFrameGreetingPanel={IsVisible=function()return open end}
function GetNumAvailableQuests()return 6 end
function GetAvailableQuestInfo(i)
 calls=calls+1
 if i==6 then error("Missing row") end
 return i==3,0,false,false,({712,712,706,secret,712.5})[i]
end
function GetAvailableTitle()return "Live native greeting pickup" end
C_QuestLog.GetQuestDifficultyLevel=function(q)if q==712 then return 21 end end
places,ids,ranked=build()
assert(calls==6 and #ranked==1 and ranked[1]==places.Westfall)
assert(places.Westfall.available==1 and ids[712].confirmed and not ids[706])
assert(ids[712].name=="Live native greeting pickup" and ids[712].giver.name=="Native giver" and not ids[712].giver.map)
open=false
places,ids,ranked=build()
assert(calls==6 and not ids[712] and #ranked==0 and ids[706].status=="Recorded start")
open=true
held[712]={level=21,title="Live native greeting pickup",destination=1436}
places,ids,ranked=build()
assert(ids[712].status=="In log" and places.Westfall.available==0)
done[712]=true;held[712]=nil
places,ids,ranked=build()
assert(not ids[712] and #ranked==0)
open=false
side="Horde"
places,ids,ranked=build()
assert(#ranked==0 and not next(ids),"never send the other faction to these starts")
print("PASS empty native feeds, recorded dungeon and zone ranks, rerank on XP/level/completion, live pickup promotion, held hand-in, and faction/race/class/prerequisite guards")


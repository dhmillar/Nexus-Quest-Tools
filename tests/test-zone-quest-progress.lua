local AT={char={}}
local calls=0
C_QuestLog={GetAllCompletedQuestIDs=function()calls=calls+1;return {42001,42001,42009}end,
    IsQuestDisabledForSession=function(q)return q==42008 end,
    ReadyForTurnIn=function(q)return q==42002 end}
C_Map={GetBestMapForUnit=function()return 1444 end,
    GetMapInfo=function(m)return {name=m==1444 and "Feralas" or "Un'Goro Crater",mapType=3} end}
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Night Elf","NightElf",4 end
function UnitClass()return "Hunter","HUNTER",3 end
local function row(title,mask,zone,tag,classes)return {1,49,zone or 357,tag or 0,mask or "ffffffffffffffff",0,0,classes or 0,title}end
AT.ForeverLevelGuideQuests={[42001]=row("One"),[42002]=row("Ready only"),[42003]=row("Horde","aa2aaaaa4e0ab3b2"),
    [42004]=row("[NYI] invalid"),[42005]=row("Dungeon",nil,nil,81),[42006]=row("Hunter",nil,nil,nil,4),
    [42007]=row("Warrior",nil,nil,nil,1),[42008]=row("Disabled"),[42009]=row("Un'Goro",nil,490)}
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
local function measure(map,wantDone,wantTotal)
    local d,t=AT.GetZoneQuestProgress(map)
    assert(d==wantDone and t==wantTotal,("%d: %s/%s"):format(map,tostring(d),tostring(t)))
end
measure(1444,1,3);measure(1449,1,1)
assert(calls==1)
AT.InvalidateZoneQuestProgress(42002)
measure(1444,2,3)
assert(calls==1)
AT.InvalidateZoneQuestProgress()
measure(1444,2,3)
assert(calls==2)
print("PASS geography census counts completed distinct quests, not ready ones; excludes foreign, other class, dungeon, placeholders, and disabled; cached and updates on turn-in")

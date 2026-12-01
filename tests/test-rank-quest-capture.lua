local AT={}
local created={}
local locked=false
function InCombatLockdown() return locked end
function RegisterStateDriver() end
local function frame(x)
 return {
  GetRect=function()return x,30,24,24 end,GetEffectiveScale=function()return 1 end,
  GetFrameLevel=function()return 2 end,IsVisible=function()return true end}
end
UIParent=frame(0)
local viewport=frame(0)
viewport.GetRect=function()return 0,0,160,160 end
function CreateFrame(kind,_,parent,template)
 local f={attrs={},scripts={},kind=kind,template=template}
 function f:SetAttribute(k,v) self.attrs[k]=v end
 function f:GetAttribute(k) return self.attrs[k] end
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:IsShown() return self.shown end
 function f:Show() self.shown=true end
 function f:Hide() self.shown=false end
 for _,k in ipairs({"SetFrameStrata","EnableMouse","RegisterForClicks","ClearAllPoints","SetPoint","SetSize","SetFrameLevel"}) do f[k]=function()end end
 created[#created+1]=f
 return f
end
assert(loadfile("NQT/QuestItems.lua"))("NQT",AT)
do
    function GetLocale() return "enUS" end
    assert(loadfile("NQT/LevelGuideData.lua"))("NQT",AT)
    assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)
    assert(loadfile("NQT/QuestMobData.lua"))("NQT",AT)
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",AT)

    local area=frame(0); area.GetRect=function()return 0,0,160,160 end
    local oid,nid,label,active,ready,objective
    C_QuestLog={
        IsOnQuest=function(q)return q==active end,
        ReadyForTurnIn=function()return ready end,
        GetQuestObjectives=function(q)return q==active and {objective} end,
    }
    assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
    for _,r in ipairs({
        {2118,381874,11836,"Rabid Thistle Bear captured",2164,"Rabid Thistle Bear",0,1},
        {6661,383359,13017,"Rats captured",13016,"Deeprun Rat",0,5},
        {95163,470096,266883,"Young Paletusk returned",258331,"Young Paletusk",0,10},
        {96674,473857,265988,"Escaped Sheep",265962,"Escaped Sheep",0,6},
        {94907,470203,271293,"Twilight Thrall captured",258652,"Twilight Thrall",0,1},
        {95432,470581,260417,"Ogre Miners recruited",260995,"Ogre Miner",0,5,"recruit"},
        {79963,446894,218007,"Heal Aeonas",217996,"Aeonas",0,1,"heal"},
        {94489,468886,257964,"Injured Druids healed",257964,"Injured Druid",0,7,"heal"},
        {4921,382932,10668,"Find Mankrik's Wife",10668,"Beaten Corpse",0,1,"corpse"},
        {94489,468803,258130,"Find Jorel Windsinger",258130,"Jorel Windsinger",0,1,"corpse"},
    }) do
        local q,oid,credit,label,id,name,current,required,mode=unpack(r)
        active,ready=q,false
        mode=mode or "capture"
        objective={objectiveID=oid,npcID=credit,text=label..": "..current.."/"..required,type="monster",finished=false}
        local a,b,c,d=AT.GetQuestObjectiveNPC(q,objective,objective.text)
        assert(a==name and b==id and (c or mode=="heal") and d==mode,q)
        local guide=AT.GetLevelGuideObjectiveRows(q)
        assert(guide[1].npc==id and guide[1].kind=="other" and guide[1].display==c,q)
        local tile=frame(11)
        tile.mobName,tile.npcID,tile.npcObjective,tile.questId,tile.objectiveAction=name,id,1,q,mode
        local row={qid=q,itemTiles={},objectiveMobHits={tile}}
        AT.SetRankQuestItemTargets({row},area)
        local button
        for _,candidate in ipairs(created) do
            if candidate.kind=="Button" and type(candidate.template)=="string"
               and candidate.template:find("SecureActionButtonTemplate",1,true) and candidate.scripts.PreClick then
                assert(not button,"multiple secure item action buttons")
                button=candidate
            end
        end
        assert(button,"missing secure item action button")
        assert(button:IsShown(),q)
        local token=button:GetAttribute("macrotext1")
        assert(token=="/cleartarget\n/targetexact "..name.."\n/targetlasttarget [noexists]"..(mode=="corpse" and "" or "[dead]"),token)
        assert(not token:find("/tm",1,true) and not token:find("/ping",1,true) and not token:find("/use",1,true))
        button.scripts.PreClick(button); assert(button:IsShown())
        objective.npcID=credit+1
        button.scripts.PreClick(button); assert(not button:IsShown() and not button:GetAttribute("macrotext1"))
        objective.npcID=credit
        AT.SetRankQuestItemTargets({row},area)
        assert(button:IsShown())
        objective.finished=true
        button.scripts.PreClick(button); assert(not button:IsShown())
        objective.finished=false
        AT.SetRankQuestItemTargets({row},area)
        local snippet=button:GetAttribute("_onstate-rankquestcombat")
        local transition=assert(loadstring("return function(self,newstate) "..snippet.." end"))()
        locked=true;transition(button,"locked")
        assert(not button:IsShown() and not button:GetAttribute("macrotext1"))
        locked=false
        AT.SetRankQuestItemTargets({row},area)
        tile.objectiveAction=nil;button.scripts.PreClick(button);assert(not button:IsShown())
    end
    assert(AT.GetQuestKillMobName(2138,{type="monster",npcID=2164},"Rabid Thistle Bears slain")=="Rabid Thistle Bear","unrelated kill remains a kill")
    print("PASS capture objectives bind target-only secure actions and preserve real kill behavior")
end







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
  function GetLocale()return "enUS"end
  local objectives={}
  local held=true
  local function entry(q,oid,id,label)
    local o={type="monster",objectiveID=oid,npcID=id,text=label,finished=false}
    objectives[q]={o}
    return o
  end
  C_QuestLog={
    IsOnQuest=function()return held end,ReadyForTurnIn=function()return false end,
    GetQuestObjectives=function(q)return objectives[q] end}
  for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
     assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
  end
  local world={}
  local browse=0
  local spell,item=false,false
  function SpellIsTargeting()return spell end
  function CursorHasItem()return item end
  function UnitExists(unit)return world[unit]~=nil end
  function UnitGUID(unit)
    local u=world[unit]
    if not u or not u.id then return end
    return ("Creature-0-1-2-3-%d-0000000001"):format(u.id)
  end
  function UnitIsDeadOrGhost(unit)return world[unit] and world[unit].dead or false end
  C_NamePlate={GetNamePlates=function()
    browse=browse+1
    return {{namePlateUnitToken="player"},{namePlateUnitToken="nameplate1"},{namePlateUnitToken="nameplate2"}}
  end}
  local zone=frame(0);zone.GetRect=function()return 0,0,160,160 end
  local body=entry(5282,382541,11122,"0/15 Souls Freed")
  local choices=AT.GetQuestObjectiveTargetChoices(5282,body,body.text)
  assert(#choices==3 and choices[1].npc==10385 and choices[2].npc==10384 and choices[3].npc==11122)
  local lines=AT.GetLevelGuideObjectiveRows(5282)
  assert(#lines==4 and lines[1].text==body.text)
  assert(lines[2].text:find("first",1,true) and lines[3].text:find("first",1,true) and lines[4].text:find("again",1,true))
  for _,r in ipairs({
     {5282,body,10385,"Ghostly Citizen","soul",250654},
     {5282,body,10384,"Spectral Citizen","soul",250654},
     {5282,body,11122,"Restless Soul","soul",250654},
     {93058,entry(93058,466020,254825,"0/5 Gelkis Captive rescued"),254825,"Gelkis Captive","exact",253431},
     {93567,entry(93567,466751,255777,"0/1 Veteran's story told"),265375,"Veteran of the Third War","exact",255038},
  }) do
    local q,o,id,name,mode,wrong=unpack(r)
    local tile=frame(15)
    tile.mobName,tile.npcID,tile.npcObjective,tile.questId,tile.objectiveAction=name,id,1,q,mode
    local row={qid=q,itemTiles={},objectiveMobHits={tile}}
    local visited=browse
    AT.SetRankQuestItemTargets({row},zone);AT.SyncRankQuestItemButtons()
    local button
    for _,candidate in ipairs(created) do
        if candidate.kind=="Button" and type(candidate.template)=="string"
           and candidate.template:find("SecureActionButtonTemplate",1,true) and candidate.scripts.PreClick then
            assert(not button,"multiple secure item action buttons")
            button=candidate
        end
    end
    assert(button,"missing secure item action button")
    assert(button:IsShown() and browse==visited,"idle never scans nearby units")
    assert(button:GetAttribute("nqtIdentity1")==id and not button:GetAttribute("type1"))
    world={target={id=wrong},player={id=id},nameplate1={id=wrong},nameplate2={id=id}}
    button.scripts.PreClick(button)
    assert(button:GetAttribute("type1")=="target" and button:GetAttribute("unit")=="nameplate2")
    assert(not button:GetAttribute("macrotext1") and not button:GetAttribute("item1"))
    button.scripts.PostClick(button)
    assert(not button:GetAttribute("type1") and not button:GetAttribute("unit"))
    world.nameplate2.id=wrong  -- recycled nameplate or wrong same-name actor
    button.scripts.PreClick(button)
    assert(not button:GetAttribute("type1") and not button:GetAttribute("unit") and button:IsShown())
    world.nameplate2.id=id
    world.nameplate2.dead=true
    button.scripts.PreClick(button);assert(not button:GetAttribute("type1"))
    world.nameplate2.dead=false
    spell=true
    button.scripts.PreClick(button);assert(not button:GetAttribute("type1"));spell=false
    item=true
    button.scripts.PreClick(button);assert(not button:GetAttribute("type1"));item=false
    world.target.id=id
    button.scripts.PreClick(button)
    assert(button:GetAttribute("unit")=="target")
    local state=button:GetAttribute("_onstate-rankquestcombat")
    local transition=assert(loadstring("return function(self,newstate) "..state.." end"))()
    locked=true;transition(button,"locked")
    assert(not button:IsShown() and not button:GetAttribute("type1") and not button:GetAttribute("unit"))
    locked=false;AT.SyncRankQuestItemButtons();assert(button:IsShown())
    o.finished=true
    button.scripts.PreClick(button)
    assert(not button:IsShown() and not button:GetAttribute("nqtIdentity1"))
    o.finished=false;AT.SyncRankQuestItemButtons()
    local id0=o.npcID;o.npcID=id0+1
    button.scripts.PreClick(button);assert(not button:IsShown());o.npcID=id0
  end
  print("PASS three Restless Souls stages and two same-name quests select only fresh verified unit tokens on click")
end


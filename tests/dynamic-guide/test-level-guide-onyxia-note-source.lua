local AT={char={}}
C_Map={}
local env={}
local function object()
 local obj={shown=true,scripts={},events={},texture=nil}
 for _,k in ipairs({"SetSize","SetPoint","SetAllPoints","SetColorTexture","SetTexCoord","SetJustifyH",
 "SetTextColor","SetWordWrap","SetWidth","SetHeight","SetFrameStrata","SetMovable","EnableMouse",
 "SetClampedToScreen","SetScale","SetResizable","SetResizeBounds","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetAutoFocus",
 "SetMaxLetters","SetNumeric","ClearFocus","RegisterForDrag","RegisterForClicks","SetFrameLevel",
 "ClearAllPoints","StartMoving","StopMovingOrSizing"}) do obj[k]=function() end end
 function obj:GetFrameLevel() return self.frameLevel or (self.parent and self.parent:GetFrameLevel()+1 or 9) end
 function obj:SetFrameLevel(level) self.frameLevel=level end
 function obj:EnableMouse(value) self.mouseEnabled=value end
 function obj:RegisterForClicks(...) self.clicks={...} end
 function obj:SetPoint(...) self.point={...} end
 function obj:SetVertexColor() end
 function obj:SetBlendMode() end
 function obj:SetAlpha(v) self.alpha=v end
 function obj:GetFont() return "Fonts/FRIZQT__.TTF",self.fontSize or 14 end
 function obj:SetFont(_,size) self.fontSize=size;return true end
 function obj:GetUnboundedStringWidth() return #(self.text or "")*(self.fontSize or 14)*.53 end
 function obj:GetScript(k) return self.scripts[k] end
 function obj:SetPropagateMouseWheel(v) self.wheelPropagates=v end
 function obj:SetFrameStrata(v) self.strata=v end
 function obj:HookScript(k,f) self:SetScript(k,f) end
 function obj:SetDrawLayer(layer,sub) self.sublevel=sub end
 function obj:SetTexCoord(...) self.texCoord={...} end
 function obj:SetOrientation(v) self.orientation=v end
 function obj:SetThumbTexture(v) self.thumb=object();self.thumb.texture=v end
 function obj:GetThumbTexture() return self.thumb end
 function obj:SetMinMaxValues(a,b) self.minimum,self.maximum=a,b end
 function obj:SetValueStep(v) self.step=v end
 function obj:SetValue(v) self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
 function obj:SetNormalTexture(asset) self.normal=object();self.normal.texture=asset end
 function obj:SetPushedTexture(asset) self.pushed=object();self.pushed.texture=asset end
 function obj:SetHighlightTexture() end
 function obj:SetChecked(v) self.checked=v end
 function obj:GetChecked() return self.checked end
 function obj:EnableMouseWheel(v) self.mouseWheel=v end
 function obj:SetScrollChild(child) self.scrollChild=child end
 function obj:SetVerticalScroll(v) self.verticalScroll=v end
 function obj:GetVerticalScroll() return self.verticalScroll or 0 end
 function obj:GetNormalTexture() return self.normal end
 function obj:GetPushedTexture() return self.pushed end
 function obj:SetSize(w,h) self.width,self.height=w,h end
 function obj:SetWidth(w) self.width=w end
 function obj:SetHeight(h) self.height=h end
 function obj:GetWidth() return self.width or 1920 end
 function obj:GetHeight() return self.height or 1080 end
 function obj:StartSizing(where) self.started=where end
 function obj:StopMovingOrSizing() self.stopped=true end
 function obj:Show() self.shown=true end
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide() end end
 function obj:IsShown() return self.shown end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() return object() end
 function obj:CreateFontString()
  local font=object()
  self.fonts=self.fonts or {};self.fonts[#self.fonts+1]=font
  return font
 end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged() end end
 function obj:GetText() return self.text or "" end
 function obj:SetScript(k,fn) self.scripts[k]=fn end
 function obj:RegisterEvent(e) self.events[e]=true end
 return obj
end
local frames={}
function CreateFrame(kind,name,parent,template)
 local o=object();o.kind,o.parent,o.template=kind,parent,template
 frames[#frames+1]=o
 if name then env[name]=o;_G[name]=o end
 return o
end
UIParent=object();UISpecialFrames={}
WorldMapFrame=object();WorldMapFrame:Hide();WorldMapFrame:SetFrameStrata("HIGH")
function WorldMapFrame:GetFrameStrata() return self.strata end
function WorldMapFrame:SetMapID(id) openToMap=id end
function WorldMapFrame:Show() self.shown=true;requests=true end
function WorldMapFrame:Raise() self.raised=true end





local area,level,side,race,class,guid=1446,50,"Alliance",3,3,"Player-123-1000"
local offers,held,finished,rewards,blocked,gray={}, {}, {}, {}, {}, {}
local cap,menuNPC,writes=25,nil,0
UnitLevel=function()return level end
UnitFactionGroup=function()return side end
UnitRace=function()return race==3 and "Dwarf" or "Orc",race==3 and "Dwarf" or "Orc",race end
UnitClass=function()return "Hunter","HUNTER",class end
UnitGUID=function()return guid end
UnitName=function(unit)if unit=="npc" or unit=="questnpc" then return menuNPC end end
GetQuestGreenRange=function()return 9 end
C_Map.GetBestMapForUnit=function()return area end
C_Map.GetMapInfo=function(i)
 local names={[1446]="Tanaris",[1434]="Stranglethorn Vale",[1429]="Elwynn Forest",[1412]="Mulgore"}
 if names[i] then return {name=names[i],mapType=3} end
end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
AcceptQuest=function()writes=writes+1 end
C_SuperTrack={SetSuperTrackedQuestID=function()writes=writes+1 end}
C_GossipInfo={GetAvailableQuests=function()
 if menuNPC then return {{questID=95770,title="Locating the Lost City",questLevel=40}} end
 return {}
end}
GossipFrame={IsShown=function()return menuNPC~=nil end}
C_QuestLog={
 IsQuestFlaggedCompleted=function(id)return finished[id]==true end,
 IsQuestTrivial=function(id)if gray[id] then return true end end,
 IsQuestDisabledForSession=function(id)return blocked[id] end,
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held end,
 GetInfo=function(i)return held[i] end,
 GetQuestsOnMap=function(m)return offers[m] or {} end,
 GetMaxNumQuests=function()return cap end,
 GetQuestRewardXP=function(id)return rewards[id] end,
}
local progress={}
C_QuestLog.GetQuestObjectives=function(q)return progress[q] end
AT.db={enabled=true,questHUDEnabled=true}
local function load(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
for _,f in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"}) do load(f) end
local data=AT.ForeverLevelGuideQuests
local function live(q,map)
 local title=assert(data[q][9])
 local p
 for _,point in ipairs(AT.LevelGuideQuestGivers[q] or {}) do if point[1]==map then p=point;break end end
 return {questID=q,isQuestStart=true,startMapID=map,x=p and p[2],y=p and p[3],questGiverName=p and p[6],title=title}
end
local function row(q,ready)return {questID=q,title=data[q][9],level=data[q][2],isComplete=ready and 1 or nil,isHeader=false} end
local function click(o)
 assert(o and o:IsShown() and o.scripts.OnClick,"button missing/unavailable")
 o.scripts.OnClick(o,"LeftButton")
end
local function findButton(parent,name)
 for _,e in ipairs(frames) do
  if e.parent==parent and e:IsShown() and e.caption and e.caption:GetText()==name then return e end
 end
end
local w,f,picker
local function observe(e,id)w.scripts.OnEvent(w,e,id)end
local function place(id)
 for _,p in ipairs(w.result.places)do if p.id==id then return p end end
end
local function has(rows,id)
 for _,r in ipairs(rows or {})do if r.id==id then return r end end
end
local function areaRow(id)
 for _,r in ipairs(picker.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function navigate(name)click(findButton(picker,name))end

local Q,PRE,ITEM,BRD=4264,4242,11446,51001
area,level,guid=BRD,55,"Player-123-4264"
GetLocale=function()return "enUS" end
IsInInstance=function()return true,"party" end
local oldInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function(i)
 if i==BRD then return {name="Blackrock Depths",mapType=4,parentMapID=1428} end
 if i==1428 then return {name="Burning Steppes",mapType=3} end
 return oldInfo(i)
end
C_Map.GetMapChildrenInfo=function()return {{name="Blackrock Depths",mapID=BRD}} end
local carriedItem,metadata
C_Container={
 GetContainerNumSlots=function(b)return b==0 and 1 or 0 end,
 GetContainerItemID=function(b,s)if b==0 and s==1 then return carriedItem end end,
 GetContainerItemQuestInfo=function(b,s)if b==0 and s==1 then return metadata end end,
}
C_Item={GetItemNameByID=function(i)if i==ITEM then return "A Crumpled Up Note" end end,
 GetItemCount=function(i)return i==carriedItem and 1 or 0 end}
C_QuestLog.IsQuestDisabledForSession=function(q)return blocked[q]==true end
load("QuestStartAlert")
local original={uiMapID=1428,position={GetXY=function()return .46,.16 end}}
C_Map.GetUserWaypoint=function()return original end
finished[PRE]=true
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
click(w.tabs.dungeons);w.search:SetText("Blackrock Depths")
local d=assert(place("dungeon:blackrock depths"))
local function inspect(note)
 local a=assert(place(d.id));local r=has(a.quests,Q)
 print(note,r and r.status or "-",r and r.giver and (r.giver.carried and "carried" or "not-carried") or "-",r and r.giver and r.giver.sourceName or "-",f.nextQuest,w.mode)
end
local cold=assert(has(assert(place(d.id)).quests,Q),"verified Abandoned Hope should reveal a non-actionable drop lead")
assert(cold.status=="Recorded start" and not cold.confirmed and cold.giver.sourceName=="Anvilrage dwarves"
 and cold.giver.sourceArea=="Blackrock Depths" and not cold.giver.map and not cold.giver.x and not cold.giver.y)
for _,r in ipairs(w.areas) do if r:IsShown() and r.place and r.place.id==d.id then click(r);break end end
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
local function selectNote()
 for _,r in ipairs(w.quests) do if r:IsShown() and r.record and r.record.id==Q then click(r);return r end end
end
assert(selectNote(),"recorded note must be browsable in Dungeons")
local found
for _,r in ipairs(w.objectives.rows) do
 if r:IsShown() and r.text:GetText():find("Anvilrage dwarves",1,true) then found=true end
end
assert(found,"Dungeons walkthrough must name the actual drop family")
assert(not w.art.destination and not AT.GetLevelGuideRoutePoint())
finished[PRE]=nil;observe("QUEST_LOG_UPDATE",PRE)
assert(not has(assert(place(d.id)).quests,Q),"a cold lead must not bypass Abandoned Hope")
finished[PRE]=true;observe("QUEST_LOG_UPDATE",PRE)
carriedItem=ITEM;metadata={questID=Q,isQuestItem=true,isActive=false}
observe("BAG_UPDATE_DELAYED")
local offer=assert(has(assert(place(d.id)).quests,Q))
assert(offer.status=="Pick up" and offer.giver.carried and offer.giver.item==ITEM)
metadata.questID=99999;observe("BAG_UPDATE_DELAYED")
assert(has(assert(place(d.id)).quests,Q).status=="Recorded start")
metadata.questID=Q;observe("BAG_UPDATE_DELAYED")
side,race="Horde",2;observe("PLAYER_ENTERING_WORLD")
assert(not has(assert(place(d.id)).quests,Q),"Alliance-only attunement leaked to Horde")
side,race="Alliance",3;observe("PLAYER_ENTERING_WORLD")
print("PASS exact Onyxia note source and native bag pickup; no guessed route or offer")
assert(AT.GetLevelGuideCarriedStarts()[Q]==ITEM and C_Map.GetUserWaypoint()==original and writes==0)

local base,candidate,scenario=...
local AT={db={enabled=true,questHUDEnabled=true,questHUDWidth=414,questHUDHeight=395,
    questHUDX=-276,questHUDY=-255,questHUDTheme=1,questHUDRailOpen=false},char={zoneQuestOrigins={ [12]=1 }}}
local entries={
 {isHeader=true,title="Stranglethorn Vale"},
 {questID=11,title="A flight to Duskwood"}, {questID=15,title="No NPC metadata"},
 {isHeader=true,title="Trade Skills"},
 {questID=12,title="Acquired in Stranglethorn"},{questID=13,title="Only in Duskwood"},
 {questID=14,title="Uncertain"},{questID=16,title="Only local POI"},{questID=17,title="Hidden",isHidden=true}
}
local xpRewards={[12]=1200,[15]=999,[16]=1000,[11]=0}
function GetQuestLogRewardXP(q) assert(type(q)=="number");return xpRewards[q] end
local dest={[11]=2,[12]=2,[13]=2,[17]=1}
local map=1
local names={"Stranglethorn Vale","Duskwood"}
C_Map={
 GetBestMapForUnit=function() return map end,
 GetMapInfo=function(i)
    if names[i] then return {mapType=3,name=names[i]} end
    if i==88 then return {mapType=5,parentMapID=1,name="Cave floor"} end
 end
}
C_QuestLog={
 GetNumQuestLogEntries=function() return #entries end,GetInfo=function(i) return entries[i] end,
 ReadyForTurnIn=function(q) return q==16 end,
 GetNextWaypoint=function(q) return dest[q],.5,.5 end,
 GetQuestsOnMap=function(z) return z==1 and {{questID=16,x=.3,y=.4}} or {} end,
 GetQuestObjectives=function(q)
   if q==12 then return {{text="Collect evidence: 2/5",finished=false},{text="Defias slain: 3/3",finished=true}} end
   return {{text="Collect evidence: 2/5",finished=false}}
 end,
}
function GetQuestLogSpecialItemInfo(index)
 if entries[index].questID==12 then return "|Hitem:123|h[Quest Flare]|h",987,3 end
end
function AT.GetQuestOrderPosition(q) if q==12 then return 1 end end
local objs,textures={},{}
local function object()
    local o={shown=true,w=250,h=100,child={},scripts={}}
    function o:Show() self.shown=true end
    function o:Hide() self.shown=false end
    function o:SetShown(v) self.shown=v end
    function o:IsShown() return self.shown end
    function o:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function o:SetScript(k,v) self.scripts[k]=v end
    function o:SetText(v)
        self.text=v
        if self.kind=="EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end
    function o:GetText() return self.text end
    function o:SetPoint(...) self.anchor={...}; self.points=self.points or {}; self.points[self.anchor[1]]=self.anchor end
    function o:SetTexture(v) self.texture=v end
    function o:SetFrameLevel(v) self.level=v end
    function o:GetFrameLevel() return self.level or 2 end
    function o:SetTextColor(...) self.textColor={...} end
    function o:SetFont(...) self.appliedFont={...} end
    function o:SetSize(w,h) self.w,self.h=w,h end
    function o:GetWidth() return self.w end
    function o:SetWidth(w) self.w=w end
    function o:GetUnboundedStringWidth() return #(self.text or "")*((self.appliedFont and self.appliedFont[2]) or 10)*.57 end
    function o:GetHeight() return self.h end
    function o:SetHeight(h) self.h=h end
    function o:GetFont() return unpack(self.appliedFont or {}) end
    function o:SetVerticalScroll(v) self.scroll=v end
    function o:GetVerticalScroll() return self.scroll or 0 end
    function o:EnableMouseWheel(v) self.wheel=v end
    local noop=function() end
    for _,k in ipairs({"SetAllPoints","SetFrameStrata","SetMovable","SetResizable","SetClampedToScreen","SetResizeBounds",
       "RegisterForClicks","RegisterForDrag","RegisterEvent","EnableMouse","SetColorTexture","SetJustifyH",
       "SetWordWrap","SetTexCoord","ClearAllPoints","SetAlpha","SetScrollChild","SetAutoFocus","SetMaxLetters","SetFontObject","SetTextInsets","SetVertexColor"}) do o[k]=noop end
    -- Record actual subscriptions so tests address the same listener WoW would.
    function o:UnregisterEvent(event)if self.registeredEvents then self.registeredEvents[event]=nil end end
    function o:RegisterEvent(event)
        self.registeredEvents=self.registeredEvents or {}
        self.registeredEvents[event]=true
    end
    function o:SetVertexColor(...) self.vertexColor={...} end
    function o:ClearFocus() self.focused=false end
    function o:HasFocus() return self.focused==true end
    function o:GetParent() return self.parent end
    function o:IsMouseOver() return self.mouseOver==true or (self.mouseOver==nil and self.kind~="EditBox" and self.kind~="Frame") end
    function o:SetFocus() self.focused=true end
    function o:CreateTexture() local a=object();a.parent=self;textures[#textures+1]=a;return a end
    function o:SetAtlas(atlas) self.atlas=atlas end
    function o:CreateFontString() local f=object();self.child[#self.child+1]=f;return f end
    return o
end
UIParent=object()
function CreateFrame(kind,_,parent,template)
 local o=object(); o.kind=kind;o.parent=parent;o.template=template;objs[#objs+1]=o;return o
end
local header
local function clickHeader()
    header.scripts.OnMouseDown(header,"LeftButton")
    header.scripts.OnMouseUp(header,"LeftButton")
end
local toolbarLabels={Map=true,Minimal=true,Zones=true,["+"]=true,["-"]=true}
local function find(value)
 if header and toolbarLabels[value] then
    for _,o in ipairs(objs) do
        if o.parent==header.parent and o.label and o.label.text==value and not o.shown then clickHeader();break end
    end
 end
 for _,o in ipairs(objs) do for _,label in ipairs(o.child) do if label.text==value and o.shown then return o end end end
end
local queued,selected,excluded,ctrl,opened
function AT.ToggleQuestTrackingOrder(q) queued=q;return true end
function AT.ToggleQuestExcluded(q) excluded=q;return true end
C_SuperTrack={SetSuperTrackedQuestID=function(q) selected=q end,GetSuperTrackedQuestID=function() return selected end}
function QuestMapFrame_OpenToQuestDetails(q) opened=q end
function IsControlKeyDown() return ctrl end
assert(loadfile(base.."/NQT/DungeonCatalog.lua"))("NQT",AT)
assert(loadfile(candidate.."/NQT/QuestHUD.lua"))("NQT",AT)
do
    local fresh,savedMap,invalid={},{questHUDTheme=1,questHUDThemeSchema=2},{questHUDTheme=99,questHUDThemeSchema=2}
    AT.NormalizeQuestHUDTheme(fresh);AT.NormalizeQuestHUDTheme(savedMap);AT.NormalizeQuestHUDTheme(invalid)
    assert(fresh.questHUDTheme==2 and fresh.questHUDThemeSchema==2 and savedMap.questHUDTheme==1 and invalid.questHUDTheme==2)
end
for i=1,6 do
    local migrated={questHUDTheme=i}
    AT.NormalizeQuestHUDTheme(migrated)
    assert(migrated.questHUDTheme==(i==6 and 2 or 1) and migrated.questHUDThemeSchema==2)
    migrated.questHUDTheme=2
    AT.NormalizeQuestHUDTheme(migrated)
    assert(migrated.questHUDTheme==2,"new Questie preference must persist")
end

local now=100
local queue,attempts,sent={},{},{}
local selected=13
local blocked=scenario=="blocked"
local secret={}
function issecretvalue(v)return v==secret end
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
function GetNumSubgroupMembers()return 1 end
function IsInRaid()return false end
function IsInGroup()return true end
function IsInInstance()return false,"none" end
function InCombatLockdown()return false end
function UnitGUID(unit)return unit=="player" and "Player-1-AAAA" or unit=="party1" and "Player-1-BBBB" end
function UnitFullName(unit)return unit=="player" and "Rankor" or "Mira","Realm" end
function GetUnitName(unit)return unit=="player" and "Rankor-Realm" or "Mira-Realm" end
function GetNormalizedRealmName()return "Realm"end
function UnitIsVisible()return true end
function UnitIsConnected()return true end
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return false end,
 InChatMessagingLockdown=function()return false end,RegisterAddonMessagePrefix=function()return 0 end,
 IsAddonMessagePrefixRegistered=function()return true end,
 SendAddonMessage=function(prefix,payload,channel)
   assert(prefix=="NQTShare1" and channel=="PARTY" and selected==12)
   sent[#sent+1]=payload;return 0
 end }
C_QuestLog.IsOnQuest=function(q)return q==12 or q==13 end
C_QuestLog.IsPushableQuest=function(q)return q==12 end
C_QuestLog.IsUnitOnQuest=function(u,q)return false end
C_QuestLog.GetSelectedQuest=function()return selected end
C_QuestLog.SetSelectedQuest=function(q)selected=q end
C_QuestLog.GetLogIndexForQuestID=function(q) for i,r in ipairs(entries)do if r.questID==q then return i end end end
function QuestLogPushQuest()
 assert(selected==12)
 assert(#sent==1 and sent[1]:match("^O:12:"),"no Nexus intent before actual native push")
 attempts[#attempts+1]=selected
 if blocked then error("native blocked")end
end
C_Timer={After=function(delay,fn)queue[#queue+1]={at=now+delay,fn=fn}end,NewTicker=function()return {Cancel=function()end}end}
local function drain()
 for i=1,40 do
  if #queue==0 then return end
  table.sort(queue,function(a,b)return a.at<b.at end)
  local row=table.remove(queue,1);now=row.at;row.fn()
 end
 error("timer loop")
end
DEFAULT_CHAT_FRAME={AddMessage=function(self,m)print(m)end}
assert(loadfile(candidate.."/NQT/NexusSharedQuests.lua"))("NQT",AT)
AT.InitNexusSharedQuests()
AT.InitQuestHUD();drain()
AT.RefreshQuestHUD();drain()
if scenario=="menu" then
 local function node()
  local n={entries={}}
  function n:CreateTitle(t)self.title=t end
  function n:CreateButton(label,click)local r=node();r.click=click;self.entries[label]=r;return r end
  function n:CreateCheckbox(label,checked,click)local r=self:CreateButton(label,click);r.checked=checked;return r end
  function n:CreateDivider()end
  function n:SetEnabled()end
  function n:SetTooltip()end
  return n
 end
 local opened
 MenuUtil={CreateContextMenu=function(o,build)opened=node();build(o,opened)end}
 assert(loadfile(candidate.."/NQT/QuestMenu.lua"))("NQT",AT)
 AT.IsQuestExcluded=function()return false end;AT.GetTrackingOrderCount=function()return 0 end;local row=assert(find("Acquired in Stranglethorn"),"Nexus quest row missing")
 AT.OpenRankQuestMenu(row,12,{failed=function()return false end})
 local entry=assert(opened and opened.entries["Share Quest"],"Nexus context menu missing")
 entry.click()
else
 local arrow
 for _,texture in ipairs(textures)do
  if texture.texture and tostring(texture.texture):find("ShareArrow.tga",1,true) and not (texture.parent.parent and texture.parent.parent.partyShareButtons) then arrow=texture.parent end
 end
 assert(arrow,"actual Nexus share button missing")
 for _,o in ipairs(objs)do if o.parent==arrow.parent and o.scripts.OnDragStart and o.scripts.OnMouseDown and o.scripts.OnMouseUp then header=o;break end end;assert(header);header.mouseOver=true;clickHeader();assert(arrow:IsVisible());arrow.scripts.OnClick(arrow,"LeftButton")
 local button=assert(find("Share All Quests"),"actual Nexus share menu item missing")
 assert(button:IsVisible());button.scripts.OnClick(button,"LeftButton");drain()
end
assert(#attempts==1 and selected==13,"actual push count or restored native quest selection incorrect")
assert(sent[1]:match("^O:12:%d+%.%d+:Player%-1%-AAAA:Player%-1%-BBBB$"),sent[1])
if blocked then assert(#sent==2 and sent[2]=="C"..sent[1]:sub(2),"no cancellation after native refusal")
else assert(#sent==1)end
print("PASS actual public Nexus sender UI",scenario,table.concat(sent," | "))

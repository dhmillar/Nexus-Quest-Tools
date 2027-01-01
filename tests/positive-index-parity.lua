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

local root,candidate,mode=...
local now=100
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619","",16001 end
function IsInInstance()return true,"party"end
function GetInstanceInfo()return "Deadmines","party",1,"Normal",5,false,false,36 end
function InCombatLockdown()return false end
function IsIndoors()return true end
function UnitClass()return "Druid","DRUID",11 end
function UnitGUID()return "Player-0-ABC"end
function UnitFactionGroup()return "Horde" end
local opaque={}
function issecretvalue(v)return rawequal(v,opaque)end
local counts={map=0,children=0,raid=0,quest=0,redraw=0}
map=500
local state=(mode=="positive-parity" or mode=="raid-parity") and "positive" or "empty"
if mode=="positive-parity" or mode=="raid-parity" then entries[1].title="Known Dungeon" end
C_Map.GetMapInfo=function(i)
 counts.map=counts.map+1
 if i==500 or i==501 then return {mapID=i,mapType=4,name="Deadmines",parentMapID=700} end
 if i==700 then return {mapID=i,mapType=2,name="Regional chart"} end
 if i==600 then return {mapID=i,mapType=4,name="Known Dungeon",parentMapID=700} end
 if i==601 then return {mapID=i,mapType=3,name="Known Zone",parentMapID=map} end
end
local function mapChildren(root,kind,deep)
 counts.children=counts.children+1
 if state=="error" then error("cold provider refused")end
 if state=="opaque" then return opaque end
 if state=="nil" then return nil end
 if state=="positive" then return {C_Map.GetMapInfo(kind==4 and 600 or 601)} end
 return {}
end
C_Map.GetMapChildrenInfo=mapChildren
EJ_GetInstanceByIndex=function(i,raid)counts.raid=counts.raid+1;if i<=50 then return i,(mode=="raid-parity" and i==1) and "Known Dungeon" or ("Raid "..i) end end
local getInfo=C_QuestLog.GetInfo
C_QuestLog.GetInfo=function(i)counts.quest=counts.quest+1;return getInfo(i)end
function AT.PerfBegin()return os.clock()end
function AT.PerfEnd(label,started)if label=="Nexus Quest redraw" then counts.redraw=counts.redraw+1 end end
local originalCreate=CreateFrame
function CreateFrame(...)
 local f=originalCreate(...)
 function f:GetScript(k)return self.scripts[k]end
 function f:IsForbidden()return false end
 function f:IsProtected()return false end
 function f:CanBeAccessedInContext()return true end
 function f:IsEventRegistered(k)return self.registeredEvents and self.registeredEvents[k]==true or false end
 function f:UnregisterEvent(k)if self.registeredEvents then self.registeredEvents[k]=nil end end
 return f
end
local timers={}
local function add(delay,fn,repeatEvery)
 local t={when=now+delay,fn=fn,repeatEvery=repeatEvery}
 function t:Cancel()self.cancel=true end
 timers[#timers+1]=t;return t
end
C_Timer={After=function(d,f)return add(d,f)end,NewTimer=function(d,f)return add(d,f)end,NewTicker=function(d,f)return add(d,f,d)end}
local function advance(dt)
 now=now+dt
 for i=#timers,1,-1 do
  local t=timers[i]
  if t.cancel then table.remove(timers,i)
  elseif now>=t.when then
   if t.repeatEvery then t.when=now+t.repeatEvery else table.remove(timers,i)end
   t.fn()
  end
 end
end
assert(loadfile(root.."/NQT/DungeonCatalog.lua"))("NQT",AT)
assert(loadfile(candidate or root.."/NQT/QuestHUD.lua"))("NQT",AT)
AT.InitQuestHUD()
local watch
for _,f in ipairs(objs)do if f.scripts.OnEvent and f.registeredEvents and f.registeredEvents.QUEST_LOG_UPDATE then watch=f end end
assert(watch,"actual registered HUD watcher")
local function pulse(event)
 assert(watch.registeredEvents[event],"event not registered "..event)
 watch.scripts.OnEvent(watch,event);advance(.2)
end
advance(.3);assert(objs[1].shown,"initial HUD not shown")
local function snapshot()return {map=counts.map,children=counts.children,raid=counts.raid,quest=counts.quest,redraw=counts.redraw}end
local function delta(old)return {map=counts.map-old.map,children=counts.children-old.children,raid=counts.raid-old.raid,quest=counts.quest-old.quest,redraw=counts.redraw-old.redraw}end
local function assertFresh(event,msg)
 local a=counts.children;pulse(event);assert(counts.children>a,msg)
end
if mode=="positive-parity" or mode=="raid-parity" then
 local data=AT.BuildQuestHUDModel(nil,nil,map,false,false,false,false)
 local function stable(x)
  if type(x)~="table" then return tostring(x) end
  local keys={};for k in pairs(x) do keys[#keys+1]=k end
  table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
  local out={}
  for _,k in ipairs(keys) do
   if type(x[k])~="function" then out[#out+1]=tostring(k).."="..stable(x[k]) end
  end
  return "{"..table.concat(out,",").."}"
 end
 local out={rows=stable(data.rows),dungeons=stable(data.dungeons),zones=stable(data.zones),classQuests=stable(data.classQuests),queries=counts.raid}
 assert(data.rows[11] and data.rows[15],"expected held quest rows")
 if mode=="positive-parity" then assert(data.dungeons["Known Dungeon"] and data.dungeons["Known Dungeon"].rows[11],"positive native dungeon membership missing")
 else assert(not data.dungeons["Known Dungeon"],"ordinary raid exclusion failed") end
 return out
elseif mode=="churn" then
 local initial=snapshot()
 collectgarbage("collect")
 local heap0=collectgarbage("count")
 collectgarbage("stop");local t0=os.clock()
 for i=1,1500 do pulse("QUEST_LOG_UPDATE")end
 local elapsed=os.clock()-t0
 local heapBurst=collectgarbage("count")-heap0
 collectgarbage("restart");collectgarbage("collect")
 local retained=collectgarbage("count")-heap0
 local result=delta(initial);result.wallSeconds=elapsed;result.heapBurstKB=heapBurst;result.retainedKB=retained
 return result
elseif mode=="ttl" then
 local before=counts.children;state="positive"
 pulse("QUEST_LOG_UPDATE")
 assert(counts.children==before,"ordinary empty should coalesce native index read through existing TTL")
 advance(5.1)
 assertFresh("QUEST_LOG_UPDATE","positive data must be refetched when TTL expires")
 local after=counts.children;pulse("QUEST_LOG_UPDATE");assert(counts.children==after,"positive results retained with existing index behavior")
 return "PASS ordinary empty -> positive after 5s TTL"
elseif mode=="provider" then
 C_Map.GetMapChildrenInfo=function(...)return mapChildren(...)end
 assertFresh("QUEST_LOG_UPDATE","changed map-child provider must wake immediate new read")
 local before=counts.children;pulse("QUEST_LOG_UPDATE");assert(counts.children==before)
 local old=C_Map.GetMapInfo;C_Map.GetMapInfo=function(i)return old(i)end
 assertFresh("QUEST_LOG_UPDATE","changed map identity provider must wake immediately")
 return "PASS native provider function identity invalidation"
elseif mode=="zone" then
 assertFresh("ZONE_CHANGED_NEW_AREA","zone event must immediately retire empty receipt")
 assertFresh("PLAYER_MAP_CHANGED","native map-change event must immediately retire empty receipt")
 assertFresh("ZONE_CHANGED","native zone-change event must immediately retire empty receipt")
 map=501;assertFresh("QUEST_LOG_UPDATE","different positive root must immediately retire empty receipt")
 assertFresh("PLAYER_ENTERING_WORLD","world transition must immediately retire empty receipt")
 return "PASS native root and lifecycle event invalidation"
elseif mode=="clock" then
 local old=GetTime;GetTime=function()return old()end
 assertFresh("QUEST_LOG_UPDATE","clock provider replacement must invalidate old negative receipt")
 local before=counts.children;pulse("QUEST_LOG_UPDATE");assert(counts.children==before)
 now=now-30
 AT.RefreshQuestHUD()
 assert(counts.children>before,"monotonic clock rollback must invalidate old negative receipt")
 return "PASS clock identity/rollback invalidation"
elseif mode=="reentrant" then
 local old=C_Map.GetMapChildrenInfo;local ran=false
 C_Map.GetMapChildrenInfo=function(...)
  if not ran then
   ran=true;watch.scripts.OnEvent(watch,"ZONE_CHANGED_NEW_AREA")
  end
  return old(...)
 end
 assertFresh("QUEST_LOG_UPDATE","new reader triggered reentrant zone event")
 assert(ran)
 local before=counts.children;pulse("QUEST_LOG_UPDATE")
 assert(counts.children>before,"reentrant zone event must not leave pre-event negative cache")
 return "PASS reentrant native invalidation"
elseif mode=="error" or mode=="opaque" or mode=="nil" then
 state=mode; C_Map.GetMapChildrenInfo=function(...)return mapChildren(...)end
 local before=counts.children;for i=1,5 do pulse("QUEST_LOG_UPDATE")end
 assert(counts.children-before==10,"unreadable provider result must not be cached")
 state="positive";assertFresh("QUEST_LOG_UPDATE","valid native data must recover without TTL wait")
 return "PASS "..mode.." not cached and valid recovery"
end
error("unknown mode")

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
function IsInInstance()return false,"none" end
function InCombatLockdown()return false end
function IsIndoors()return false end
function UnitClass()return "Druid","DRUID",11 end
function UnitGUID()return "Player-0-ABC"end
function UnitFactionGroup()return "Horde" end
function UnitLevel()return 35 end
local opaque={}
function issecretvalue(v)return rawequal(v,opaque)end
local reads={}
GetQuestLogRewardXP=function(q)reads[q]=(reads[q] or 0)+1;return xpRewards[q]end
local counts={quest=0,redraw=0}
local getInfo=C_QuestLog.GetInfo
C_QuestLog.GetInfo=function(i)counts.quest=counts.quest+1;return getInfo(i)end
C_QuestLog.IsOnQuest=function(q)for _,r in ipairs(entries)do if r.questID==q and not r.isHidden then return true end end return false end
C_QuestLog.GetQuestUiMapID=function(q)return (q==12 or q==13 or q==11 or q==18) and 2 or 1 end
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

local function branch(prefix)
 for _,o in ipairs(objs)do
  if o:IsShown() and o.label and o.total and o.label.text and o.label.text:find(prefix,1,true) then return o end
 end
end
local function inspect()
 for _,o in ipairs(objs)do
  if o:IsShown() and o.label and o.total then print("BRANCH",o.label.text,o.total.text,o.w) end
 end
 for _,o in ipairs(objs)do
  if o:IsShown() and o.title and o.xp then print("ROW",o.qid,o.title.text,o.xp.text,o.partyOnly)end
 end
end
if mode=="perf" then
 local a=counts.quest;local r=counts.redraw;reads={}
 AT.RefreshQuestHUD()
 local calls=0;for _,n in pairs(reads)do calls=calls+n end
 return counts.quest-a,counts.redraw-r,calls
end
inspect()
local b=assert(branch("In Progress"))
assert(b.countText and b.countText.text=="1" and b.total.text=="999 XP",
    "RED: category still shows count on right instead of XP")
local done=assert(branch("Completed"));assert(done.countText.text=="1" and done.total.text=="1k XP")
assert(b.countText.anchor[1]=="LEFT" and b.countText.anchor[2]==b.label and b.countText.anchor[3]=="RIGHT")
print("PASS initial real categorized HUD header count and exact current reward total")
local function visibleRows()
 local out={}
 for _,o in ipairs(objs)do if o:IsShown() and o.qid and o.title and o.xp then out[o.qid]=o end end
 return out
end
local function expect(name,count,xp)
 local b=assert(branch(name),name.." header missing")
 assert(b.countText and b.countText:IsShown() and b.countText.text==tostring(count),name.." count mismatch: "..tostring(b.countText and b.countText.text))
 assert(b.total.text==xp,name.." XP mismatch: "..tostring(b.total.text).." expected "..xp)
 return b
end
local function openZones()
 for _,o in ipairs(objs)do
  if o.scripts.OnMouseDown and o.scripts.OnMouseUp and o.scripts.OnDragStart and o.kind=="Frame" then header=o;break end
 end
 assert(header);header.mouseOver=true
 local z=find("Zones")
 if not z then clickHeader();z=find("Zones")end
 assert(z and z.scripts.OnClick,"Zones selector missing")
 z.scripts.OnClick(z,"LeftButton")
end
local function chooseScope(name)
 openZones()
 for _,o in ipairs(objs)do if o:IsVisible() and o.questCount and o.label.text==name then
  o.scripts.OnClick(o,"LeftButton");return
 end end
 error("scope absent "..name)
end
local function eventAll(event,...)
 for _,o in ipairs(objs)do if o.registeredEvents and o.registeredEvents[event] and o.scripts.OnEvent then o.scripts.OnEvent(o,event,...)end end
 advance(.25)
end

if mode=="opaque-invalid" then
 xpRewards[15]=opaque;C_QuestLog.GetQuestRewardXP=function(q)if q==15 then return 0 end end
 AT.RefreshQuestHUD();expect("In Progress",1,"0 XP")
 C_QuestLog.GetQuestRewardXP=function()return opaque end
 AT.RefreshQuestHUD();expect("In Progress",1,"— XP")
 for _,v in ipairs({-1,1.5,2147483648,math.huge,0/0}) do
  xpRewards[15]=v;AT.RefreshQuestHUD();expect("In Progress",1,"— XP")
 end
 print("PASS zero fallback, opaque invalid and no fabricated XP")
elseif mode=="native-event" then
 xpRewards[15]=1675;eventAll("QUEST_LOG_UPDATE");expect("In Progress",1,"1.7k XP")
 xpRewards[15]=875;eventAll("QUEST_LOG_UPDATE");expect("In Progress",1,"875 XP")
 print("PASS native quest-log event repaints changed reward without manual refresh")
elseif mode=="partial-zero" then
 chooseScope("All Zones")
 for q in pairs(xpRewards)do if q~=16 then xpRewards[q]=nil end end
 xpRewards[15]=0;AT.RefreshQuestHUD()
 local h=assert(branch("In Progress"));assert(h.total.text=="0+ XP",h.total.text)
 xpRewards[15]=nil;AT.RefreshQuestHUD();assert(branch("In Progress").total.text=="— XP")
 print("PASS known zero plus unknown versus all unknown")
elseif mode=="raw-not-rounded" then
 chooseScope("All Zones")
 local held=visibleRows();local count=0;local sum=0
 for q in pairs(held)do if q~=16 then xpRewards[q]=1049;count=count+1;sum=sum+1049 end end
 AT.RefreshQuestHUD()
 local b=assert(branch("In Progress"));local expected=tostring(math.floor(sum/1000*10+.5)/10).."k XP"
 assert(b.total.text==expected and b.countText.text==tostring(count),b.total.text.." expected "..expected)
 print("PASS exact raw reward sum, not sum of individually rounded labels")
elseif mode=="duplicate-log" then
 chooseScope("All Zones")
 local b=assert(branch("In Progress"));local count,total=b.countText.text,b.total.text
 entries[#entries+1]={questID=15,title="No NPC metadata"};reads={}
 eventAll("QUEST_LOG_UPDATE")
 b=assert(branch("In Progress"));assert(b.countText.text==count and b.total.text==total)
 for q,n in pairs(reads)do assert(n<=1,"duplicate native reward read "..q)end
 print("PASS duplicate native log receipt leaves category and subtotal unique")
elseif mode=="filter-native-reads" then
 chooseScope("All Zones");reads={}
 for _,o in ipairs(objs)do if o.kind=="EditBox" and o.scripts.OnTextChanged then o:SetText("No NPC metadata");break end end
 expect("In Progress",1,"999 XP")
 assert(reads[15]==1,reads[15])
 for q,n in pairs(reads)do assert(q==15,"queried filtered out quest "..q)end
 print("PASS filtered namespace only queries displayed owned row")
elseif mode=="long-nested" then
 names[2]="Extremely long localized jungle province title with nested dungeon names and lengthy descriptors"
 eventAll("ZONE_CHANGED_NEW_AREA")
 chooseScope("All Zones");AT.db.questHUDFontOffset=5;AT.RefreshQuestHUD()
 local seen=0
 for _,o in ipairs(objs)do if o:IsShown() and o.label and o.countText and o.total and o.countText:IsShown() then
  assert(9+o.label.w+4+o.countText.w<=o.w-8-o.total.w-7,"overlap")
  assert(o.countText.anchor[2]==o.label and o.total.anchor[1]=="RIGHT")
  if o.label.text:find("Extremely",1,true)then seen=seen+1 end
 end end
 assert(seen>0,"long nested category not visible")
 print("PASS long localized nested label, right reward and adjacent count at max font")
elseif mode=="party-only" then
 AT.IsQuestPartyProgressActive=function()return true end
 AT.GetQuestPartySnapshot=function(q)if q==16 then return {pending=true,rows={},members={}}end end
 AT.RefreshQuestHUD()
 for i=#entries,1,-1 do if entries[i].questID==16 or entries[i].questID==15 then table.remove(entries,i)end end
 reads={};eventAll("QUEST_TURNED_IN",16)
 local retained=assert(visibleRows()[16]);assert(retained.partyOnly)
 expect("In Progress",1,"— XP");assert(not reads[16])
 print("PASS party-only category count with no current-character reward")
else error("unknown independent scenario "..mode)end

-- Reproduces the real installed OpenMap's Draw -> pin:OnClick path without opening WoW.
local root=os.getenv("NQT_OPENMAP_ROOT")
local no=function()end
local frames,timers={},{}
local F={}
F.__index=F
F.SetSize=no
function F:SetShown(v) self.shown=v end
function F:SetScript(k,v) self.scripts[k]=v end
function F:HookScript(k,v) self.scripts[k]=v end
function F:RegisterEvent() end
function F:Hide() self.shown=false end
function F:Show() self.shown=true end
function F:IsShown() return self.shown end
function F:CreateTexture() return setmetatable({scripts={},SetPoint=no,SetSize=no,SetVertexColor=no},F) end
function CreateFrame() local f=setmetatable({scripts={},shown=true},F);frames[#frames+1]=f;return f end
function hooksecurefunc(obj,method,after)
 if type(obj)=="string" then return hooksecurefunc(_G,obj,method) end
 local before=assert(obj[method])
 obj[method]=function(...) local r={before(...)};after(...);return unpack(r) end
end
function wipe(t) for k in pairs(t) do t[k]=nil end end
local combat,modifier=false,false
function InCombatLockdown()return combat end
function IsControlKeyDown()return modifier end
C_Timer={After=function(_,f)timers[#timers+1]=f end}
local function drain()
 local n=0
 while #timers>0 do n=n+1;assert(n<32);table.remove(timers,1)() end
end
Enum={UIMapType={Zone=3,Continent=2}}
WorldMapFrame={IsShown=function()return true end,GetMapID=function()return 20 end,HookScript=no,OnMapChanged=no}
function WorldMapFrame:EnumeratePinsByTemplate() return function() end end
C_Map={GetMapChildrenInfo=function() return {{mapID=21}} end,GetMapInfo=function()return {mapType=3} end}
local offered,held,ready,watched=7650,true,false,false
local native,sets,watches,clear,glides,refresh=0,0,0,0,0,0
C_QuestLog={
 GetQuestsOnMap=function(id) if id==21 then return {{questID=offered,x=.4,y=.5}} end return {} end,
 IsOnQuest=function(id)return id==offered and held end,
 IsComplete=function(id)return id==offered and ready end,
 ReadyForTurnIn=function(id)return id==offered and ready end,
 GetQuestWatchType=function(id)if id==offered and watched then return 1 end end,
 AddQuestWatch=function() watches=watches+1;error("do not write Blizzard's quest watch")end,
 RemoveQuestWatch=function() clear=clear+1;error("do not remove watches")end,
 GetNumQuestLogEntries=function()return 0 end,
}
C_SuperTrack={
 GetSuperTrackedQuestID=function()return native end,
 SetSuperTrackedQuestID=function(id)native=id;sets=sets+1 end,
}
local pools={}
local reuse
local S={
 WORLD=947,
 IsBuilt=function()return true end,
 Rect=function()return 0,1,0,1 end,
 Look=no,
 GlideToWorld=function()glides=glides+1 end,
 SetPinSetOn=no,
 ClearPinSet=function(set) set.pins={} end,
 PinSet=function(k) pools[k]={pins={}};return pools[k] end,
 GetPinSet=function(k)return pools[k] end,
 AddPin=function(set,u,v,_,data)
  local p=reuse or CreateFrame()
  p.Icon,p.Highlight=p.Icon or p:CreateTexture(),p.Highlight or p:CreateTexture()
  p.u,p.v,p.data,p.OnClick=u,v,data,nil
  set.pins[#set.pins+1]=p
  return p
 end,
}
local addon={
 IsStitched=function()return true end,
 HostMap=function()return 20 end,
 ToWorld=function(_,x,y) return x,y end,
 defaults={},
 db={},
}
local ns={MapStitch=S,GetModule=function(_,name)assert(name=="worldmap");return addon end,L={},
 OutOfCombat=function(_,f)if not combat then f() end end}
OpenMap=ns
 if root then
  assert(loadfile(root.."/API.lua"))("OpenMap",ns)
  assert(loadfile(root.."/Map/Quests.lua"))("OpenMap",ns)
  print("Loaded installed OpenMap API and quest-pin module: "..root)
 else
  -- Self-contained contract for release QA machines without optional OpenMap.
  OpenMapAPI={major=1,version=5,IsStitched=addon.IsStitched}
  local frame=CreateFrame()
  local set=S.PinSet("quests")
  function addon:SetupQuests() end
  function addon:RefreshQuests()
   frame:SetScript("OnUpdate",function()
    S.ClearPinSet(set)
    local p=S.AddPin(set,.4,.5,{}, {id=offered})
    p.OnClick=function(self)
     local id=self.data.id
     if C_QuestLog.GetQuestWatchType(id) then ns.OutOfCombat("quest",function() C_SuperTrack.SetSuperTrackedQuestID(id) end) end
     S.GlideToWorld(self.u,self.v)
    end
   end)
  end
 end
assert(OpenMapAPI.major==1 and (OpenMapAPI.version==5 or OpenMapAPI.version==6))
local reader=frames[1]
addon:SetupQuests(WorldMapFrame)
local AT={db={enabled=true,questHUDEnabled=false,autoFocus=true},char={},RefreshQuestRoute=function() refresh=refresh+1 end}
local nqt=os.getenv("NQT_ADDON_ROOT") or "NQT"
assert(loadfile(nqt.."/Quests.lua"))("NQT",AT)
assert(loadfile(nqt.."/QuestMenu.lua"))("NQT",AT)
AT.InitQuestMenus()
local function draw()
 addon:RefreshQuests()
 reader.scripts.OnUpdate(reader)
 drain()
end
draw()
local p=assert(S.GetPinSet("quests").pins[1])
modifier=true;p:OnClick();drain()
assert(not AT.GetQuestNavigationID(),"modifier must not switch the route")
modifier=false
p:OnClick();drain()
assert(AT.GetQuestNavigationID()==7650,"accepted OpenMap stitched quest click lost NQT tracking")
assert(watches==0 and clear==0 and sets==0 and glides==2,"unwatched quest uses local GPS only, original OpenMap zoom preserved")
AT.RefreshQuests()
assert(AT.GetQuestNavigationID()==7650 and watches==0 and clear==0,"automatic refresh must not create or remove the OpenMap watch")
offered=7651;watched=true;reuse=p
draw()
p:OnClick();drain()
assert(AT.GetQuestNavigationID()==7651 and native==7651 and sets==1,"recycled pin uses current quest, existing watch uses unmodified native focus")
combat=true;offered=7652;watched=false;draw()
p:OnClick();drain()
assert(AT.GetQuestNavigationID()~=7652,"combat click must not change local route")
combat=false; held=false
p:OnClick();drain()
assert(AT.GetQuestNavigationID()~=7652,"unknown/unheld quest must not be focused")
held=true;AT.db.enabled=false
p:OnClick();drain()
assert(AT.GetQuestNavigationID()~=7652 and watches==0 and clear==0)
AT.db.enabled=true
local knownAPI=OpenMapAPI.version
OpenMapAPI.version=7
offered,watched,held,reuse=7654,false,true,nil
draw()
assert(S.GetPinSet("quests").pins[1]):OnClick();drain()
assert(AT.GetQuestNavigationID()~=7654 and watches==0 and clear==0,"untested API major/minor cannot attach a new click hook")
OpenMapAPI.version=knownAPI
print("PASS OpenMap pin drawing/click callback: held manual GPS, ownership and compatibility preserved")


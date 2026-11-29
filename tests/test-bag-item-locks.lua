local AT={db={enabled=true,bagItemLocks=true},char={}}
local ctrl,shift,alt,inCombat=false,false,false,false
local bank,visible={},{true}
local ids={[0]={[1]="Item-6-1",[2]="Item-6-2"},[1]={[1]="Item-6-3"}}
local region={}
function region:SetSize(w,h)self.w,self.h=w,h end
function region:SetPoint(...) self.pt={...} end
function region:SetTexture(path) self.texture=path end
function region:SetVertexColor(r,g,b)self.rgb={r,g,b} end
local function bag(b,i)
 return {GetBagID=function()return b end,GetID=function()return i end,
         IsVisible=function()return visible[1] end,GetFrameLevel=function()return 5 end}
end
local first,second,moved,custom=bag(0,1),bag(0,2),bag(1,1),bag(1,2)
local bankSlot=bag(-1,1)
ids[1][2]="Item-6-custom"
local bagFrame={IsVisible=function()return visible[1] end,EnumerateValidItems=function()
 return ipairs({first,second,bankSlot})
end}
ContainerFrameCombinedBags=bagFrame
ContainerFrame1={IsVisible=function()return visible[1] end,EnumerateValidItems=function()return ipairs({moved})end}
EnhanceQoL={Bags={variables={state={itemButtonsByBag={[1]={[2]=custom}}}}}}
ItemLocation={CreateFromBagAndSlot=function(self,b,i)assert(self==ItemLocation);return {b=b,i=i}end}
C_Item={GetItemGUID=function(p)return ids[p.b] and ids[p.b][p.i] end}
IsControlKeyDown=function()return ctrl end
IsShiftKeyDown=function()return shift end
IsAltKeyDown=function()return alt end
InCombatLockdown=function()return inCombat end
CursorHasItem=function()return false end
SpellIsTargeting=function()return false end
local timer={}
C_Timer={After=function(_,f)timer[#timer+1]=f end}
local function tick()
 local current=timer;timer={}
 for _,f in ipairs(current) do f() end
end
hooksecurefunc=function(obj,name,hook)
 local prev=obj[name]
 obj[name]=function(...) prev(...);hook(...) end
end
local frames={}
function CreateFrame(_,_,parent)
 local f={p=parent,shown=false,handlers={}}
 function f:Hide()self.shown=false end
 function f:Show()self.shown=true end
 function f:SetAllPoints(p)assert(p==parent)end
 function f:SetFrameLevel(n)self.layer=n end
 function f:EnableMouse(v)self.mouse=v end
 function f:RegisterForClicks(...) self.clicks={...} end
 function f:RegisterForDrag(...) self.drags={...} end
 function f:SetScript(name,fn) self.handlers[name]=fn end
 function f:SetPassThroughButtons(...) self.pass={...} end
 function f:CreateTexture()
   self.art=setmetatable({}, {__index=region})
   return self.art
 end
 function f:RegisterEvent(e) end
 frames[#frames+1]=f
 return f
end
local function event(e,param)frames[1].handlers.OnEvent(frames[1],e,param)end
local function active(slot)
 for _,f in ipairs(frames) do if f.p==slot and f.shown then return f end end
end
assert(loadfile("NQT/BagItemLocks.lua"))("NQT",AT)
AT.InitBagItemLocks()
assert(not active(first) and #frames==1)
ctrl=true;event("MODIFIER_STATE_CHANGED","LCTRL")
local capture=assert(active(first))
assert(capture.pass[1]=="LeftButton" and not capture.art and not active(bankSlot))
capture.handlers.OnClick(capture,"RightButton")
local shield=assert(active(first))
assert(shield.art.w==23 and shield.art.h==23 and shield.art.pt[1]=="TOPRIGHT" and shield.art.pt[2]==shield
    and shield.art.pt[3]=="TOPRIGHT" and shield.art.pt[4]==-1 and shield.art.pt[5]==-1
    and shield.art.texture:match("ItemLockRed%.tga$"))
ctrl=false;event("MODIFIER_STATE_CHANGED","LCTRL")
assert(active(first)==shield and not active(second))
local tooltipLines={}
GameTooltip={
    SetOwner=function(self,owner) self.owner=owner;tooltipLines={} end,
    SetBagItem=function(self,b,i) self.b,self.i=b,i end,
    AddLine=function(_,line) tooltipLines[#tooltipLines+1]=line end,
    Show=function(self) self.shown=true end,
    Hide=function(self) self.shown=false end,
    IsOwned=function(self,owner) return self.owner==owner end,
}
shield.handlers.OnEnter(shield)
assert(GameTooltip.shown and GameTooltip.b==0 and GameTooltip.i==1)
assert(tooltipLines[1]=="|T"..shield.art.texture..":16:16:0:0|t Locked")
assert(tooltipLines[2]=="Ctrl-right-click to unlock." and #tooltipLines==3)
shield.handlers.OnLeave(shield)
assert(not GameTooltip.shown)
shield.handlers.OnClick(shield,"RightButton");shield.handlers.OnDragStart(shield);shield.handlers.OnReceiveDrag(shield)
assert(AT.char.lockedBagItemGUIDs["Item-6-1"] and not AT.char.lockedBagItemGUIDs["Item-6-2"])
ids[0][1],ids[1][1]=ids[1][1],ids[0][1]
event("BAG_UPDATE_DELAYED")
assert(not active(first) and active(moved).art,"guid, not slot or name")
ctrl=true;shift=true;event("MODIFIER_STATE_CHANGED","LCTRL")
local movedShield=active(moved)
movedShield.handlers.OnClick(movedShield,"RightButton")
assert(active(moved)==movedShield and AT.char.lockedBagItemGUIDs["Item-6-1"])
shift=false;event("MODIFIER_STATE_CHANGED","LCTRL")
movedShield.handlers.OnClick(movedShield,"RightButton")
assert(not AT.char.lockedBagItemGUIDs["Item-6-1"] and not active(moved).art)
local unlocked=active(moved)
unlocked.handlers.OnEnter(unlocked)
assert(#tooltipLines==1 and tooltipLines[1]=="Ctrl-right-click to lock this item.")
unlocked.handlers.OnLeave(unlocked)
GameTooltip=nil
local eq=active(custom);assert(eq and not eq.art)
eq.handlers.OnClick(eq,"RightButton")
assert(active(custom).art and AT.char.lockedBagItemGUIDs["Item-6-custom"])
visible[1]=false;event("BAG_CLOSED")
assert(not active(custom))
ctrl=false;visible[1]=true;event("BAG_OPEN")
assert(active(custom).art)
AT.db.bagItemLocks=false;AT.RefreshBagItemLocks()
assert(not active(custom) and AT.char.lockedBagItemGUIDs["Item-6-custom"],"opt-out is non-destructive")
-- Custom layout can materialize after the native bag events, with Ctrl
-- already held. The second refresh can also see updated modifier state.
AT.db.bagItemLocks=true
ctrl=false;event("MODIFIER_STATE_CHANGED","LCTRL")
ctrl=true;tick()
assert(active(first),"catches Ctrl after client updates state")
local late=bag(1,3)
local eqcore={AssignStableButtonsToLayout=function()
 EnhanceQoL.Bags.variables.state.itemButtonsByBag[1][3]=late
end}
EnhanceQoL.Bags.Core=eqcore
event("ADDON_LOADED","EnhanceQoLBags")
C_Container={HasContainerItem=function(b,i)return (ids[b] and ids[b][i]~=nil) or (b==1 and i==3) end}
eqcore.AssignStableButtonsToLayout();tick()
local pending=assert(active(late),"capture does not let an early click sell an occupied slot with no GUID")
pending.handlers.OnClick(pending,"RightButton")
assert(not active(late).art,"never tags a substitute when identity is unavailable")
ids[1][3]="Item-6-late"
pending.handlers.OnClick(pending,"RightButton")
local lock=assert(active(late))
assert(lock.art and not lock.pass and lock.drags[1]=="LeftButton")
ctrl=false;event("MODIFIER_STATE_CHANGED","LCTRL");tick()
assert(active(late)==lock,"ordinary vendor click and drag stay shielded after Ctrl release")
local bgr,cached,bankBgr=bag(3,4),bag(3,5),bag(3,6)
ids[3]={[4]="Item-6-bgr",[5]="Item-6-cache",[6]="Item-6-bank"}
local function view(button,isLive)
 local v={isLive=isLive,IsVisible=function()return true end,OnFinished=function()end}
 v.liveItemButtonPool={EnumerateActive=function()return next,{[button]=true},nil end}
 return v
end
local liveView=view(bgr,true)
Baganator={API={Skins={GetAllFrames=function()return {
 {regionType="ButtonFrame",tags={"backpack"},region=liveView},
 {regionType="ButtonFrame",tags={"bank"},region=view(bankBgr,true)},
 {regionType="ButtonFrame",tags={"backpack"},region=view(cached,false)},
} end}}}
event("ADDON_LOADED","Baganator")
ctrl=true;event("MODIFIER_STATE_CHANGED","LCTRL")
local b=assert(active(bgr),"Baganator live category item gets the lock input")
assert(not active(cached) and not active(bankBgr))
b.handlers.OnClick(b,"RightButton")
local bShield=assert(active(bgr))
assert(bShield.art)
ctrl=false;event("MODIFIER_STATE_CHANGED","LCTRL");tick()
local oldHas=C_Container.HasContainerItem
C_Container.HasContainerItem=function(bag,i) if bag==3 and i==4 then return true end;return oldHas(bag,i) end
ids[3][4]=nil
liveView.OnFinished();tick()
assert(active(bgr)==bShield,"temporary GUID loss on occupied slot retains shield")
ids[3][4]="Item-6-bgr";event("BAG_UPDATE_DELAYED")
assert(active(bgr)==bShield,"matching item remains protected")
ids[3][4]="Item-6-replacement";event("BAG_UPDATE_DELAYED")
assert(not active(bgr) and AT.char.lockedBagItemGUIDs["Item-6-bgr"] and not AT.char.lockedBagItemGUIDs["Item-6-replacement"])
ids[3][4]="Item-6-bgr";event("BAG_UPDATE_DELAYED")
ids[3][4]=nil;C_Container.HasContainerItem=oldHas;event("BAG_UPDATE_DELAYED")
assert(not active(bgr),"known empty is never shielded")
-- Use the real quest gesture and lookup while testing the input shields.
assert(loadfile("NQT/QuestLeftovers.lua"))("NQT",AT)
local selected
AT.SearchRankQuestItem=function(q) selected=q end
C_QuestLog={GetNumQuestLogEntries=function()return 0,1 end,IsOnQuest=function(q)return q==999 end}
C_Container.GetContainerItemID=function(b,i) return b==1 and i==2 and 12345 or nil end
C_Container.GetContainerItemQuestInfo=function(b,i)
 if b==1 and i==2 then return {isQuestItem=true,isActive=true,questID=999} end
end
local lockedCustom=assert(active(custom))
shift=true;event("MODIFIER_STATE_CHANGED","LSHIFT")
assert(active(custom)==lockedCustom and not active(first))
lockedCustom.handlers.OnClick(lockedCustom,"RightButton")
assert(selected==999 and AT.char.lockedBagItemGUIDs["Item-6-custom"],"filter works on a locked item without unlocking it")
selected=nil
ctrl=true;event("MODIFIER_STATE_CHANGED","LCTRL")
lockedCustom.handlers.OnClick(lockedCustom,"RightButton")
assert(not selected and AT.char.lockedBagItemGUIDs["Item-6-custom"],"mixed modifiers trigger neither action")
ctrl=false;AT.db.bagItemLocks=false;AT.RefreshBagItemLocks()
local questShield=assert(active(custom),"quest lookup does not depend on locks setting")
assert(questShield.pass[1]=="LeftButton" and not active(first))
questShield.handlers.OnClick(questShield,"LeftButton")
questShield.handlers.OnClick(questShield,"RightButton",true)
assert(not selected)
questShield.handlers.OnClick(questShield,"RightButton",false)
assert(selected==999)
shift=false;event("MODIFIER_STATE_CHANGED","LSHIFT")
assert(not active(custom),"ordinary unlocked clicks still reach the original button")
print("PASS Shift-right quest filter, lock coexistence and unrelated item pass-through")
print("PASS Ctrl-right lock, Ctrl-left pass-through, green corner, exact GUID after a move, standard/custom slots, protected click/drag and opt-out")


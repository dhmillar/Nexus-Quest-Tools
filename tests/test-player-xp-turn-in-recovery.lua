-- Model the post-manager-animation ApplyPendingBarToShow sequence in the stock UI.
local AT={db={enabled=true,playerXPPercent=true,playerXPPercentSize=12}}
local xp,cap=30,100
local timers,events={},{}
local handler
local function hookable(o)
    o.hooks={}
    function o:HookScript(event,fn) assert(not self.hooks[event]);self.hooks[event]=fn end
    return o
end
local function visibility(o,value)
    if o.visible~=value then
        o.visible=value
        local fn=o.hooks[value and "OnShow" or "OnHide"]
        if fn then fn(o) end
    end
end
local function view(isXP)
    local n={a=.8,GetFont=function()return "stock.ttf" end,GetAlpha=function(o)return o.a end,SetAlpha=function(o,a)o.a=a end}
    local o=hookable({visible=isXP,isExpBar=isXP,IsVisible=function(self)return self.visible end})
    o.OverlayFrame={Text=n,CreateFontString=function(self)
        local label={SetPoint=function(self,_,new)self.anchor=new end,ClearAllPoints=function(self)self.anchor=nil end,SetFont=function()return true end,
        SetText=function(self,s)self.text=s end,Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end}
        self.label=label;return label
    end}
    return o,n
end
local bar,native=view(true)
local rep,repText=view(false)
local container={active=bar,bars={[1]=bar,[2]=rep},GetShownBar=function(self)return self.active end}
function container:ApplyPendingBarToShow()
    if self.pending then
        visibility(self.active,false); self.active,self.pending=self.pending,nil
        visibility(self.active,true)
    end
end
local manager={barContainers={container}}
function manager:UpdateBarsShown()end -- fade-out starts; pending bar applies later
StatusTrackingBarInfo={BarsEnum={Experience=1}}
StatusTrackingBarManager=manager
CreateFrame=function()return {RegisterEvent=function(_,e)events[e]=true end,SetScript=function(_,_,f)handler=f end}end
C_Timer={After=function(_,f)timers[#timers+1]=f end}
hooksecurefunc=function(owner,key,fn)
    local old=assert(owner[key])
    owner[key]=function(self,...)old(self,...);fn(self,...)end
end
UnitXP=function()return xp end
UnitXPMax=function()return cap end
local function drain()
    local work=timers;timers={}
    for i=1,#work do work[i]() end
end
assert(loadfile("NQT/PlayerXPBar.lua"))("NQT",AT)
AT.RefreshPlayerXPBar()
local label=bar.OverlayFrame.label
assert(label.text=="30%" and label.visible and native.a==0)
container.pending=rep
manager:UpdateBarsShown();drain()
container:ApplyPendingBarToShow()
xp=57
handler(nil,"PLAYER_XP_UPDATE","player");drain()
assert(not label.visible and native.a==.8 and repText.a==.8)
handler(nil,"QUEST_TURNED_IN",98387);drain()
-- Blizzard finishes the fade after both the XP event and NQT queued replay.
-- There is no new XP event or UpdateBarsShown call after this.
container.pending=bar
container:ApplyPendingBarToShow();drain()
assert(label.visible and label.text=="57%" and native.a==0,
    "XP label must recover after the native pending bar lands late")
-- Parent/fader visibility can change independently after the managed swap.
visibility(bar,false);drain()
assert(not label.visible and native.a==.8,"hidden XP does not retain replacement text")
visibility(bar,true);drain()
assert(label.visible and repText.a==.8)
-- If WoW replaces the native text, reuse and re-anchor the one replacement.
local other=select(2,view(false))
bar.OverlayFrame.Text=other
handler(nil,"QUEST_TURNED_IN",98387);drain()
assert(label.anchor==other and native.a==.8 and other.a==0,"moved to current text")
AT.db.playerXPPercent=false
AT.RefreshPlayerXPBar()
handler(nil,"QUEST_TURNED_IN",98387);manager:UpdateBarsShown()
visibility(bar,false);visibility(bar,true);drain()
assert(not label.visible and other.a==.8 and repText.a==.8 and #timers==0)
print("PASS XP label recovers after late native quest-reward transition without reload or background polling")

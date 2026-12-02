local AT={db={enabled=true,playerXPPercent=false,playerXPPercentSize=12}}
local xp, cap=50,100
local registered, handler, timers={},{},{}
local labels=0
local function eq(a,b,case)
    assert(a==b,case..": expected "..tostring(b)..", got "..tostring(a))
end
CreateFrame=function()
    return {RegisterEvent=function(_,e) registered[e]=true end,
        SetScript=function(_,_,f) handler=f end}
end
UnitXP=function(unit) eq(unit,"player","XP unit");return xp end
UnitXPMax=function(unit) eq(unit,"player","max unit");return cap end
issecretvalue=function(v) return v=="secret" end
C_Timer={After=function(_,f) timers[#timers+1]=f end}
local function region(alpha)
    return {alpha=alpha, GetAlpha=function(self)return self.alpha end, SetAlpha=function(self,v) self.alpha=v end,
        GetFont=function()return "test.ttf",10 end}
end
local function view(name)
    local text=region(0.8)
    local layer={Text=text,CreateFontString=function(self)
        labels=labels+1
        self.label={SetPoint=function(_,point,native)eq(point,"CENTER","anchor point");eq(native,text,"native anchor")end,
            SetFont=function(self,font,size,flags)
                eq(font,"test.ttf","original font");eq(flags,"OUTLINE","legibility")
                self.size=size;return not self.failFont
            end,
            Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end,
            SetText=function(self,value)self.text=value end}
        return self.label
    end}
    return {isExpBar=name=="xp",visible=true, IsVisible=function(self)return self.visible end, OverlayFrame=layer}
end
local trackIndex=4
local xpBar, reputation=view("xp"),view("rep")
local slot={bars={[1]=reputation,[trackIndex]=xpBar},GetShownBar=function()return xpBar end}
StatusTrackingBarInfo={BarsEnum={Experience=trackIndex}}
StatusTrackingBarManager={barContainers={slot},UpdateBarsShown=function()end}
local hooked=0
hooksecurefunc=function(owner,name,f)
    eq(owner,StatusTrackingBarManager,"manager")
    eq(name,"UpdateBarsShown","post hook")
    hooked=hooked+1
    owner.after=f
end
local loader=assert(loadfile("NQT/PlayerXPBar.lua"))
loader("NQT",AT)
eq(registered.PLAYER_XP_UPDATE,true,"updates on XP")
handler(nil,"PLAYER_LOGIN")
eq(labels,0,"disabled by default")
eq(xpBar.OverlayFrame.Text.alpha,0.8,"native untouched")
AT.db.playerXPPercent=true
AT.RefreshPlayerXPBar()
local l=xpBar.OverlayFrame.label
eq(l.text,"50%","half")
eq(l.size,12,"default size")
eq(l.visible,true,"visible")
eq(xpBar.OverlayFrame.Text.alpha,0,"native hidden")
eq(reputation.OverlayFrame.Text.alpha,0.8,"reputation untouched")
eq(hooked,1,"one manager hook")
-- Exercise the native event path at every integer across a nontrivial XP cap.
cap=12300
for expected=0,100 do
    xp=expected*123
    handler(nil,"PLAYER_XP_UPDATE","player")
    eq(l.text,expected.."%","exact XP percentage "..expected)
end
cap=10000
xp=4949;handler(nil,"PLAYER_XP_UPDATE","player");eq(l.text,"49%","fraction below rounding threshold")
xp=4950;handler(nil,"PLAYER_XP_UPDATE","player");eq(l.text,"50%","fraction at rounding threshold")
xp=9999;handler(nil,"PLAYER_XP_UPDATE","player");eq(l.text,"99%","fraction below full")
xp,cap=50,100;handler(nil,"PLAYER_XP_UPDATE","player")
xp=0;handler(nil,"PLAYER_XP_UPDATE","pet");eq(l.text,"50%","ignore pet")
handler(nil,"PLAYER_XP_UPDATE","player");eq(l.text,"0%","empty")
xp=99.9;AT.RefreshPlayerXPBar();eq(l.text,"99%","never show full early")
xp=100;AT.RefreshPlayerXPBar();eq(l.text,"100%","full")
xp=999;AT.RefreshPlayerXPBar();eq(l.text,"100%","clamp above cap")
AT.db.playerXPPercentSize=21;AT.RefreshPlayerXPBar();eq(l.size,21,"responds immediately to size")
AT.db.playerXPPercentSize=500;AT.RefreshPlayerXPBar();eq(l.size,28,"clamp invalid size")
xp="secret";AT.RefreshPlayerXPBar();eq(xpBar.OverlayFrame.Text.alpha,0.8,"restore with unavailable XP")
eq(l.visible,false,"invalid XP hides NQT")
xp,cap=30,0;AT.RefreshPlayerXPBar();eq(l.visible,false,"no XP capacity")
cap=100;AT.RefreshPlayerXPBar();eq(l.text,"30%","level up")
l.failFont=true;AT.RefreshPlayerXPBar();eq(l.visible,false,"font failure keeps native text");l.failFont=nil
xpBar.visible=false;StatusTrackingBarManager.after()
for _,t in ipairs(timers)do t()end
eq(l.visible,false,"not on hidden XP bar")
eq(xpBar.OverlayFrame.Text.alpha,0.8,"restores offscreen native text")
StatusTrackingBarManager=nil
local legacy=view("xp");legacy.isExpBar=false
MainMenuExpBar=legacy
AT.RefreshPlayerXPBar()
eq(legacy.OverlayFrame.label.text,"30%","legacy native bar")
eq(legacy.OverlayFrame.Text.alpha,0,"legacy native alpha")
AT.db.enabled=false;AT.RefreshPlayerXPBar()
eq(legacy.OverlayFrame.label.visible,false,"global disable restores stock")
eq(legacy.OverlayFrame.Text.alpha,0.8,"global disable original alpha")
eq(labels,2,"reuse one font string per XP layer")
print("PASS all 101 XP percentages 0–100, fractional rounding, native text isolation, live size and XP updates")

-- Offline native-frame fixture; does not launch WoW or read saved variables.
local overlay,root,scenario=...
local function check(b,msg) assert(b,msg) end
local AT={db={enabled=true,gathererEnabled=false,gathererRouteOverlays=false}}
local frames,regionCount,shows,hides,writes,levelWrites={},0,0,0,0,0
local secret={}
local labelRefuse,labelWrites,labelAlloc=0,0,0
local labelFailureMode="throw"
local createFailure,textFailure=0,0
local duringPoint,duringText,duringShow
issecretvalue=function(v) return v==secret end
local function frame(parent)
    local x={parent=parent,shown=true,w=1002,h=668,lines={},scripts={}}
    function x:SetAllPoints(p) self.parent=p end
    function x:EnableMouse(b) check(b==false,"overlay mouse capture") end
    function x:GetFrameLevel() return self.level or 1 end
    function x:SetFrameLevel(v) self.level=v;levelWrites=levelWrites+1 end
    function x:GetFrameStrata() return self.strata or "MEDIUM" end
    function x:SetFrameStrata(v) self.strata=v end
    function x:GetEffectiveAlpha() return (self.alpha or 1)*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
    function x:GetParent() return self.parent end
    function x:GetRect() return self.left or 0,self.bottom or 0,self.w,self.h end
    function x:GetEffectiveScale() return self.scale or 1 end
    function x:IsShown() return self.shown end
    function x:IsVisible() return self.shown end
    function x:GetWidth() return self.w end
    function x:GetHeight() return self.h end
    function x:Hide() self.shown=false end
    function x:Show() self.shown=true end
    function x:SetScript(k,f) self.scripts[k]=f end
    function x:CreateFontString()
        if createFailure>0 then createFailure=createFailure-1;return nil end
        local f={shown=true};labelAlloc=labelAlloc+1
        function f:SetTextColor()end;function f:SetShadowColor()end;function f:SetShadowOffset()end
        function f:ClearAllPoints()end
        function f:SetPoint(a,p,b,X,Y) labelWrites=labelWrites+1;if labelRefuse>0 then labelRefuse=labelRefuse-1;error("ordinary native label placement refusal")end;self.a,self.x,self.y=a,X,Y;if duringPoint then local f=duringPoint;duringPoint=nil;f() end end
        function f:SetText(t)if textFailure>0 then textFailure=textFailure-1;error("native text layout refused")end;self.text=t;if duringText then local f=duringText;duringText=nil;f()end end
        function f:Show()self.shown=true;if duringShow then local f=duringShow;duringShow=nil;f()end end;function f:Hide()self.shown=false end
        self.labels=self.labels or {};self.labels[#self.labels+1]=f;return f
    end
    function x:CreateLine(_,layer)
        check(layer=="OVERLAY","wrong line draw layer")
        regionCount=regionCount+1
        local l={shown=true}
        function l:SetColorTexture(r,g,b,a) check(g>r and g>b and a>0,"line not green");self.color={r,g,b,a} end
        function l:SetThickness(t) self.t=t end
        function l:Hide() if self.shown then hides=hides+1 end; self.shown=false end
        function l:Show() if not self.shown then shows=shows+1 end;self.shown=true end
        function l:SetStartPoint(a,p,x,y) check(p==self.owner and type(x)=="number" and type(y)=="number","anchor");self.a=a;self.x=x;self.y=y;writes=writes+1 end
        function l:SetEndPoint(a,p,x,y) check(p==self.owner and a==self.a,"end anchor");self.X=x;self.Y=y;writes=writes+1 end
        l.owner=self; self.lines[#self.lines+1]=l; return l
    end
    return x
end
CreateFrame=function(_,_,p) local f=frame(p);frames[#frames+1]=f;return f end
local current=1411
local worldID=current
local x,y=.4,.4
local chartReady=true
local inst=false
local rotate=false
local heading=0
local shape="ROUND"
local radius=140
local canvas=frame()
local playerCalls=0
WorldMapFrame=frame()
function WorldMapFrame:GetCanvas() return canvas end
function WorldMapFrame:GetMapID() return worldID end
Minimap=frame();Minimap.w=160;Minimap.h=160
C_Map={
    GetBestMapForUnit=function()return current end,
    GetMapInfo=function(id) if id==90001 then return {parentMapID=1411} end end,
    GetPlayerMapPosition=function(id,unit)
        playerCalls=playerCalls+1;check(unit=="player","non-player lookup")
        if not chartReady then return secret end
        return {GetXY=function()return x,y end}
    end,
    GetMapWorldSize=function()return 4500,3000 end,
}
C_Minimap={GetViewRadius=function()return radius end}
C_CVar={GetCVarBool=function(k)check(k=="rotateMinimap","wrong cvar");return rotate end}
GetPlayerFacing=function()return heading end
GetMinimapShape=function()return shape end
IsInInstance=function()return inst,"none" end
assert(loadfile(root.."/NQT_Database/GatherRouteData.lua"))("NQT",AT)
assert(loadfile(overlay))("NQT",AT)
AT.InitGathererRouteOverlays()
local driver=frames[1]
check(#frames==1 and not driver.scripts.OnUpdate,"disabled overlay should not poll or allocate regions")
check(regionCount==0 and playerCalls==0,"disabled overlay queried native positions")
local function step() if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver,.16) end end
local function active(parent)
    for _,f in ipairs(frames) do if f.parent==parent and f.shown then return f end end
end
local function count(f)
    local n=0
    if f then for _,l in ipairs(f.lines) do if l.shown then n=n+1 end end end
    return n
end
local function validateWorld(f)
    check(f and count(f)>0,"world overlay missing")
    for _,l in ipairs(f.lines) do if l.shown then
        check(l.a=="TOPLEFT" and l.x>=0 and l.X>=0 and l.x<=canvas.w and l.X<=canvas.w,"world X extent")
        check(l.y<=0 and l.Y<=0 and l.y>=-canvas.h and l.Y>=-canvas.h,"world Y extent")
        check(l.t==2.5,"world dash width")
        local len=math.sqrt((l.X-l.x)^2+(l.Y-l.y)^2)
        check(len<=9*math.max(1,canvas.w/1002,canvas.h/668)+.001,"world dash too long")
    end end
end
local function validateMini(f,round)
    check(f and count(f)>0,"minimap overlay missing")
    for _,l in ipairs(f.lines) do if l.shown then
        check(l.a=="CENTER","mini anchor")
        for _,p in ipairs({{l.x,l.y},{l.X,l.Y}}) do
            check(math.abs(p[1])<=Minimap.w/2-2+.001 and math.abs(p[2])<=Minimap.h/2-2+.001,"mini boundary")
            if round then check(p[1]^2+p[2]^2<=(math.min(Minimap.w,Minimap.h)/2-2)^2+.001,"mini mask spill") end
        end
        check(math.sqrt((l.X-l.x)^2+(l.Y-l.y)^2)<=9.001,"mini dash too long")
    end end
end
local function open()
 AT.db.gathererRouteOverlays=true
 local route=AT.GatherRouteData[1411][1];x,y=route[1],route[2]
 AT.RefreshGathererRouteOverlays();local w=active(canvas);validateWorld(w);validateMini(active(Minimap),true);return w
end
local function labels(w)
 local n=0
 for _,f in ipairs(w.labels or {})do if f.shown then n=n+1 end end
 return n
end
local function steps(n)for i=1,n do step()end end
local function valid(w,id)
 assert(labels(w)>0,"herbalism label missing")
 for _,f in ipairs(w.labels or {})do if f.shown then assert(f.text=="Herbalism "..AT.GatherRouteSkillRanges[id] and f.x~=nil and f.y~=nil,"wrong label/anchor")end end
end
if scenario=="transient-one-label-refusal" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 local r,a,q=regionCount,labelAlloc,writes;steps(16);valid(w,1411)
 assert(regionCount==r and labelAlloc==a and writes==q,"retry recreated dashes or label regions")
elseif scenario=="permanent-refusal-bounded" then
 labelRefuse=1000;local w=open();assert(labels(w)==0)
 local r,a,q=regionCount,labelAlloc,writes;steps(80)
 assert(labels(w)==0 and labelWrites==5,"expected one initial + four bounded retries, got "..labelWrites)
 assert(regionCount==r and labelAlloc==a and writes==q)
elseif scenario=="hide-reopen-pending-label" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 WorldMapFrame.shown=false;local before=labelWrites;steps(20);assert(labelWrites==before and not active(canvas))
 WorldMapFrame.shown=true;steps(16);assert(active(canvas)==w);valid(w,1411)
elseif scenario=="new-chart-pending-label" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 worldID=1426;steps(1);valid(w,1426)
 local q=labelWrites;steps(20);valid(w,1426);assert(labelWrites==q,"old chart label retried")
elseif scenario=="geometry-change-resolves" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 canvas.w,canvas.h=2004,1336;steps(1);valid(w,1411)
 local r,a,q=regionCount,labelAlloc,writes;steps(20);assert(regionCount==r and labelAlloc==a and writes==q)
elseif scenario=="separate-native-host" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 local old=canvas;canvas=frame();steps(1);local new=active(canvas);assert(new and new~=w and not active(old));valid(new,1411)
 local q=labelWrites;steps(20);assert(labelWrites==q and not active(old))
 canvas=old;steps(16);assert(active(old)==w);valid(w,1411)
elseif scenario=="disable-while-label-pending" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays();local q=labelWrites;steps(40);assert(labelWrites==q and not active(canvas) and not active(Minimap))
 AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays();steps(16);assert(active(canvas)==w);valid(w,1411)
elseif scenario=="native-refused-minimap-independent" then
 labelRefuse=1;local w=open();local m=active(Minimap);assert(labels(w)==0)
 for i=1,16 do x=x+.0001;step();validateMini(active(Minimap),true);assert(active(Minimap)==m)end
 valid(w,1411);assert(not m.labels)
elseif scenario=="late-font-allocation" then
 createFailure=1;local w=open();assert(labels(w)==0)
 local r,q=regionCount,writes;steps(16);valid(w,1411);assert(labelAlloc==1 and regionCount==r and writes==q)
elseif scenario=="text-layout-refusal" then
 textFailure=1;local w=open();assert(labels(w)==0)
 local r,a,q=regionCount,labelAlloc,writes;steps(16);valid(w,1411);assert(regionCount==r and labelAlloc==a and writes==q)
elseif scenario=="transient-invalid-geometry-holds" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 local before=labelWrites;canvas.w=0;steps(20);assert(labelWrites==before and active(canvas)==w)
 canvas.w=1002;steps(16);valid(w,1411)
elseif scenario=="native-host-forbidden-then-readable" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 local forbidden=true;canvas.IsForbidden=function()return forbidden end
 local before=labelWrites;steps(20);assert(labelWrites==before and not active(canvas))
 forbidden=false;steps(16);valid(w,1411)
elseif scenario=="alternate-path-label-slot-preserved" then
 -- Dun Morogh contains two independent paths sharing the same range.
 worldID=1426;labelRefuse=1;local w=open();assert(labels(w)==1,"second exact path label must survive first refusal")
 local r,a,q=regionCount,labelAlloc,writes;steps(16);valid(w,1426)
 assert(labels(w)==2 and regionCount==r and labelAlloc==a and writes==q,"failed optional label overwrote the good label or rebuilt route")
elseif scenario=="successful-label-stationary-no-writes" then
 local w=open();valid(w,1411);local r,a,q,l=regionCount,labelAlloc,writes,labelWrites;steps(100)
 assert(regionCount==r and labelAlloc==a and writes==q and labelWrites==l)
elseif scenario=="retry-native-geometry-change" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringPoint=function()canvas.w=2004;canvas.h=1336 end
 steps(4);assert(labels(w)==0,"stale geometry label shown after native resize")
 steps(1);valid(w,1411)
elseif scenario=="retry-native-chart-change" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringPoint=function()worldID=1426 end
 steps(4);assert(labels(w)==0,"stale old chart label shown")
 steps(1);valid(w,1426)
elseif scenario=="retry-native-disable-transition" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringPoint=function()AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays()end
 steps(4);assert(labels(w)==0 and not active(canvas),"disabled label escaped native callback")
 AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays();steps(16);valid(w,1411)
elseif scenario=="retry-nested-refresh-new-chart" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringPoint=function()worldID=1426;AT.RefreshGathererRouteOverlays()end
 steps(4);assert(active(canvas)==w);valid(w,1426)
 assert(labels(w)>=2,"old retry withdrew newly committed label")
 steps(20);valid(w,1426);assert(labels(w)>=2)
elseif scenario=="initial-native-chart-switch" then
 duringPoint=function()worldID=1426;AT.RefreshGathererRouteOverlays()end
 local w=open();valid(w,1426);assert(labels(w)==2)
 local a,q=labelAlloc,writes;steps(30);assert(labelAlloc==a and writes==q)
elseif scenario=="initial-native-host-switch" then
 local old=canvas
 duringText=function()canvas=frame();AT.RefreshGathererRouteOverlays()end
 local w=open();assert(not active(old));valid(w,1411)
 local a,q=labelAlloc,writes;steps(30);assert(labelAlloc==a and writes==q)
elseif scenario=="initial-native-disable-transitions" then
 duringPoint=function()AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays()end
 AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays()
 assert(not active(canvas) and not active(Minimap) and not driver.scripts.OnUpdate)
 AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays();steps(1)
 valid(active(canvas),1411)
elseif scenario=="initial-native-show-chart-reentry" then
 duringShow=function()worldID=1426;AT.RefreshGathererRouteOverlays()end
 local w=open();valid(w,1426);assert(labels(w)==2)
 local a,q=labelAlloc,writes;steps(30);assert(labelAlloc==a and writes==q)
elseif scenario=="retry-native-show-chart-reentry" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringShow=function()worldID=1426;AT.RefreshGathererRouteOverlays()end
 steps(4);valid(w,1426);assert(labels(w)==2)
 local a,q=labelAlloc,writes;steps(30);assert(labelAlloc==a and writes==q)
elseif scenario=="nested-refresh-bounded-latest-geometry" then
 local n=0
 local function nativeResize()
  n=n+1;canvas.w=1002+n*20;AT.RefreshGathererRouteOverlays()
  if n<3 then duringPoint=nativeResize end
 end
 duringPoint=nativeResize
 AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays()
 assert(n<=2,"native nested paint not bounded")
 steps(3);local w=active(canvas);valid(w,1411);assert(n==3)
 local a,q=labelAlloc,writes;steps(30);assert(labelAlloc==a and writes==q)
elseif scenario=="retry-native-opacity-change" then
 labelRefuse=1;local w=open();assert(labels(w)==0)
 duringPoint=function()canvas.alpha=0 end
 steps(4);assert(labels(w)==0,"invisible native host got a stale label")
 canvas.alpha=1;steps(16);valid(w,1411)
else error("unknown")end
print("PASS OVERLAY LABEL",scenario,labelWrites,labelAlloc,regionCount)

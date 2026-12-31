-- Offline native-frame fixture; does not launch WoW or read saved variables.
local _, root=...
root=root or "."
local function check(b,msg) assert(b,msg) end
local AT={db={enabled=true,gathererEnabled=false,gathererRouteOverlays=false}}
local frames,regionCount,shows,hides,writes,levelWrites={},0,0,0,0,0
local secret={}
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
        local f={shown=true}
        function f:SetTextColor()end;function f:SetShadowColor()end;function f:SetShadowOffset()end
        function f:ClearAllPoints()end
        function f:SetPoint(a,p,b,X,Y) self.a,self.x,self.y=a,X,Y end
        function f:SetText(t)self.text=t end
        function f:Show()self.shown=true end;function f:Hide()self.shown=false end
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
assert(loadfile(root.."/NQT/GatherRouteData.lua"))("NQT",AT)
assert(loadfile(root.."/NQT/GatherRouteOverlays.lua"))("NQT",AT)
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
local maps,paths,vertices=0,0,0
for id,data in pairs(AT.GatherRouteData) do
    maps=maps+1;paths=paths+#data
    check(#data>0,"empty chart")
    for _,p in ipairs(data) do
        check(#p>=4 and #p%2==0,"malformed route")
        vertices=vertices+#p/2
        for _,v in ipairs(p) do check(v>0 and v<1,"invalid normalized coordinate") end
    end
end
check(maps==18 and paths==22,"wrong guide scope")
check(#AT.GatherRouteData[1442]==3 and #AT.GatherRouteData[1426]==2 and #AT.GatherRouteData[1438]==2,"alternatives joined")
AT.db.gathererRouteOverlays=true
local durotar=AT.GatherRouteData[1411][1]
x,y=durotar[1],durotar[2]
AT.RefreshGathererRouteOverlays()
local wf,mf=active(canvas),active(Minimap)
validateWorld(wf);validateMini(mf,true)
check(not AT.db.gathererEnabled,"marker feed modified")
local baseline=regionCount;local initialWrites=writes
for i=1,100 do step() end
check(regionCount==baseline and writes==initialWrites,"stationary route redraw or allocations")
local oldWorld=writes
WorldMapFrame.shown=false;step();check(not active(canvas) and active(Minimap),"world close affects mini")
WorldMapFrame.shown=true;step();check(active(canvas)==wf and regionCount==baseline and writes==oldWorld,"map reopening recreated static line")
local initialWorldLines=count(wf)
for i=1,120 do
    x=durotar[1]+i*.000025; y=durotar[2]+i*.00001
    step()
    validateMini(active(Minimap),true)
    check(count(wf)==initialWorldLines and wf.shown,"player movement altered world route")
end
check(regionCount-baseline<50,"minimap pool grew excessively during motion")
rotate=true;heading=math.pi/2;step();validateMini(active(Minimap),true)
shape="SQUARE";step();validateMini(active(Minimap),false)
radius=80;step();validateMini(active(Minimap),false)
canvas.w,canvas.h=2004,1336;step();validateWorld(active(canvas));check(active(canvas)==wf,"resize replaced map owner")
local originalSize=C_Map.GetMapWorldSize
local forwardCalls=0
CreateVector2D=function(x,y)return {GetXY=function()return x,y end}end
C_Map.GetWorldPosFromMapPos=function(id,v)
    local u,w=v:GetXY();forwardCalls=forwardCalls+1
    return 1,CreateVector2D((1-w)*3000,(1-u)*4500)
end
C_Map.GetMapPosFromWorldPos=function(world,v,id)
    local u,w=v:GetXY()
    return id,CreateVector2D(1-w/4500,1-u/3000)
end
C_Map.GetMapWorldSize=function()return nil,nil end
x,y=durotar[1],durotar[2];step();validateMini(active(Minimap),false)
check(forwardCalls==3,"ordinary missing native size did not verify public chart")
for i=1,20 do step() end
check(forwardCalls==3,"fallback map size was not cached")
C_Map.GetMapWorldSize=function()return secret,nil end
step();check(forwardCalls==3,"secret native map size tried an alternative API")
C_Map.GetMapWorldSize=originalSize
local before=regionCount
chartReady=false;step();check(active(Minimap)==mf,"same-chart position gap flashed")
current=99999;step();check(not active(Minimap),"stale chart minimap line")
chartReady=true;current=90001;shape="ROUND";radius=140;rotate=false;heading=0
x,y=durotar[1],durotar[2];step();validateMini(active(Minimap),true)
for id,data in pairs(AT.GatherRouteData) do
    current,worldID=id,id;x,y=data[1][1],data[1][2];step()
    validateWorld(active(canvas));validateMini(active(Minimap),true)
    local labelCount=0
    for _,l in ipairs(active(canvas).labels or {}) do if l.shown then
        check(l.text=="Herbalism "..AT.GatherRouteSkillRanges[id],"wrong herbalism skill label")
        labelCount=labelCount+1
    end end
    check(labelCount>=1,"herbalism label absent on native chart")
    check(not active(Minimap).labels,"minimap label clutter")
end
local regionHigh=regionCount
-- Each map was rendered; reuse the same banks through every rotation.
for id,data in pairs(AT.GatherRouteData) do
    current,worldID=id,id;x,y=data[1][1],data[1][2];step()
end
check(regionCount==regionHigh,"map switching leaked line regions")
inst=true;step();check(not active(Minimap) and active(canvas),"instance suppresses wrong view")
inst=false;worldID=99999;step();check(not active(canvas) and active(Minimap),"unlisted world chart renders old route")
worldID=secret;current=secret;step();check(not active(canvas) and not active(Minimap),"secret chart should not draw")
current,worldID=1411,1411;x,y=durotar[1],durotar[2];step()

-- Source-modeled OpenMap 0.8.19.2: OwnViewStart leaves stock map visible by
-- IsVisible yet sets Child alpha to zero and shows its own separate canvas.
-- The old .2565 overlay stays attached to invisible stock art.
local port=frame()
port.w,port.h=1002,668
local own=frame(port)
local pad=frame(port)
local showing="false"
local ownOn=false
local artTop=150
local ownLevel=175
local padWorld=947
local worldProjectReads=0
local zoneOffset={}
for id in pairs(AT.GatherRouteData) do zoneOffset[id]=id==1411 and 0 or 10+id/1000 end
local om={
 OwnViewOn=function()return ownOn end,
 OwnCanvas=function()if ownOn then return own,1,ownLevel,"HIGH" end end,
 DungeonViewShown=function()return false end,
 PadViewShown=function()return showing=="pad" end,
}
OpenMap={GetModule=function(_,name)check(name=="worldmap","incorrect module");return om end}
OpenMapAPI={
 major=1,version=7,
 Showing=function()return showing=="false" and false or showing end,
 IsStitched=function()return showing=="stitched" end,
 ArtTopLevel=function()return artTop end,
 GetPadMap=function()return pad,padWorld,.5,.5,1 end,
 WorldFromMap=function(id,u,v) worldProjectReads=worldProjectReads+1;local dx=zoneOffset[id];if dx then return (dx+u)/20,v/20 end end,
 MapFromWorld=function(id,u,v)if zoneOffset[id] then return u*20-zoneOffset[id],v*20 end end,
}
WorldMapFrame.ScrollContainer=port
canvas.w,canvas.h=1002,668
current,worldID=1411,1411;x,y=durotar[1],durotar[2]
step();validateWorld(active(canvas));local stockOwner=active(canvas)
local originalMini=active(Minimap)
-- Model the real takeover: stock alpha=0, not hidden.
showing="stitched";ownOn=true;canvas.alpha=0;step()
check(not active(canvas) and active(own),"OpenMap own view takeover lost visible route")
local ownOwner=active(own)
check(ownOwner:GetFrameStrata()=="HIGH" and ownOwner:GetFrameLevel()>artTop,"route beneath stitched art")
check(active(Minimap)==originalMini,"world-map takeover changed minimap owner")
local ownCount=count(ownOwner);local once=worldProjectReads;local alloc=regionCount;local writeCount=writes;local lw=levelWrites
for i=1,100 do step() end
check(worldProjectReads==once and regionCount==alloc and writes==writeCount and levelWrites==lw,"stationary provider consumed work")
artTop=210;step();check(ownOwner:GetFrameLevel()>210 and count(ownOwner)==ownCount,"late art level obscured route")
ownOwner:Hide();step();check(ownOwner.shown and count(ownOwner)==ownCount,"cached shown flag ignored native Hide")
-- An alternate world host refusing the frame-level write must not block
-- normal minimap movement, and a subsequent permitted repaint recovers.
artTop=225
local levelSetter=ownOwner.SetFrameLevel
ownOwner.SetFrameLevel=function()error("simulated native refusal")end
local beforePlayer=playerCalls;x=x+.0002;step()
check(playerCalls>beforePlayer and active(Minimap)==originalMini,"world write refusal blocked minimap")
ownOwner.SetFrameLevel=levelSetter;step()
check(active(own)==ownOwner and ownOwner:GetFrameLevel()>225,"world write recovery failed")

-- A pan scales/translates the canvas outside the viewport; only clipped
-- dashes are visible, with original static geometry and no new projection.
own.left,own.bottom=-100,-40;port.w,port.h=650,450;step()
check(active(own)==ownOwner and worldProjectReads==once,"pan recreated or reprojected the map")
for _,l in ipairs(ownOwner.lines) do if l.shown then
    check(l.x>=100-.001 and l.X>=100-.001 and l.x<=750+.001 and l.X<=750+.001,"panned world x spill")
    check(l.y>=-628-.001 and l.Y>=-628-.001 and l.y<=-178+.001 and l.Y<=-178+.001,"panned world y spill")
end end
-- Stitched on stock canvas instead of OwnCanvas: art and root revalidated.
port.w,port.h=1002,668;own.left,own.bottom=0,0
ownOn=false;canvas.alpha=1;step();check(active(canvas)==stockOwner and not active(own),"stitched on stock not recovered")
check(stockOwner:GetFrameLevel()>artTop,"stock stitched art occlusion")
-- Controller map API7 uses the full stitched world canvas.
showing="pad";canvas.alpha=0;step();check(active(pad) and not active(canvas),"pad view lost route")
local padOwner=active(pad);check(padOwner:GetFrameLevel()>artTop,"pad beneath map art")
-- Dungeon view is positively identified even when the native outdoor chart ID remains.
om.DungeonViewShown=function()return true end;step();check(not active(pad) and active(Minimap)==originalMini,"dungeon drew outdoor route")
om.DungeonViewShown=function()return false end;step();check(active(pad)==padOwner,"controller map reopen allocated new bank")
-- Returning to Blizzard's map restores the original bank.
showing="false";canvas.alpha=1;step();check(active(canvas)==stockOwner and not active(pad),"stock restore failed")
-- Unknown coordinates are not drawn through invisible stock surface.
showing="stitched";ownOn=true;canvas.alpha=0;om.OwnCanvas=function()return nil end;step()
check(not active(canvas) and not active(own),"missing OpenMap canvas drew on transparent stock")
-- Disabling stops all work with even a visible alternative frame.
OpenMapAPI=nil;OpenMap=nil;canvas.alpha=1;step()

AT.db.enabled=false;AT.RefreshGathererRouteOverlays();check(not driver.scripts.OnUpdate and not active(canvas) and not active(Minimap),"global pause")
local c=playerCalls
for i=1,60 do step() end
check(playerCalls==c,"disabled overlay queried positions")
AT.db.enabled=true;AT.RefreshGathererRouteOverlays();validateWorld(active(canvas));validateMini(active(Minimap),true)
AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays();check(not driver.scripts.OnUpdate and not active(canvas) and not active(Minimap),"checkbox disabled")
print("Gatherer routes: "..maps.." mapped zones, "..paths.." paths, "..vertices.." vertices; "..regionCount.." pooled regions; all independent native-surface lifecycle checks passed")

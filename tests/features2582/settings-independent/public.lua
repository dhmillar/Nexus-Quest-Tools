-- Real Options.InitOptions + real Gatherer preview construction against a
-- public-frame geometry adapter. No live game, native feed or saved state.
local optionsPath,gatherPath,searchPath,scenario,screenW,screenH,settingW,settingH,water,output = ...
if water=="true" then water=true end
local scaleOffsets=true
local withoutClip=false
screenW,screenH,settingW,settingH=tonumber(screenW),tonumber(screenH),tonumber(settingW),tonumber(settingH)
local objects,failures={},{}
local now=10
local function check(v,msg) if not v then failures[#failures+1]=msg end end
local function n(f,k,default) return rawget(f,k) or default end
local function parent(f) return rawget(f,"parent") end
local function noop()end
local factors={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
local function scale(f) return n(f,"scale",1)*(parent(f) and scale(parent(f)) or 1) end
local function textwidth(f) return #n(f,"value","")*n(f,"fontSize",11)*.58 end
local function textheight(f)
 local lines=1
 if n(f,"wordWrap",false) and n(f,"width",0)>0 then lines=math.max(1,math.ceil(textwidth(f)/f.width)) end
 return n(f,"fontSize",11)*1.28*lines
end
local rect
rect=function(f)
 if f.kind=="Root" then return 0,0,screenW,screenH end
 local s=scale(f)
 local w=n(f,"width",f.kind=="Font" and textwidth(f) or 0)*s
 local h=n(f,"height",f.kind=="Font" and textheight(f) or 0)*s
 local points=n(f,"anchors",{})
 if #points==0 then
  if parent(f) then local a,b=rect(parent(f));return a,b,w,h end
  return 0,0,w,h
 end
 local xs,ys={},{}
 for _,p in ipairs(points)do
  local a,b,c,d=rect(p.rel)
  local my,other=factors[p.point],factors[p.relpoint]
  local unit=scaleOffsets and s or scale(p.rel)
  xs[#xs+1]={a+c*other[1]+p.x*unit,my[1]}
  ys[#ys+1]={b+d*other[2]-p.y*unit,my[2]}
 end
 local function solve(a,size,hasSize)
  if not hasSize then
   for i=2,#a do if a[i][2]~=a[1][2] then size=(a[i][1]-a[1][1])/(a[i][2]-a[1][2]);break end end
  end
  return a[1][1]-size*a[1][2],size
 end
 local x,y
 x,w=solve(xs,w,rawget(f,"width")~=nil or f.kind=="Font")
 y,h=solve(ys,h,rawget(f,"height")~=nil or f.kind=="Font")
 return x,y,w,h
end
local methods={}
function methods:GetName()return self.name end
function methods:GetParent()return parent(self) end
function methods:GetEffectiveScale()return scale(self)end
function methods:GetScale()return n(self,"scale",1)end
function methods:SetScale(v)self.scale=v end
function methods:SetFont(_,size)self.fontSize=size end
function methods:GetFont()return "Fonts/FRIZQT__.TTF",n(self,"fontSize",13),"" end
function methods:SetWordWrap(v)self.wordWrap=v end
function methods:SetText(v)self.value=v;if self.kind=="EditBox" then self:Fire("OnTextChanged",false) end end
function methods:GetText()return rawget(self,"value")end
function methods:GetStringWidth()return textwidth(self)end
function methods:GetStringHeight()return textheight(self)end
function methods:SetTextColor(...)self.tint={...}end
function methods:SetColorTexture(...)self.tint={...};self.colorTexture=true;return true end
function methods:SetVertexColor(...)self.tint={...};return true end
function methods:GetVertexColor()return unpack(n(self,"tint",{1,1,1,1}))end
function methods:SetAlpha(v)self.alpha=v;return true end
function methods:GetAlpha()return n(self,"alpha",1)end
function methods:SetTexture(file)self.texture=file;return true end
function methods:GetTexture()return rawget(self,"texture")end
function methods:GetTextureFilePath()return rawget(self,"texture")end
function methods:GetTextureFileID()return nil end
function methods:GetAtlas()return nil end
function methods:IsObjectLoaded()return true end
function methods:SetTexCoord(...)self.uv={...}end
function methods:SetSize(w,h)self.width,self.height=w,h end
function methods:SetWidth(w)self.width=w end
function methods:SetHeight(h)self.height=h end
function methods:GetWidth()local _,_,w=rect(self);return w/scale(self)end
function methods:GetHeight()local _,_,_,h=rect(self);return h/scale(self)end
function methods:GetTop()local _,y=rect(self);return (screenH-y)/scale(self)end
function methods:SetParent(p)self.parent=p end
function methods:ClearFocus()self.focus=false end
function methods:HasFocus()return self.focus==true end
function methods:SetFocus()self.focus=true;self:Fire("OnEditFocusGained")end
function methods:ClearAllPoints()self.anchors={}end
function methods:SetPoint(point,a,b,c,d)
 local rel,relativePoint,x,y
 if type(a)=="table" then rel=a;relativePoint=type(b)=="string" and b or point;x=type(b)=="string" and c or b;y=type(b)=="string" and d or c
 else rel=assert(parent(self));relativePoint=point;x,y=a,b end
 local t={point=point,rel=rel,relpoint=relativePoint,x=x or 0,y=y or 0}
 local points=n(self,"anchors",{})
 for i,p in ipairs(points)do if p.point==point then points[i]=t;return end end
 points[#points+1]=t;self.anchors=points
end
function methods:GetPoint()local p=n(self,"anchors",{})[1];if p then return p.point,p.rel,p.relpoint,p.x,p.y end end
function methods:SetFontString(f)self.label=f end
function methods:GetFontString()return rawget(self,"label")end
function methods:SetBackdropColor(...)self.background={...}end
function methods:SetBackdropBorderColor(...)self.border={...}end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:GetScript(k)return self.scripts[k] end
function methods:HookScript(k,v)self.hooks[k]=self.hooks[k] or {};table.insert(self.hooks[k],v)end
function methods:Fire(k,...)if self.scripts[k] then self.scripts[k](self,...)end;for _,h in ipairs(self.hooks[k] or {})do h(self,...)end end
function methods:SetShown(v)if self.shown~=v then self.shown=v;self:Fire(v and "OnShow" or "OnHide")end end
function methods:Show()self:SetShown(true)end
function methods:Hide()self:SetShown(false)end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not parent(self) or parent(self):IsVisible())end
function methods:IsForbidden()return false end
function methods:IsProtected()return false end
function methods:CanBeAccessedInContext()return true end
function methods:GetFrameLevel()return n(self,"level",3)end
function methods:SetFrameLevel(v)self.level=v end
function methods:SetEnabled(v)self.enabled=v end
function methods:SetChecked(v)self.checked=v end
function methods:GetChecked()return rawget(self,"checked")end
function methods:SetMinMaxValues(a,b)self.minimum,self.maximum=a,b end
function methods:SetValue(v)self.sliderValue=v;self:Fire("OnValueChanged",v)end
function methods:SetScrollChild(f)self.body=f;f:ClearAllPoints();f:SetPoint("TOPLEFT",self,"TOPLEFT",0,0)end
function methods:SetVerticalScroll(v)self.offset=v end
function methods:SetClipsChildren(v)self.clip=v end
local function frame(kind,name,owner)
 local f=setmetatable({kind=kind,name=name,parent=owner,shown=true,anchors={},scripts={},hooks={},children={}}, {__index=function(_,k)if k=="SetClipsChildren" and withoutClip then return nil end;return methods[k] or (type(k)=="string" and k:match("^[A-Z]") and noop or nil) end})
 if owner then owner.children[#owner.children+1]=f end
 if name then _G[name]=f end
 objects[#objects+1]=f
 return f
end
function methods:CreateFontString()return frame("Font",nil,self)end
function methods:CreateTexture(_,layer)return frame("Texture",nil,self)end
function methods:CreateLine()return frame("Line",nil,self)end
UIParent=frame("Root")
function CreateFrame(kind,name,p)return frame(kind,name,p or UIParent)end
UISpecialFrames={};SlashCmdList={};C_Timer={NewTicker=function()return {Cancel=noop}end,After=function(_,fn)fn()end}
function UnitClass()return "Mage","MAGE" end
function GetTime()return now end
function InCombatLockdown()return false end
local AT={db={enabled=true,gathererEnabled=false,gathererStyle="circle",gathererMarkerSize=112,gathererMarkerOffset=-58,settingsWindowWidth=settingW,settingsWindowHeight=settingH},char={}}
assert(loadfile(gatherPath))("NQT",AT)
if searchPath then assert(loadfile(searchPath))("NQT",AT) end
AT.HasShamanDispelControls=function()return water==true end
if scenario~="missing-flight" then AT.RefreshFlightTimer=function()end end
local actionCalls=0
AT.UpdateHighestRankSpells=function()actionCalls=actionCalls+1 end
AT.SetSmartShiftPreference=function()actionCalls=actionCalls+1 end
AT.PickupSmartInnervateMacro=function()actionCalls=actionCalls+1 end
AT.OpenSmartInnervateMenu=function()actionCalls=actionCalls+1 end
AT.RefreshGathererRouteOverlays=function()actionCalls=actionCalls+1 end
AT.RefreshNexusSharedQuestAcceptance=function()actionCalls=actionCalls+1 end
assert(loadfile(optionsPath))("NQT",AT)
if scenario=="dynamic-label" then AT.GetSmartBuffHunterAspect=function()return "beast"end;AT.GetSmartBuffWarlockStone=function()return "firestone"end end
AT.GetGathererFeedStatus=function()return "Feed on - existing plates only",true end -- longest ordinary feed caption
AT.InitOptions()
SlashCmdList.NEXUSQUESTTOOLSETTINGS("")
local function button(label,owner)
 for _,o in ipairs(objects)do if o.kind=="Button" and rawget(o,"value")==label and (not owner or parent(o)==owner) then return o end end
end


local panel=assert(AutoTrackOptionsFrame)
local search=panel.settingsSearch
assert(search and NQTSettingsSearchBox,"actual main settings search control missing")
local edit=search.input
local function query(s)edit:SetText(s) end
local function choose()
 assert(search.popup:IsShown())
 local row=search.rows[1];assert(row and row:IsShown() and row.entry)
 row:Fire("OnClick","LeftButton")
 assert(search.highlighted and search.highlighted.control:IsVisible())
 return search.highlighted
end
local function indexByTitle(title)
 for _,e in ipairs(search.entries)do if e.title==title then return e end end
end
local function scrollFor(e)
 local p=e.page.page
 while p and p.kind~="ScrollFrame" do p=parent(p) end
 return assert(p)
end
local function inViewport(entry)
 local off=scrollFor(entry).offset or 0
 local _,y,_,h=rect(entry.control)
 local _,sy,_,sh=rect(scrollFor(entry))
 local sc=scale(entry.control)
 return y-off*sc>=sy-1 and y+h-off*sc<=sy+sh+1
end
local function sameSettings(before)
 for k,v in pairs(before)do assert(AT.db[k]==v,"search changed setting "..k)end
 for k,v in pairs(AT.db)do assert(before[k]==v,"search added setting "..k)end
end
local before={};for k,v in pairs(AT.db)do before[k]=v end
local baselineActions=actionCalls
GameTooltip={visible=false}
function GameTooltip:SetOwner(owner) self.owner=owner end
function GameTooltip:SetText(v) self.title=v;self.lines={} end
function GameTooltip:AddLine(v) self.lines[#self.lines+1]=v end
function GameTooltip:Show() self.visible=true end
function GameTooltip:Hide() self.visible=false end
function GameTooltip:IsOwned(owner) return self.owner==owner end
local expected={["Replace XP Bar"]="General",["XP bar width"]="General",["Route Overlays"]="Gatherer",["Bear priority"]="Classes",["DPS"]="Character",["Hunter Deadzone"]="Classes",["Item level text"]="Character",["Friendly pet names"]="Classes",["Accept all Shared Quests from Nexus"]="Nexus Quest",["Update to Highest Rank Spells"]="General",["Open Dungeon Finder Filters"]="Dungeon Finder"}
if scenario=="dump" then
 for _,e in ipairs(search.entries)do print("ENTRY",e.title,e.crumb,e.key or "",e.help or "")end
end
if scenario=="baseline" then error("baseline unexpectedly offered search") end
if scenario=="dump" then
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="primary" then
 for title,category in pairs(expected)do
  query(title)
  local first=search.results[1] and search.results[1].entry
  print("MATCH",title,first and first.title,first and first.crumb)
  assert(first and first.title==title and first.page.category==category)
  local e=choose();assert(e.title==title and search.highlight:IsShown())
  assert(inViewport(e),"target not automatically scrolled into view "..title)
  local tab=assert(button(category));local rail=parent(parent(tab))
  assert(rail.kind=="ScrollFrame")
  local _,ty,_,th=rect(tab);local _,ry,_,rh=rect(rail)
  local off=(rail.offset or 0)*scale(tab)
  assert(ty-off>=ry-1 and ty+th-off<=ry+rh+1,"matching category rail tab not visible "..category)
 end
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="breadcrumb-distinct" then
 query("Preview Move")
 local found,distinct={},{}
 for _,item in ipairs(search.results)do
  local e=item.entry
  if e.title=="Preview / Move" then
   found[#found+1]=e;distinct[e.crumb]=true
   print("PREVIEW",e.title,e.crumb,e.help)
  end
 end
 local n=0;for _ in pairs(distinct)do n=n+1 end
 assert(#found>=4 and n==#found,"duplicate Preview / Move controls cannot be distinguished by visible breadcrumb")
elseif scenario=="section-query" then
 query("Friendly dispels")
 local count=0
 for _,item in ipairs(search.results)do
   if item.entry.crumb:find("Friendly dispels",1,true) then count=count+1 end
 end
 print("SECTION",#search.results,count)
 assert(count>0,"actual visible Friendly dispels card title absent from index and search")
elseif scenario=="hover-recycled" then
 query("show")
 assert(#search.results>5)
 local r=search.rows[1]
 r:Fire("OnEnter")
 local first=r.entry
 assert(GameTooltip.visible and GameTooltip.title==first.title)
 r:Fire("OnMouseWheel",-1)
 assert(r.entry~=first)
 print("RECYCLED",first.title,r.entry.title,GameTooltip.title,GameTooltip.visible)
 assert(not GameTooltip.visible or GameTooltip.title==r.entry.title,"recycled result still displays different setting tooltip")
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="every-control" then
 local total=0
 for _,e in ipairs(search.entries)do if e.control then
  query(e.title)
  local pos
  for i,it in ipairs(search.results)do if it.entry==e then pos=i;break end end
  assert(pos,"index cannot find own exact title "..e.title)
  for i=2,pos do edit:Fire("OnArrowPressed","DOWN")end
  edit:Fire("OnEnterPressed")
  assert(search.highlighted==e and e.control:IsVisible() and inViewport(e),"actual search target not revealed "..e.crumb.." / "..e.title)
  total=total+1
 end end
 print("ALL-JUMPS",total)
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="dynamic-label" then
 local pairsToCheck={{"Smart Buff aspect","Beast"},{"Weapon stone","Firestone"}}
 for _,r in ipairs(pairsToCheck)do
  query(r[1]);local e=assert(search.results[1]).entry
  local visible=e.control:GetText()
  print("DYNAMIC",e.title,visible)
  assert(visible:find(r[2],1,true))
  assert(e.title==r[1] or e.title==visible,"result advertises false current choice")
 end
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="bounded-query-pool" then
 local entries=#search.entries
 local pool={}
 for i,r in ipairs(search.rows)do pool[i]=r end
 local created=#objects
 local oldParent=methods.GetParent;local calls=0
 methods.GetParent=function(o)calls=calls+1;return oldParent(o) end
 for i=1,200 do
  query(i%2==0 and "Show" or "XP")
  assert(#search.entries==entries and #search.rows==5 and #objects==created)
  for j,r in ipairs(search.rows)do assert(r==pool[j])end
 end
 assert(calls==0,"filter repeats hierarchy scans")
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="unrelated-hover" then
 query("show")
 local other=frame("Frame",nil,UIParent)
 GameTooltip:SetOwner(other);GameTooltip:SetText("Unrelated tooltip");GameTooltip:Show()
 search.rows[1]:Fire("OnMouseWheel",-1)
 assert(GameTooltip.visible and GameTooltip.owner==other and GameTooltip.title=="Unrelated tooltip")
 query("xp")
 assert(GameTooltip.visible and GameTooltip.owner==other)
 panel:Hide()
 assert(GameTooltip.visible and GameTooltip.owner==other)
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="combat-readonly" then
 InCombatLockdown=function()return true end
 for _,title in ipairs({"Update to Highest Rank Spells","Place Target Macro","Place Smart Buff macro","Accept all Shared Quests from Nexus"})do
  query(title);local e=choose();assert(e.title==title and inViewport(e))
 end
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="focus-unavailable" then
 edit:SetFocus();query("Shaman cleansing totems");assert(edit:HasFocus())
 assert(search.results[1].entry.unavailable)
 edit:Fire("OnEnterPressed")
 assert(not search.highlighted and search.popup:IsShown() and edit:HasFocus())
 edit:Fire("OnEscapePressed")
 assert(not edit:HasFocus() and not search.popup:IsShown() and edit:GetText()=="")
 edit:SetFocus();query("Route Overlays");edit:Fire("OnEnterPressed")
 assert(search.highlighted and not edit:HasFocus() and inViewport(search.highlighted))
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="stale-row-release" then
 query("Replace XP Bar")
 local r=search.rows[1];local initial=r.entry;assert(initial.title=="Replace XP Bar")
 r:Fire("OnMouseDown","LeftButton")
 query("Route Overlays")
 assert(r.entry~=initial)
 r:Fire("OnClick","LeftButton")
 assert(not search.highlighted,"recycled result received stale release and selected a different target")
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="inventory" then
 local count,controls=0,0
 for _,o in ipairs(objects)do
  if o.kind=="CheckButton" or o.kind=="Slider" or o.kind=="EditBox" or o.kind=="Button" then
   local p=o
   local page
   while p do if search.pages[p] then page=search.pages[p];break end;p=parent(p)end
   if page and not (page.index==6 and not page.classIndex) then
    -- Gatherer artwork owns inert child frames; all actual interaction controls below pages must index.
    if o.kind=="CheckButton" or o.kind=="Slider" or o.kind=="EditBox" or o.kind=="Button" and o:GetScript("OnClick") then
     controls=controls+1;assert(search.byControl[o],"missing control in actual hierarchy "..tostring(o.kind).."/"..tostring(o:GetText()))
    end
   end
  end
 end
 for _,e in ipairs(search.entries)do
  if e.control then count=count+1;assert(search.byControl[e.control]==e)end
 end
 assert(count==controls)
 print("INDEX",count,"controls",#search.entries,"entries",water)
 local w=indexByTitle("Shaman cleansing totems (requires Smart Debuff)")
 local u=indexByTitle("Shaman cleansing totems")
 assert(water and w and not w.unavailable or not water and u and u.unavailable)
elseif scenario=="geometry" then
 local x,y,w,h=rect(edit)
 local cx,cy,cw,ch=rect(assert(button("X")))
 local px,py,pw,ph=rect(panel)
 assert(x+w<=cx-4 and y>=py and y+h<=py+72*scale(panel),"search overlaps X/header")
 assert(x>=px+350*scale(panel))
 query("settings")
 local dx,dy,dw,dh=rect(search.popup)
 assert(dx>=px and dx+dw<=px+pw and dy>=py and dy+dh<=py+ph,"popup exceeds window")
 print("GEOMETRY",screenW,screenH,settingW,settingH,x,y,w,h,dx,dy,dw,dh)
elseif scenario=="query" then
 query("  xP  BaR  WiDtH ");assert(search.results[1].entry.title=="XP bar width")
 query("xp meter height");assert(search.results[1].entry.title=="XP bar height")
 query("route overlays");assert(search.results[1].entry.title=="Route Overlays")
 query("party chat completion");assert(search.results[1].entry.title=="Announce quest completion in party chat")
 query("zzqq-no-match");assert(#search.results==0 and search.empty:IsShown())
 query("   ");assert(not search.popup:IsShown() and not search.highlighted)
 query("Shaman cleansing totems");assert(search.results[1].entry.unavailable)
 search.rows[1]:Fire("OnClick","LeftButton");assert(not search.highlighted)
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="keyboard" then
 query("preview")
 assert(#search.results>=3)
 edit:Fire("OnArrowPressed","DOWN")
 local chosen=search.results[2].entry
 edit:Fire("OnEnterPressed")
 assert(search.highlighted==chosen and chosen.control:IsVisible() and inViewport(chosen))
 edit:Fire("OnEscapePressed")
 assert(edit:GetText()=="" and not search.highlight:IsShown() and not search.popup:IsShown())
 query("route overlays");choose()
 button("General"):Fire("OnClick")
 assert(not search.highlight:IsShown() and not search.popup:IsShown())
 query("dps");choose();panel:Hide()
 assert(edit:GetText()=="" and not search.highlight:IsShown() and not search.popup:IsShown())
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="state" then
 query("Replace XP Bar");local e=choose()
 e.control:SetChecked(true);e.control:Fire("OnClick")
 assert(AT.db.xpMeter==true)
 query("XP bar width");local slider=choose()
 slider.control:Fire("OnValueChanged",999)
 assert(AT.db.xpMeterWidth==999)
 query("Replace XP Bar");e=choose();assert(e.control:GetChecked()==true)
 assert(actionCalls==baselineActions)
elseif scenario=="visual" then
 local file=assert(io.open(output,"w"))
 local px,py,pw,ph=rect(panel)
 local function emit(state,kind,key,o,caption,shift)
  local x,y,w,h=rect(o);y=y-(shift or 0)
  file:write(table.concat({state,kind,key,x-px,y-py,w,h,caption or ""},"\t").."\n")
 end
 local function view(state)
  emit(state,"panel","Settings",panel)
  emit(state,"button","X",assert(button("X")),"X")
  emit(state,"input","Search",edit,edit:GetText()~="" and edit:GetText() or "Search settings...")
  for _,name in ipairs({"General","Character","Auto Macro","Nexus Quest","Dungeons","Classes","Nameplates","Bags","Dungeon Finder","Gatherer"})do
   local b=assert(button(name));local rail=parent(parent(b))
   local off=(rail.offset or 0)*scale(b)
   local _,by,_,bh=rect(b);local _,ry,_,rh=rect(rail)
   if by-off>=ry and by+bh-off<=ry+rh then emit(state,b.nqtSelected and "selected" or "button",name,b,name,off) end
  end
  if search.popup:IsShown() then
   emit(state,"results","Results",search.popup,search.summary:GetText())
   for _,row in ipairs(search.rows)do if row:IsShown()then
    emit(state,"result","Result",row,row.title:GetText().." — "..row.entry.crumb)
   end end
  end
  local e=search.highlighted
  if e then
   local shift=(scrollFor(e).offset or 0)*scale(e.control)
   emit(state,"highlight","Match",search.highlight,e.title,shift)
  end
  for _,x in ipairs(search.entries)do
   if x.control and x.control:IsVisible() and inViewport(x) then
    local kind=x.control.kind=="CheckButton" and "check" or x.control.kind=="Slider" and "slider" or "setting"
    emit(state,kind,x.title,x.control,x.title,(scrollFor(x).offset or 0)*scale(x.control))
   end
  end
 end
 query("route");view("search")
 query("Route Overlays");choose();view("matched")
 file:close()
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="merged-innervate" then
 for _,label in ipairs({"Place Smart Innervate macro","Choose Innervate target"})do
  query(label)
  assert(search.results[1] and search.results[1].entry.title==label)
  local e=choose();assert(e.page.className=="Druid" and inViewport(e))
 end
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="wheel" then
 query("show");assert(#search.results>5)
 local old=search.selected
 for _=1,5 do search.popup:Fire("OnMouseWheel",-1) end
 assert(search.offset>1 and search.selected>=search.offset and search.selected~=old)
 local expected=search.results[search.selected].entry
 assert(not expected.unavailable)
 edit:Fire("OnEnterPressed")
 assert(search.highlighted==expected and inViewport(expected))
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="duplicate-labels" then
 query("Preview Move")
 local found={}
 for _,item in ipairs(search.results)do
  local e=item.entry
  if e.title=="Preview / Move" then found[#found+1]=e end
 end
 assert(#found>=4)
 for _,target in ipairs(found)do
  query("Preview Move")
  local index
  for i,item in ipairs(search.results)do if item.entry==target then index=i end end
  assert(index)
  for i=2,index do edit:Fire("OnArrowPressed","DOWN")end
  edit:Fire("OnEnterPressed")
  assert(search.highlighted==target and inViewport(target))
 end
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="missing-flight" then
 query("Enable Flight Timer")
 assert(search.results[1] and search.results[1].entry.unavailable)
 search.rows[1]:Fire("OnClick","LeftButton")
 assert(not search.highlighted and search.popup:IsShown())
 sameSettings(before);assert(actionCalls==baselineActions)
elseif scenario=="disabled-master" then
 AT.db.enabled=false
 query("Route Overlays");local e=choose()
 assert(e.control.enabled==false and AT.db.enabled==false and search.highlight:IsShown())
 assert(actionCalls==baselineActions)
elseif scenario=="resize-reveal" then
 query("Enable Writ Completion");local e=choose();assert(inViewport(e))
 panel:SetSize(806,340);panel:Fire("OnSizeChanged")
 assert(search.highlighted==e and search.highlight:IsShown() and inViewport(e))
 panel:SetSize(806,592);panel:Fire("OnSizeChanged")
 assert(search.highlighted==e and inViewport(e))
 sameSettings(before);assert(actionCalls==baselineActions)
else error(scenario)end
print("PASS",scenario,screenW,screenH,settingW,settingH)

from pathlib import Path
from lupa.lua51 import LuaRuntime
root=Path("nqt-release2605-route162-hold/source").resolve()
src=(Path("nqt-recovery2604-base/source/tests/route-gatherer2583/route-independent/public.lua")).read_text()
# same modeled native frame object/parent hierarchy for both actual modules
src=src.replace(' return f\nend\nfunction CreateFrame',''' function f:IsAnchoringSecret()return false end
 function f:SetIgnoreParentAlpha(v)self.ignore=v end
 function f:GetPoint()return self.point,self.relative,self.relpoint,self.x,self.y end
 function f:SetScale(v)self.scale=v end
 function f:GetScale()return self.scale or 1 end
 function f:GetTexture()return self.texture end
 function f:GetTextureFilePath()return self.cursorPath end
 function f:GetTextureFileID()return nil end
 function f:GetAtlas()return nil end
 function f:SetTexCoord(...)self.uv={...}end
 function f:GetVertexColor()return unpack(self.tint or {1,1,1,1})end
 function f:SetBlendMode(v)self.blend=v end
 function f:RegisterEvent(k)self.events=self.events or {};self.events[k]=true end
 function f:UnregisterEvent(k)if self.events then self.events[k]=nil end end
 function f:SetTexture(v)self.texture=v;return true end
 return f
end
function CreateFrame''')
src=src.replace('function f:SetAllPoints(p)self.anchor=p end','function f:SetAllPoints(p)self.anchor=p;self.point,self.relative,self.relpoint,self.x,self.y="TOPLEFT",p,"TOPLEFT",0,0 end')
src=src.replace('function f:ClearAllPoints()end','function f:ClearAllPoints()self.point,self.relative,self.relpoint,self.x,self.y=nil,nil,nil,nil,nil end')
src=src.replace('if attack=="retained-world-width" or attack=="retained-mini-width" then','''if attack and attack:match("^integration") then
 local native=obj(UIParent);native.native=true;native.w,native.h,native.level,native.scale=50,30,17,.75
 local token="nameplate1";function native:GetUnit()return token end
 local soft,secondary,herb,exposed=true,false,true,true
 function UnitIsGameObject(u)if u=="softinteract" then return soft and exposed end;return u==token and secondary and exposed or false end
 function UnitExists(u)return false end
 function UnitIsInInteractRange()return true end
 function UnitIsUnit(a,b)return nil end
 C_Secrets={CanCompareUnitTokens=function()return false end}
 C_NamePlate={GetNamePlateForUnit=function(u)if exposed and (u==token or u=="softinteract" and soft) then return native end end,GetNamePlates=function()return exposed and {native} or {} end}
 C_InputInterfaceStyle={GetCurrentStyle=function()return 0 end}
 C_AddOns={IsAddOnLoaded=function()return false end}
 Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
 C_QuestLog.UnitIsRelatedToActiveQuest=function()return false end
 function IsPlayerSpell(id)return id==2383 and herb or false end
 function SetUnitCursorTexture(t,u)if UnitIsGameObject(u) then t.texture="GatherHerbs";return true end;return false end
 local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
 local nativeWrites=0
 C_CVar={GetCVar=function(k)return vals[k] end,SetCVar=function(k,v)nativeWrites=nativeWrites+1;vals[k]=v;return true end,AreCVarsLoaded=function()return true end}
 AT.db.gathererEnabled=true;AT.db.gathererObjectFeed=false
 load("Gatherer");AT.InitGatherer()
 local watcher
 for _,f in ipairs(frames)do if f.events and f.events.NAME_PLATE_UNIT_ADDED then watcher=f;break end end
 assert(watcher,"actual native marker event registration absent")
 local function ge(e,...)assert(watcher.events[e] and watcher.scripts.OnEvent);watcher.scripts.OnEvent(watcher,e,...)end
 local function grefresh()
  now=now+.13
  if watcher.scripts.OnUpdate then watcher.scripts.OnUpdate(watcher,.13)end
 end
 local function markerLayers()
  local n=0
  for _,f in ipairs(frames)do
   if f.parent==native and f:IsVisible() and f:GetEffectiveAlpha()>0 then
    for _,a in ipairs(f.children)do if a:IsVisible() and a:GetEffectiveAlpha()>0 and type(a.texture)=="string" and a.texture:find("Gatherer",1,true) then n=n+1 end end
   end
  end
  return n
 end
 local function markerCheck(v)assert(markerLayers()==(v and 3 or 0),"marker layers "..markerLayers().." expected "..tostring(v))end
 local function questCount(parent)local n=0;for _,r in ipairs(lines)do if not r.nqtHerbThickness and r.parent.parent==parent and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then n=n+1 end end;return n end
 local function herbs(parent)local n=0;for _,r in ipairs(lines)do if r.nqtHerbThickness and r.parent.parent==parent and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then n=n+1 end end;return n end
 local function assertQuest()assert(questCount(Minimap)>0 and questCount(activeCanvas)>0,"quest route visible")end
 local function overlay(v)AT.db.gathererRouteOverlays=v;AT.RefreshGathererRouteOverlays()end
 C_Minimap.GetViewRadius=function()return 250 end;refresh();AT.InitGathererRouteOverlays();grefresh();markerCheck(true);assertQuest()
 if attack=="integration-overlay-toggle" then
   overlay(true);markerCheck(true);assertQuest();assert(herbs(activeCanvas)>0 and herbs(Minimap)>0,"actual overlay missing")
   overlay(false);markerCheck(true);assertQuest();assert(herbs(activeCanvas)==0 and herbs(Minimap)==0)
 elseif attack=="integration-movement" then
   overlay(true)
   local markerFrameCount=#frames
   for j=1,20 do sameGeometry();grefresh();AT.RefreshGathererRouteOverlays();markerCheck(true);assertQuest();assert(herbs(activeCanvas)>0)end
   assert(#frames>=markerFrameCount,"shared frame registry invalid")
 elseif attack=="integration-host-hide" then
   overlay(true);native.shown=false;grefresh();markerCheck(false);assertQuest();assert(herbs(activeCanvas)>0)
   native.shown=true;grefresh();grefresh();markerCheck(true);assertQuest()
 elseif attack=="integration-remove-add" then
   overlay(true);exposed=false;ge("NAME_PLATE_UNIT_REMOVED",token);grefresh();markerCheck(false);assertQuest()
   exposed=true;secondary=true;ge("NAME_PLATE_UNIT_ADDED",token);grefresh();markerCheck(true);assertQuest();assert(herbs(activeCanvas)>0)
 elseif attack=="integration-gather-toggle" then
   overlay(true);AT.db.gathererEnabled=false;AT.RefreshGatherer();markerCheck(false);assertQuest()
   AT.db.gathererEnabled=true;AT.RefreshGatherer();grefresh();markerCheck(true);assertQuest()
 elseif attack=="integration-profession" then
   overlay(true);herb=false;ge("SPELLS_CHANGED");grefresh();markerCheck(false);assertQuest()
   herb=true;ge("SPELLS_CHANGED");grefresh();markerCheck(true);assertQuest()
 elseif attack=="integration-map-closed" then
   overlay(true);WorldMapFrame.shown=false;AT.RefreshGathererRouteOverlays();refresh();grefresh();markerCheck(true)
   assert(questCount(Minimap)>0 and herbs(Minimap)>0)
   WorldMapFrame.shown=true;refresh();AT.RefreshGathererRouteOverlays();grefresh();markerCheck(true);assertQuest();assert(herbs(activeCanvas)>0)
 elseif attack=="integration-route-replace" then
   overlay(true);replacement();refresh();grefresh();markerCheck(true);assertQuest();assert(herbs(activeCanvas)>0)
 else error("bad integration")end
 assert(nativeWrites==0,"unexpected CVar writes")
elseif attack=="retained-world-width" or attack=="retained-mini-width" then''')
cases=["integration-overlay-toggle","integration-movement","integration-host-hide","integration-remove-add","integration-gather-toggle","integration-profession","integration-map-closed","integration-route-replace"]
for c in cases:
 for variant in ["stock","openmap-own"] if c in ("integration-overlay-toggle","integration-movement") else ["stock"]:
  l=LuaRuntime(unpack_returned_tuples=True)
  try:l.execute(src,str(root),variant,False,None,c);print("GREEN",c,variant,flush=True)
  except Exception as e:print("ERROR",c,variant,str(e).splitlines()[0],flush=True)

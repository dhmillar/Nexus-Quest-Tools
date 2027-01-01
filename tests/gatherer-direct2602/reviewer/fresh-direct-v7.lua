-- Public native InitGatherer and genuine event/OnUpdate adapter; each test isolated.
AT.db.gathererObjectFeed=false
local p1=plate
local p2=frame(UIParent);p2.native=true;p2.level=19;p2.scale=.8;p2.w,p2.h=50,30
local hosts={p1,p2};local tokens={"nameplate1","nameplate2"};local states={"npc","object"}
local selected=p1;local selectedIndex=1;local altMap=nil;local blockedHost=nil;local foreignReads=0
local nativeUnits={["nameplate1"]=1,["nameplate2"]=2}
local function checkHost(i)
 local p=hosts[i]
 function p:IsForbidden()return blockedHost==self end
 function p:IsAnchoringSecret()return false end
 function p:GetUnit()
  if self==blockedHost then foreignReads=foreignReads+1;error("unlawful native forbidden unit read")end
  return tokens[i]
 end
 function p:GetFrameLevel()
  if self==blockedHost then foreignReads=foreignReads+1;error("unlawful native forbidden frame read")end
  return self.level
 end
end
checkHost(1);checkHost(2)
C_NamePlate.GetNamePlateForUnit=function(u)
 if u=="softinteract" then return selected end
 local i=nativeUnits[u];if i then if altMap and i==1 then return altMap end;return hosts[i]end
end
local censusRows=nil
C_NamePlate.GetNamePlates=function(...)assert(select("#",...)==0);censusCalls=censusCalls+1;return censusRows end
C_Secrets.CanCompareUnitTokens=function()return false end
UnitIsGameObject=function(u)if u=="softinteract" then if selected then return true end;return nil end;local i=nativeUnits[u];if i and states[i]=="unknown" then return nil elseif i and states[i]=="opaque" then return opaque end;return i and states[i]=="object" or false end
UnitExists=function(u)local i=nativeUnits[u];if i and states[i]=="unknown" then return nil elseif i and states[i]=="opaque" then return opaque end;return i and states[i]=="npc" or false end
UnitGUID=function(u)if u=="softinteract" then return "GameObject-0-1-2-3-4-SOFT"end;return nil end
local function count(p)
 local found=0
 for _,r in ipairs(frames)do
  if r.texture and r.parent and r.parent.parent==p and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.textureAssignment and r.textureAssignment:find("Gatherer",1,true) then
   assert(r.textureAssignment:lower():find("arrow",1,true) and r.tint[4]>0);found=found+1
   local a=r.parent;local pt,relative,rp,x,y=a:GetPoint();assert(pt=="CENTER" and relative==p and rp=="CENTER" and x==0 and y==-48)
   assert(a.level==p.level-1 and a:GetEffectiveScale()==p:GetEffectiveScale())
  end
 end
 return found
end
local stage="initial";local function one(i)
 print("STAGE",scenario,stage,"census",censusCalls,"counts",count(p1),count(p2))
 for j,p in ipairs(hosts)do assert(count(p)==(i==j and 3 or 0),"incorrect physical host marker visibility host "..j.." expected "..tostring(i).." observed "..count(p))end
end
local function selectHost(w,i)selectedIndex=i;selected=hosts[i];refresh(w);wait(w,2)end
local function add(w,i)event(w,"NAME_PLATE_UNIT_ADDED",tokens[i]);wait(w,2)end
local w=init();one(nil)
selectHost(w,2);one(2)
if scenario=="positive-unselected-add-exact-host" then
 states[1]="object";add(w,1);one(2);states[1]="absent";selectHost(w,1);one(1)
elseif scenario=="positive-unselected-add-wrong-reverse" then
 states[1]="object";altMap=p2;add(w,1);one(2);altMap=nil;states[1]="absent";selectHost(w,1);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="positive-unselected-add-forbidden-then-real" then
 states[1]="object";blockedHost=p1;add(w,1);one(2);blockedHost=nil;states[1]="absent";selectHost(w,1);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="positive-unselected-add-early-getunit-nil" then
 states[1]="object";local old=p1.GetUnit;p1.GetUnit=function()return nil end;add(w,1);p1.GetUnit=old
 states[1]="absent";selectHost(w,1);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="positive-census-unselected-then-direct-absence" then
 stage="census";states[1]="object";states[2]="object";selected=nil;censusRows={p1,p2};refresh(w);wait(w,10);one(nil)
 stage="census-reselect-p2";selected=p2;refresh(w);wait(w,2);one(2)
 stage="census-p1-absent";states[1]="absent";selectHost(w,1);one(1)
elseif scenario=="two-physical-contradictions-only-first-cleared" then
 states[2]="npc";refresh(w);one(nil)
 states[1]="object";add(w,1);states[1]="absent";selectHost(w,1);one(1)
 states[2]="absent";selectHost(w,2);one(nil)
 states[2]="object";add(w,2);one(2);states[2]="absent";refresh(w);one(2)
elseif scenario=="select-positive-prior-cannot-launder-new-npc" then
 states[1]="object";add(w,1);states[1]="absent";selectHost(w,1);one(1)
 states[1]="npc";refresh(w);one(nil);states[1]="absent";refresh(w);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="unselected-positive-add-then-remove-before-selection" then
 states[1]="object";add(w,1);one(2);event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);states[1]="absent";wait(w,2);one(2)
 selectHost(w,1);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="unselected-positive-add-remove-before-same-world-pause" then
 states[1]="object";add(w,1);event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);states[1]="absent";wait(w,2)
 AT.db.gathererEnabled=false;AT.RefreshGatherer();one(nil)
 selected=p1;AT.db.gathererEnabled=true;AT.RefreshGatherer();wait(w,3);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="unselected-positive-add-draft-art-refusal-then-remove" then
 stage="art-refused";states[1]="object";add(w,1);refusal=true;failSize=true;states[1]="absent";selectHost(w,1);one(nil)
 stage="art-removed";event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);refusal=false;failSize=false;wait(w,8);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="unselected-positive-add-remove-while-other-direct-absent" then
 states[1]="object";add(w,1);states[2]="absent";refresh(w);one(2)
 event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);states[1]="absent";wait(w,3);one(2)
 selectHost(w,1);one(nil);selectHost(w,2);one(2)
 states[1]="object";add(w,1);states[1]="absent";selectHost(w,1);one(1)
elseif scenario=="unselected-positive-add-actual-remove-new-token-on-same-host" then
 states[1]="object";add(w,1);event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);states[1]="absent";wait(w,2)
 nativeUnits[tokens[1]]=nil;tokens[1]="nameplate3";nativeUnits[tokens[1]]=1
 stage="new-absent-token";selectHost(w,1);one(nil)
 stage="new-positive-token";states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="recovered-unselected-token-temporary-native-unknown" then
 states[1]="object";add(w,1);states[1]="unknown";selectHost(w,1);one(nil)
 states[1]="opaque";refresh(w);wait(w,2);one(nil)
 states[1]="absent";refresh(w);wait(w,2);one(1)
elseif scenario=="recovered-unselected-token-temporary-missing-getunit" then
 states[1]="object";add(w,1);states[1]="absent";local old=p1.GetUnit;p1.GetUnit=function()return nil end;selectHost(w,1);one(nil)
 p1.GetUnit=old;refresh(w);wait(w,3);one(1)
elseif scenario=="recovered-unselected-token-reverse-temporary-foreign" then
 states[1]="object";add(w,1);states[1]="absent";altMap=p2;selectHost(w,1);one(nil)
 altMap=nil;refresh(w);wait(w,3);one(1)
elseif scenario=="retired-unselected-new-token-direct-positive-native-gameobject" then
 states[1]="object";add(w,1);event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);states[1]="absent"
 nativeUnits[tokens[1]]=nil;tokens[1]="nameplate3";nativeUnits[tokens[1]]=1;selectHost(w,1);one(nil)
 states[1]="object";refresh(w);wait(w,4);one(1)
 states[1]="absent";refresh(w);wait(w,2);one(1)
elseif scenario=="presented-recovered-host-retire-new-token-absent" then
 states[1]="object";add(w,1);states[1]="absent";selectHost(w,1);one(1)
 event(w,"NAME_PLATE_UNIT_REMOVED",tokens[1]);wait(w,2);one(nil)
 nativeUnits[tokens[1]]=nil;tokens[1]="nameplate3";nativeUnits[tokens[1]]=1;states[1]="absent";refresh(w);wait(w,3);one(nil)
 states[1]="object";add(w,1);one(1);states[1]="absent";refresh(w);one(1)
elseif scenario=="recovered-unselected-host-pause-positive-current-secondary-after-resume" then
 states[1]="object";add(w,1);AT.db.gathererEnabled=false;AT.RefreshGatherer();one(nil)
 states[1]="object";selected=p1;AT.db.gathererEnabled=true;AT.RefreshGatherer();wait(w,4);one(1)
 states[1]="absent";refresh(w);wait(w,2);one(1)
elseif scenario=="recovered-unselected-host-native-hide-refusal-then-recover" then
 states[1]="object";add(w,1);states[1]="absent";p1.shown=false;selectHost(w,1);one(nil)
 p1.shown=true;refresh(w);wait(w,3);one(1)
elseif scenario=="prior-contradiction-actual-world-reset" then
 states[1]="absent";selectHost(w,1);one(nil);event(w,"PLAYER_LEAVING_WORLD");one(nil)
 event(w,"PLAYER_ENTERING_WORLD");wait(w,3);one(1)
else error("unknown fresh direct")end
assert(foreignReads==0 and nativeWrites==0 and inappropriateWrites==0)
print("PASS DIRECT FRESH",scenario)

local AT={db={enabled=true,vendorIcons=false}}
local combat,instance=false,false
function InCombatLockdown()return combat end
function IsInInstance()return instance end
local requested,writes=0,0
local owner={IsForbidden=function(self)return not not self.forbidden end}
local marker={w=18,h=26,atlas="Quest-Available"}
function marker:GetSize()return self.w,self.h end
function marker:SetSize(w,h)assert(not combat and not owner.forbidden);writes=writes+1;self.w,self.h=w,h end
function marker:GetParent()return owner end
function marker:IsShown()return not self.hidden end
function marker:GetAlpha()return 1 end
function marker:GetAtlas()return self.atlas end
local plate={UnitFrame=owner,unitToken="nameplate1",IsForbidden=function(self)return not not self.forbidden end}
owner.QuestIcon=marker
local list={plate}
C_NamePlate={
 GetNamePlates=function()requested=requested+1;return list end,
 GetNamePlateForUnit=function(u)return u=="nameplate1" and plate or nil end,
}
function UnitGUID(u)return "Creature-0-0-0-0-11-ABC" end
function UnitExists()return true end
function UnitIsPlayer()return false end
function UnitCanAttack()return false end
local function size(w,h)assert(marker.w==w and marker.h==h,tostring(marker.w)..","..tostring(marker.h))end
assert(loadfile("NQT/VendorIcons.lua"))("NQT",AT)
local function refresh(scale) AT.db.rankQuestNPCIconScale=scale;return AT.RefreshRankQuestNPCIconSizes() end
assert(refresh(100)==0 and requested==0 and writes==0)
assert(refresh(150)==1);size(27,39)
assert(refresh(150)==1 and writes==1);size(27,39)
assert(refresh(200)==1);size(36,52)
marker.atlas="Quest-Turnin";assert(refresh(200)==1);size(36,52)
combat=true;assert(refresh(100)==0);size(36,52)
combat=false;assert(refresh(100)==0);size(18,26)
assert(refresh(150)==1);marker.w,marker.h=20,22
assert(refresh(100)==0);size(20,22)
assert(refresh(150)==1);size(30,33)
list={};assert(refresh(150)==0);size(20,22)
list={plate};instance=true;assert(refresh(200)==0);size(20,22)
instance=false;owner.forbidden=true;assert(refresh(200)==0);size(20,22)
owner.forbidden=false;marker.atlas="Raid-Icon-1";assert(refresh(200)==0);size(20,22)
marker.atlas="Quest-Complete";assert(refresh(200)==1);size(40,44)
AT.db.enabled=false;assert(AT.RefreshRankQuestNPCIconSizes()==0);size(20,22)
print("PASS rank quest NPC marker size: available and turn-in, live resize, no layering or CVar changes, restore, foreign sizes, combat, instance, inaccessible and unrelated art")


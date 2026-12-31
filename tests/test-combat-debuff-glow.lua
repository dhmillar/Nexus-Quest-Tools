local path = assert(SOURCE)
local AT={db={enabled=true,smartBuffDruidDebuff=true},char={}}
local combat, secret, indexSecret, active, now=false,false,false,nil,100
local all, queued, writes, reads={},{},0,0
local function object(parent,secure)
    local o={parent=parent,secure=secure,shown=true,mouse=false,alpha=1,points={},attrs={},scripts={},events={}}
    all[#all+1]=o
    local function guard(self) if self.secure then writes=writes+1; assert(not combat,"protected write during combat") end end
    local known={
      GetParent=function(s)return s.parent end, IsProtected=function(s)return not not s.secure end,
      IsForbidden=function()return false end, CanBeAccessedInContext=function()return true end,
      CanChangeProtectedState=function()return not combat end,
      IsVisible=function(s)return s.shown and (not s.parent or s.parent:IsVisible()) end,
      IsShown=function(s)return s.shown end, SetShown=function(s,v)guard(s);s.shown=v end,
      Show=function(s)guard(s);s.shown=true end,Hide=function(s)guard(s);s.shown=false end,
      CreateTexture=function(s) if combat and not ALLOW_COLD then error("cold texture creation denied") end return object(s,false) end,
      CreateFontString=function(s) if combat and not ALLOW_COLD then error("cold font creation denied") end return object(s,false) end,
      SetPoint=function(s,...)guard(s);s.points[#s.points+1]={...} end,
      ClearAllPoints=function(s)guard(s);s.points={}end,
      GetNumPoints=function(s)return #s.points end,GetPoint=function(s,i)return unpack(s.points[i])end,
      SetAllPoints=function(s,r)s.points={{"TOPLEFT",r,"TOPLEFT",0,0},{"BOTTOMRIGHT",r,"BOTTOMRIGHT",0,0}}end,
      SetSize=function(s,w,h)guard(s);s.w=w;s.h=h end,GetSize=function(s)return s.w or 50,s.h or 50 end,
      GetCenter=function()return 500,500 end,GetFrameLevel=function()return 1 end,
      SetTexture=function(s,v)s.texture=v end,GetTexture=function(s)return s.texture end,
      SetColorTexture=function(s,...)s.color={...}end,
      SetAtlas=function(s,v)s.atlas=v end,GetAtlas=function(s)return s.atlas end,
      SetAlpha=function(s,v)s.alpha=v end,GetAlpha=function(s)return s.alpha end,
      SetDesaturated=function(s,v)s.desaturated=v end,IsDesaturated=function(s)return s.desaturated==true end,
      SetText=function(s,v)s.text=v end,GetText=function(s)return s.text or "" end,
      EnableMouse=function(s,v)guard(s);s.mouse=v end,IsMouseEnabled=function(s)return s.mouse end,IsMouseClickEnabled=function(s)return s.mouse end,
      SetAttribute=function(s,k,v)guard(s);s.attrs[k]=v end,GetAttribute=function(s,k)return s.attrs[k]end,
      SetNormalTexture=function(s,v)guard(s);s.normal=object(s,false);s.normal.texture=v end,GetNormalTexture=function(s)return s.normal end,
      SetScript=function(s,k,v)guard(s);s.scripts[k]=v end,GetScript=function(s,k)return s.scripts[k]end,
      RegisterEvent=function(s,k)s.events[k]=true end,UnregisterEvent=function(s,k)s.events[k]=nil end,IsEventRegistered=function(s,k)return s.events[k]==true end,
      SetBackdropBorderColor=function(s,...)s.border={...}end,
    }
    for _,k in ipairs({"SetTexCoord","SetFrameStrata","SetClampedToScreen","SetMovable","SetBackdrop","SetBackdropColor","SetJustifyH","RegisterForDrag","RegisterForClicks","SetFrameLevel","StartMoving","StopMovingOrSizing"}) do known[k]=function(s)guard(s)end end
    return setmetatable(o,{__index=known})
end
UIParent=object(nil,false)
function CreateFrame(_,_,parent,template) return object(parent,template and template:find("SecureAction")~=nil) end
function RegisterStateDriver(s,_,v) writes=writes+1; assert(not combat); s.shown=v=="show" end
function InCombatLockdown()return combat end
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619" end
function UnitClass()return "Druid","DRUID" end
function UnitExists(u)return u=="player" end
function UnitCanAssist()return true end
function UnitIsDeadOrGhost()return false end
function UnitIsConnected()return true end
function UnitFullName()return "Self","Forever" end
function UnitGUID()return "Player-1" end
function IsInRaid()return false end
function GetNumSubgroupMembers()return 0 end
function IsPlayerSpell(id)return id==8946 end
function issecretvalue(v)return v=="opaque" end
C_Spell={GetSpellName=function(id)if id==8946 then return "Cure Poison" end end,
 IsSpellPassive=function()return false end,GetSpellTexture=function()return 136067,136067 end,
 GetSpellInfo=function(id)return {spellID=id,originalIconID=136067} end}
C_Secrets={HasSecretRestrictions=function()return combat end,ShouldAurasBeSecret=function()return secret end,
 ShouldUnitAuraIndexBeSecret=function()return indexSecret end,ShouldUnitIdentityBeSecret=function()return false end}
C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
 assert(not secret and not indexSecret,"restricted aura call");reads=reads+1
 if u=="player" and i==1 and filter=="HARMFUL|RAID" and active then return {isHarmful=true,dispelName=active} end
end}
C_Timer={After=function(_,fn)queued[#queued+1]=fn end,NewTicker=function()return {Cancel=function()end} end}
AT.SyncSmartBuffAction=function()return true end
assert(loadfile(path))("NQT",AT)
AT.InitSmartBuff()
assert(AT.GetSmartDebuffLeft()=="Cure Poison","manual action was not armed")
local manual
for _,f in ipairs(all) do if f.secure and f.attrs.type1=="macro" then manual=f end end
assert(manual and manual.attrs.macrotext1=="/cast [@target,help,nodead][@player] Cure Poison")
local originalMacro=manual.attrs.macrotext1
local watcher=assert(all[2].scripts.OnEvent)
local function event(e,u) watcher(all[2],e,u) end
local function countHalo()
 local n=0
 for _,o in ipairs(all) do if o.color and o:IsVisible() then n=n+1 end end
 return n
end
assert(countHalo()==0,"idle glow")
combat=true; event("PLAYER_REGEN_DISABLED")
local oldWrites=writes
active="Poison";now=101;event("UNIT_AURA","player")
assert(countHalo()==12,"first public combat aura has no complete visible halo")
assert(writes==oldWrites,"secure writes changed")
active=nil;now=102;event("UNIT_AURA","player");assert(countHalo()==0,"removed aura glow persists")
active="Curse";now=103;event("UNIT_AURA","player");assert(countHalo()==0,"wrong school glows")
active="opaque";now=104;event("UNIT_AURA","player");assert(countHalo()==0,"secret school glows")
local before=reads
secret=true;active="Poison";now=105;event("UNIT_AURA","player");assert(countHalo()==0 and reads==before,"global restricted read or glow")
secret=false;indexSecret=true;now=106;event("UNIT_AURA","player");assert(countHalo()==0 and reads==before,"indexed restricted read or glow")
indexSecret=false;now=107;event("UNIT_AURA","player");assert(countHalo()==12,"ordinary recovery")
assert(writes==oldWrites,"secure writes changed")
assert(manual.attrs.macrotext1==originalMacro and manual.attrs.type1=="macro" and manual.mouse and manual.shown,"manual click changed")
before=reads;secret=true;event("ADDON_RESTRICTION_STATE_CHANGED")
assert(countHalo()==0 and reads==before,"restriction notification retained glow or read aura")
print("PASS immediate first public aura, preallocated 12-band halo, clear, wrong school, secret school/global/index, recovery; zero protected writes during combat")

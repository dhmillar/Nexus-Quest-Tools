local file,case=...
local now,owner,class=0,"Player-1-AAAA",1
local slots={[1]=78};local bookKnown={[78]=true};local events,timers,prompts={}, {},{}
local blocked,combat=false,false;local AT={db={enabled=true},char={}}
function issecretvalue(v)return v=="SECRET" end
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
function UnitClass()return "Warrior","WARRIOR",class end
function UnitGUID()return owner end
function InCombatLockdown()return combat end
function UnitInVehicle()return false end
function UnitOnTaxi()return false end
function UnitIsDeadOrGhost()return false end
function GetActionInfo(slot)if slots[slot] then return "spell",slots[slot],"spell" end end
function IsPlayerSpell(id)return bookKnown[id]==true end
C_SpellBook={IsSpellKnown=function(id)return bookKnown[id]==true end};C_Spell={}
C_ActionBar={HasVehicleActionBar=function()return false end,HasOverrideActionBar=function()return false end,HasTempShapeshiftActionBar=function()return false end,IsPossessBarVisible=function()return false end}
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1}}
C_Timer={After=function(delay,fn)timers[#timers+1]={at=now+delay,fn=fn}end}
function CreateFrame()local f={};function f:RegisterEvent(e)events[e]=true end;function f:SetScript(k,v)events.handler=v end;return f end
StaticPopupDialogs={};function StaticPopup_Hide()end
function StaticPopup_Show(key,arg1,arg2,data) if blocked then return nil end;local d=StaticPopupDialogs[key];prompts[#prompts+1]={text=d.text,data=data};return {} end
local function emit(event,...)if events[event] then events.handler(nil,event,...)end end
local function advance(dt)local stop=now+dt;for i=1,100 do table.sort(timers,function(a,b)return a.at<b.at end);local t=timers[1];if not t or t.at>stop then now=stop;return end;table.remove(timers,1);now=t.at;t.fn() end;error("timer runaway")end
assert(loadfile(file))("NQT",AT)
local function expect(n)assert(#prompts==n,case.." prompt count "..#prompts.." expected "..n)end
local function learn(id)bookKnown[id]=true;emit("LEARNED_SPELL_IN_SKILL_LINE",id,1,false)end
if case=="ordinary" then emit("TRAINER_SHOW");learn(284);emit("TRAINER_CLOSED");advance(2);expect(1)
elseif case=="native-learn-no-trainer" then learn(284);advance(8);expect(1)
elseif case=="trainer-reopen" then emit("TRAINER_SHOW");learn(284);emit("TRAINER_CLOSED");advance(.05);emit("TRAINER_SHOW");advance(.05);emit("TRAINER_CLOSED");advance(8);expect(1)
elseif case=="popup-capacity" then emit("TRAINER_SHOW");learn(284);emit("TRAINER_CLOSED");blocked=true;advance(1.5);blocked=false;advance(6);expect(1)
elseif case=="no-learn" then bookKnown[284]=true;emit("TRAINER_SHOW");emit("TRAINER_CLOSED");advance(8);expect(0)
elseif case=="different-class" then class=4;slots[1]=1752;bookKnown={[1752]=true};emit("TRAINER_SHOW");learn(1757);emit("TRAINER_CLOSED");advance(8);expect(1)
elseif case=="spellbook-unreadable-before" then local normal=C_SpellBook.IsSpellKnown;local n=IsPlayerSpell;C_SpellBook.IsSpellKnown=function()return nil end;IsPlayerSpell=function()return nil end;emit("TRAINER_SHOW");C_SpellBook.IsSpellKnown=normal;IsPlayerSpell=n;learn(284);emit("TRAINER_CLOSED");advance(8);expect(1)
elseif case=="learn-guild" then bookKnown[284]=true;emit("LEARNED_SPELL_IN_SKILL_LINE",284,1,true);advance(8);expect(0)
elseif case=="learn-other-class" then learn(1757);advance(8);expect(0)
elseif case=="learn-preexisting-higher" then bookKnown[285]=true;learn(284);advance(8);expect(0)
elseif case=="slot-replaced" then learn(284);slots[1]=772;advance(8);expect(0)
elseif case=="owner-changed" then learn(284);owner="Player-1-BBBB";advance(8);expect(0)
elseif case=="combat-deferred" then combat=true;learn(284);advance(12);expect(0);combat=false;emit("PLAYER_REGEN_ENABLED");advance(8);expect(1)
elseif case=="late-spellbook" then emit("LEARNED_SPELL_IN_SKILL_LINE",284,1,false);advance(1.5);bookKnown[284]=true;advance(5);expect(1)
elseif case=="duplicate" then learn(284);advance(.3);learn(284);advance(8);expect(1)
elseif case=="two-rank-batch" then emit("TRAINER_SHOW");learn(284);learn(285);emit("TRAINER_CLOSED");advance(8);expect(1);assert(prompts[1].data.rows[1].to==285)
elseif case=="popup-static" then learn(284);advance(8);expect(1);assert(prompts[1].text=="You learned higher spell ranks. Update your action bars?")
else error(case) end
print("PASS",case)

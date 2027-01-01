if CASE=="late-template-first-combat" then Enum.CustomAuraButtonDispelTypeTextureStyle=nil end
if CASE=="wrong-native-build" then GetBuildInfo=function()return "1.60.1","71618"end end
assert(loadfile(SOURCE))("NQT",AT);AT.InitSmartBuff()
local driver,manual
for _,f in ipairs(all)do if f.events.UNIT_AURA and f.scripts.OnEvent then driver=f end;if f.secure and f.attrs.type1=="macro" then manual=f end end
assert(driver and manual)
local function event(e,u)assert(driver.events[e],e);driver.scripts.OnEvent(driver,e,u)end
local function want(v,label)assert(engineGlow()==v,CASE.." "..label.." actual "..engineGlow());assert(visualReads==0)end
if CASE=="late-template-first-combat" or CASE=="wrong-native-build" then
 assert(#native==0 and declared==0)
 combat=true;secret=true;local oldWrites,oldReads=writes,reads
 event("PLAYER_REGEN_DISABLED");want(0,"first combat/no native yet")
 Enum.CustomAuraButtonDispelTypeTextureStyle={PreserveAsset=3}
 GetBuildInfo=function()return "1.60.1","71619"end
 ownSchool="Poison";event("UNIT_AURA","player");want(0,"late template in combat cannot allocate")
 assert(#native==0 and writes==oldWrites and reads==oldReads)
 combat=false;secret=false;now=101;event("PLAYER_REGEN_ENABLED")
 assert(#native==1 and #native[1].registered==4 and not native[1].enabled)
 ownSchool=nil;combat=true;secret=true;local w,r=writes,reads
 event("PLAYER_REGEN_DISABLED");want(0,"second combat no aura yet")
 ownSchool="Poison";event("UNIT_AURA","player");want(4,"first actual aura")
 assert(writes==w and reads==r)
else
 assert(CASE=="partial-registered-textures")
 assert(#native==1 and #native[1].registered==2 and not native[1].host.shown and not native[1].enabled)
 local w,r=writes,reads
 ownSchool="Poison";combat=true;secret=true;event("PLAYER_REGEN_DISABLED");want(0,"partial host never visible")
 event("UNIT_AURA","player");want(0,"partial cannot expose registered two textures")
 assert(writes==w and reads==r)
 combat=false;secret=false;partialRecover=true;now=101;event("PLAYER_REGEN_ENABLED")
 assert(#native==2 and #native[2].registered==4 and not native[1].host.shown and not native[1].enabled)
 ownSchool=nil;combat=true;secret=true;w,r=writes,reads
 event("PLAYER_REGEN_DISABLED");want(0,"recovered no aura")
 ownSchool="Poison";event("UNIT_AURA","player");want(4,"only full four textures")
 assert(not native[1].host.shown and not native[1].enabled and writes==w and reads==r)
end
print("PASS INDEPENDENT LATE",CASE,#native,declared,visualReads)

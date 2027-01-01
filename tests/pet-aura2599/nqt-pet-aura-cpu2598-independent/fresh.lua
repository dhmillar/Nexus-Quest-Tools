local case=CASE
auraDriver.onEvent(auraDriver,"SPELLS_CHANGED")
local function named()
 for _,f in ipairs(frameList)do if f~=auraDriver and f.events.NAME_PLATE_UNIT_ADDED then return f end end
end
local function findNamed(name)
 for _,f in ipairs(frameList)do if f.petName and f.petName.text==name then return f end end
end
local function visual(d)
 return table.concat({tostring(d and d.shown),tostring(d and d.value),tostring(d and d.dispel and d.dispel.shown),tostring(d and d.dispel and d.dispel.texture)},"|")
end
local results={}
local function stamp(label,d)
 results[#results+1]={label=label,visual=visual(d),own=visual(ownBar),guid=guidCalls,ownAura=auraReads.pet or 0,catAura=auraReads.nameplate9 or 0,wolfAura=auraReads.nameplate13 or 0,cvars=#writes,frames=created}
end
if case=="named-only-active-and-unlisted" then
 AT.db.petBarEnabled=false
 AT.SetFriendlyPetBarNames("Cat");AT.RefreshPetBar()
 local d=assert(findNamed("Cat"));assert(d.shown and not ownBar.shown)
 catAuras={{dispelName="Poison",icon=55}}
 reset();event("party1pet");assert(d.dispel.shown and d.dispel.texture==55);stamp("same alias",d)
 reset();event("nameplate11");assert(d.dispel.texture==55 and next(auraReads)==nil);stamp("unlisted no read",d)
elseif case=="named-configured-empty-delayed-add" then
 listed={mine,npc,enemy,protected}
 AT.SetFriendlyPetBarNames("Cat")
 assert(not findNamed("Cat"))
 reset();storm();assert(next(auraReads)==nil);stamp("before add",nil)
 listed={mine,other,npc,enemy,protected}
 local n=assert(named());n.onEvent(n,"NAME_PLATE_UNIT_ADDED","nameplate9")
 local d=assert(findNamed("Cat"));assert(d.shown)
 catAuras={{dispelName="Poison",icon=56}}
 reset();event("party1pet");assert(d.dispel.shown and d.dispel.texture==56);stamp("after add",d)
elseif case=="named-health-hidden-recovery" then
 AT.SetFriendlyPetBarNames("Cat")
 local d=assert(findNamed("Cat"))
 local rawHealth=UnitHealth
 UnitHealth=function(u)if u=="nameplate9" then return nil end return rawHealth(u)end
 local n=assert(named());n.onUpdate(n,.2);assert(not d.shown)
 reset();event("nameplate9");stamp("hidden ownership retained",d)
 UnitHealth=rawHealth;n.onUpdate(n,.2);assert(d.shown)
 catAuras={{dispelName="Poison",icon=57}}
 reset();event("nameplate9");assert(d.dispel.shown and d.dispel.texture==57);stamp("recovered",d)
elseif case=="own-native-recycle-with-empty-names" then
 ownAuras={{dispelName="Poison",icon=58}}
 reset();event("pet");assert(ownBar.dispel.shown);stamp("visible",nil)
 local old=ownership;ownership="nameplate99"
 -- Native pet lookup no longer resolves previous physical owner.
 direct=nil
 reset();event("nameplate7");assert(not ownBar.shown and not ownBar.dispel.shown);stamp("stale plate retired",nil)
 direct=mine;ownership=old
 auraDriver.onEvent(auraDriver,"UNIT_PET","player")
 ownAuras={{dispelName="Poison",icon=59}}
 reset();event("pet");assert(ownBar.shown and ownBar.dispel.texture==59);stamp("replacement recovered",nil)
elseif case=="actual-roster-two-named" then
 local p=plate("nameplate13");p.UnitFrame=stock(.7);p.UnitFrame.GetParent=function()return p end
 p.IsProtected=function()return false end;p.GetUnit=function(self)return self.namePlateUnitToken end;p.UnitFrame.IsProtected=function()return false end
 listed[#listed+1]=p
 local ng=UnitGUID;UnitGUID=function(u)if u=="nameplate13" or u=="party2pet" then guidCalls=guidCalls+1;return "Pet-0-0-0-0-23-BB" end return ng(u)end
 local nn=UnitName;UnitName=function(u)if u=="nameplate13" then return "Wolf" end return nn(u)end
 local op=UnitIsOtherPlayersPet;UnitIsOtherPlayersPet=function(u)return u=="nameplate13" or op(u)end
 local rawAura=C_UnitAuras.GetAuraDataByIndex;local wolfAuras={{dispelName="Poison",icon=61}}
 C_UnitAuras.GetAuraDataByIndex=function(u,i,...)if u=="nameplate13" then auraReads[u]=(auraReads[u] or 0)+1;return wolfAuras[i]end return rawAura(u,i,...)end
 AT.SetFriendlyPetBarNames("Cat, Wolf")
 local c=assert(findNamed("Cat"));local d=assert(findNamed("Wolf"));assert(c.shown and d.shown)
 catAuras={{dispelName="Poison",icon=60}}
 reset();event("party1pet");assert(c.dispel.texture==60 and not auraReads.nameplate13);stamp("Cat alias",c)
 reset();event("party2pet");assert(d.dispel.texture==61 and not auraReads.nameplate9);stamp("Wolf alias",d)
 -- Native name removal retires only Cat; Wolf still receives directly.
 listed={mine,p,npc,enemy,protected};local n=assert(named());n.onEvent(n,"NAME_PLATE_UNIT_REMOVED","nameplate9")
 assert(not c.shown and d.shown);wolfAuras={}
 reset();event("nameplate13");assert(not d.dispel.shown and not auraReads.nameplate9);stamp("only Wolf remains",d)
elseif case=="native-aura-reader-error-recovery" then
 local rawAura=C_UnitAuras.GetAuraDataByIndex
 ownAuras={{dispelName="Poison",icon=62}}
 reset();event("pet");assert(ownBar.dispel.shown);stamp("ready",nil)
 C_UnitAuras.GetAuraDataByIndex=function(u,i,...) auraReads[u]=(auraReads[u] or 0)+1;error("native aura inaccessible")end
 reset();event("pet");assert(not ownBar.dispel.shown);stamp("reader denied",nil)
 C_UnitAuras.GetAuraDataByIndex=rawAura
 reset();event("nameplate7");assert(ownBar.dispel.shown and ownBar.dispel.texture==62);stamp("reader restored",nil)
elseif case=="disabled-during-active-pet-aura" then
 ownAuras={{dispelName="Poison",icon=63}}
 reset();event("pet");assert(ownBar.dispel.shown);stamp("ready",nil)
 AT.db.petBarEnabled=false;AT.RefreshPetBar();assert(not auraDriver.events.UNIT_AURA and not ownBar.shown)
 reset();stamp("disabled",nil)
 AT.db.petBarEnabled=true;AT.RefreshPetBar();assert(auraDriver.events.UNIT_AURA and ownBar.shown)
 reset();event("nameplate7");assert(ownBar.dispel.shown and ownBar.dispel.texture==63);stamp("enabled",nil)
elseif case=="named-census-unavailable-keeps-exact-owner" then
 AT.SetFriendlyPetBarNames("Cat");local d=assert(findNamed("Cat"));assert(d.shown)
 local raw=C_NamePlate.GetNamePlates;C_NamePlate.GetNamePlates=function()return nil end
 local n=assert(named());n.onUpdate(n,.2);assert(d.shown)
 catAuras={{dispelName="Poison",icon=64}}
 reset();event("party1pet");assert(d.dispel.shown and d.dispel.texture==64);stamp("census unavailable exact receipt",d)
 C_NamePlate.GetNamePlates=raw
 n.onUpdate(n,.2)
 reset();event("nameplate9");assert(d.dispel.texture==64);stamp("census recovered",d)
else error(case)end
return results

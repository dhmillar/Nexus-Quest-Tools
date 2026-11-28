local AT={}
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
local exact,refs,roles,maps={},AT.TownServiceClassicReference,{},{ }
for _,p in ipairs(AT.TownServiceData) do exact[p.id..":"..p.role]=true end
assert(type(refs)=="table" and #refs>=620)
local function count(t)local n=0;for _ in pairs(t) do n=n+1 end;return n end
local ids,placed={},{}
for _,p in ipairs(refs) do
    assert(type(p.id)=="number" and p.id>0 and p.id%1==0 and type(p.map)=="number" and p.map>=1411 and p.map<=1458)
    assert(type(p.name)=="string" and p.name~="" and type(p.role)=="string" and p.role~="")
    assert(p.faction==0 or p.faction==1 or p.faction==2)
    assert(p.x>.015 and p.x<.985 and p.y>.015 and p.y<.985)
    assert(not exact[p.id..":"..p.role],"direct Forever service coverage must supersede Classic reference "..p.id..":"..p.role)
    maps[p.map],roles[p.role],ids[p.id]=true,true,true
    local key=("%d:%s:%d"):format(p.id,p.role,p.map)
    assert(not placed[key]);placed[key]=p
end
assert(count(maps)>=34 and count(ids)>=465)
assert(placed["5111:innkeeper:1455"].faction==1 and placed["5111:innkeeper:1455"].x>.16 and placed["5111:innkeeper:1455"].x<.21,"Ironforge Innkeeper Firebrew")
assert(exact["10056:stable"],"Alassin upgraded from Classic to a current Forever sighting")
assert(not placed["7942:vendor:1444"] and not placed["7736:innkeeper:1444"],"never substitute a confirmed Feathermoon pin")
assert(roles.stable and roles.class and roles.profession and roles.bank and roles.flight and roles.innkeeper)
print(("PASS %d historical reference rows for %d exact IDs on %d calibrated zone maps"):format(#refs,count(ids),count(maps)))



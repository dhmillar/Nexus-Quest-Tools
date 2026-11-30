local A={}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local function listed(q,item) local out={} for _,n in ipairs(A.GetQuestDropMobNames(item,q) or {})do out[n]=true end;return out end
local forest=listed(3128,9592)
local group=listed(92741,254378)
assert(forest["Wandering Forest Walker"],"retains valid existing fallback")
for _,n in ipairs({"Vicious Owlbeast","Primitive Owlbeast","Savage Owlbeast"})do assert((not not forest[n])~=before)end
assert((not not group["Shadowgale Shriekling"])~=before)
if not before then
 local ids={{3128,9592,"Vicious Owlbeast",2927,12238},{3128,9592,"Primitive Owlbeast",2928,12238},{3128,9592,"Savage Owlbeast",2929,12238},{92741,254378,"Shadowgale Shriekling",256092,142400}}
 for _,r in ipairs(ids) do local q,item,n,id,art=unpack(r)
  local a,b=A.GetQuestMobDisplayID(n,true,q,item)
  assert(a==art and b==id,"exact identity despite shared owlbeast art")
  assert(not A.GetQuestMobDisplayID("Different creature",true,q,item,id))
 end
 assert(not listed(92742,254378)["Shadowgale Shriekling"],"does not expose out-of-quest sources")
 assert(not listed(3128,9589)["Primitive Owlbeast"],"do not modify a separate objective")
 locale="frFR";assert(not A.GetQuestDropMobNames(254378,92741))
end
print("PASS quest-scoped positive loot targets and existing art; before="..tostring(before))

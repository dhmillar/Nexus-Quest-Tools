local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2] or root
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(q)if q==278 then return live end end}
local function load(override)
 local A={}
 for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
  local dir=(m=="QuestMobData" or m=="LevelGuide") and override or root
  assert(loadfile(dir.."/"..m..".lua"))("NQT",A)
 end
 return A
end
local old,new=load(root),load(patch)
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 local function sources(A,item,quest)return table.concat(A.GetQuestDropMobNames(item,quest) or {},";")end
 local tears=sources(new,2939,278)
 assert(tears:find("Daggerfang",1,true),"exact Loch crocolisk source missing")
 for _,n in ipairs({"Loch Crocolisk","Large Loch Crocolisk"})do assert(tears:find(n,1,true))end
 assert(#new.GetQuestDropMobNames(2939,278)==3)
 local display,id=new.GetQuestMobDisplayID("Daggerfang",true,278,2939)
 assert(display==146652 and id==270693)
 for _,item in ipairs({2606,2607})do assert(sources(new,item,278)==sources(old,item,278)) end
 assert(sources(new,279591,86758)=="Daggerfang","separate knife quest unchanged")
 assert(sources(new,2939,86758)==sources(old,2939,86758))
 local function goal()return new.GetLevelGuideActionText({id=278,held=true,status="In log"})end
 for _,word in ipairs({"Lurker Venom","Loch Modan","Crocolisk Tear","Mo'grosh Crystal","northeast","Chief Engineer Hinderweir"})do
  assert(goal():find(word,1,true),"missing guide detail "..word)
 end
 live={{text="Native venom progress: 0/1",finished=false,numFulfilled=0,numRequired=1}}
 assert(goal():find("Native venom progress: 0/1",1,true));live=nil
end
print("PASS A Dark Threat Looms exact Crocolisk Tear actor, independent knife, unaffected materials and live guide")

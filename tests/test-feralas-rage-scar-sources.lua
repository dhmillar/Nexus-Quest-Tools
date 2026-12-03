local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={};local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==7733 or id==7734 or id==2973 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,lc in ipairs({"enUS","enGB"})do locale=lc
 for _,q in ipairs({7733,7734})do
  local names=AT.GetQuestDropMobNames(18947,q)
  assert(table.concat(names,";")=="Elder Rage Scar;Ferocious Rage Scar;Lurking Feral Scar;Rage Scar Yeti","four exact hide targets for "..q)
  local model,actor=AT.GetQuestMobDisplayID("Lurking Feral Scar",true,q,18947)
  assert(model==3207 and actor==7848)
  local text=goal(q);assert(text:find("10 Rage Scar Yeti Hides",1,true) and text:find("Rage Scar Hold",1,true))
  local own=q==7733 and "Pratt McGrubben" or "Jangdor Swiftstrider"
  local wrong=q==7734 and "Pratt McGrubben" or "Jangdor Swiftstrider"
  assert(text:find(own,1,true) and not text:find(wrong,1,true))
 end
 assert(not goal(7738):find("10 Rage Scar Yeti Hides",1,true))
 assert(goal(2973):find("10 Iridescent Sprite Darter Wings",1,true) and goal(2973):find("west of Camp Mojache",1,true))
 assert(table.concat(AT.GetQuestDropMobNames(9369,2973),";")=="Sprite Darter","don't target captured NPC")
 live={{text="Live hides: 8/10",finished=false,numFulfilled=8,numRequired=10}}
 assert(goal(7733):find("8/10",1,true) and goal(7734):find("8/10",1,true));live=nil
end
print("PASS verified Feralas targets, faction-specific recipients, outdoor Sprite Darter cue and live precedence")

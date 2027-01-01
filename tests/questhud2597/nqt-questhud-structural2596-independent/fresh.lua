local function progress()
 local a,b=AT.GetRankQuestHighlight(12);return tostring(a)..":"..tostring(b)
end
local function held(q)
 for _,e in ipairs(entries)do if e.questID==q then return true end end
 return false
end
local function remove(q)
 for j,e in ipairs(entries)do if e.questID==q then table.remove(entries,j);return end end
end
local function capture()
 local m=AT.BuildQuestHUDModel(1434,"Stranglethorn Vale",map,false,false,false,false)
 local out={};for q,r in pairs(m.rows)do
  out[q]={title=r.title,complete=r.complete,partyOnly=r.partyOnly,partyPending=r.partyPending,origin=r.origin,destination=r.destination}
 end
 for z,b in pairs(m.zones)do
  for q,r in pairs(b.rows)do out["z:"..tostring(z)..":"..q]={name=b.name,kind=r.kind}end
 end
 return out,m
end
if mode=="progress-native-table-reuse" then
 local native={text="Collect evidence: 2/5",numFulfilled=2,numRequired=5,finished=false}
 local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(q)if q==12 then return {native} end return old(q) end
 pulse("QUEST_LOG_UPDATE");local first=progress()
 pulse("QUEST_LOG_UPDATE");local stationary=progress()
 native.text="Collect evidence: 3/5";native.numFulfilled=3
 pulse("QUEST_LOG_UPDATE");assert(progress()=="inside:true")
 pulse("QUEST_LOG_UPDATE");local stationary=progress()
 native.finished=true;pulse("QUEST_LOG_UPDATE");assert(progress()=="inside:true")
 return {first,progress()}
elseif mode=="progress-opaque-required-finished" then
 pulse("QUEST_LOG_UPDATE")
 stepRequired=opaque;stepFinished=opaque;pulse("QUEST_LOG_UPDATE")
 assert(progress()=="inside:false")
 stepRequired=5;stepFinished=false;pulse("QUEST_LOG_UPDATE");local stationary=progress()
 stepCount=3;pulse("QUEST_LOG_UPDATE");assert(progress()=="inside:true")
 return progress()
elseif mode=="progress-text-fallback" then
 pulse("QUEST_LOG_UPDATE");stepCount=nil;stepText="Collect evidence: in progress";pulse("QUEST_LOG_UPDATE")
 assert(progress()=="inside:true")
 pulse("QUEST_LOG_UPDATE");local stationary=progress()
 stepText="Collect evidence: recovered";pulse("QUEST_LOG_UPDATE");assert(progress()=="inside:true")
 return progress()
elseif mode=="progress-complete-reaccept" then
 pulse("QUEST_LOG_UPDATE")
 local orig=C_QuestLog.ReadyForTurnIn;local ready=true
 C_QuestLog.ReadyForTurnIn=function(q)if q==12 then return ready end return orig(q)end
 pulse("QUEST_LOG_UPDATE");assert(AT.GetLevelGuideQuestLog()[12].complete)
 ready=false;stepCount=1;pulse("QUEST_LOG_UPDATE");local stationary=progress()
 stepCount=2;pulse("QUEST_LOG_UPDATE");assert(progress()=="inside:true")
 return progress()
elseif mode=="consumer-snapshot-isolation" then
 local first,m=capture();assert(m.rows[12])
 local r=m.rows[12];r.title="View-only modification";r.destination=999
 for _,b in pairs(m.zones)do b.name="View-only group" end
 local second,m2=capture();assert(m2.rows[12]~=r and m2.rows[12].title~="View-only modification")
 assert(second[12].destination~=999)
 return {first=first,second=second}
elseif mode=="native-name-packet-isolation" then
 -- Native returns reusable table; unrelated later native candidate edits never alter published index.
 local first=capture()
 for _,r in ipairs(zoneRows)do if r.mapID==1434 then r.name="Changed provider name";break end end
 entries[1].title="Stranglethorn Vale"
 pulse("QUEST_LOG_UPDATE")
 local second=capture()
 return {first=first,second=second}
elseif mode=="native-name-collision-lifecycle" then
 entries[1].title="Duskwood"
 local _,m1=capture()
 local first=AT.BuildQuestHUDModel(1434,"Duskwood",map,false,false,false,false)
 local second=AT.BuildQuestHUDModel(nil,nil,map,false,false,false,false)
 -- Current override and duplicate explicit map name never propagate into next model.
 assert(first.zones[1434].name=="Duskwood")
 assert(second.zones[1431].rows[15] and not second.zones[1434].rows[15])
 return {first.zones[1434].name,second.zones[1431].rows[15].kind,m1.zones[1434].name}
elseif mode=="party-tail-and-clear" then
 local active=true;local pending=true;local trims,clears=0,0
 C_QuestLog.IsOnQuest=held
 AT.IsQuestPartyProgressActive=function()return active end
 AT.GetQuestPartySnapshot=function(q)if q==12 then return {pending=pending}end end
 AT.TrimRankQuestPartyProgress=function(k)trims=trims+1 end
 AT.ClearRankQuestPartyProgress=function()clears=clears+1 end
 pulse("QUEST_LOG_UPDATE")
 local first=capture();assert(first[12].partyPending==true)
 remove(12)
 -- Deliver actual registered native event, with the native turn-in ID.
 for _,f in ipairs(objs)do if f.registeredEvents and f.registeredEvents.QUEST_TURNED_IN and f.scripts.OnEvent then f.scripts.OnEvent(f,"QUEST_TURNED_IN",12,1200,0) end end
 advance(.2)
 local second=capture();assert(second[12] and second[12].partyOnly==true)
 active=false
 pulse("QUEST_LOG_UPDATE")
 local third=capture();assert(not third[12] and clears>0)
 return {first=first,second=second,third=third,clears=clears,trims=trims}
end
error("unknown mode")

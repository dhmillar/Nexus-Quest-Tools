local function serialize(m)
 local out={}
 for q,row in pairs(m.rows or {})do
  out["row:"..q]=table.concat({row.title or "",tostring(row.complete),tostring(row.origin),tostring(row.destination),tostring(row.targetMap),tostring(row.dungeon),tostring(row.classQuest)},"|")
 end
 for z,b in pairs(m.zones or {})do
  for q,e in pairs(b.rows)do out["zone:"..tostring(z)..":"..q]=tostring(e.kind).."|"..tostring(b.name) end
 end
 for z,b in pairs(m.dungeons or {})do
  for q,e in pairs(b.rows)do out["dungeon:"..z..":"..q]=tostring(e.kind) end
 end
 out.current=tostring(m.current);out.total=m.total
 return out
end
local function capture(zone,name)
 return serialize(AT.BuildQuestHUDModel(zone,name,map,false,false,false,false))
end
if mode=="churn" or mode=="collapsed-churn" then
 if mode=="collapsed-churn" then AT.db.questHUDCollapsed=true;AT.RefreshQuestHUD()end
 local before=snapshot();local b=objectiveCount
 collectgarbage("collect");local h=collectgarbage("count");collectgarbage("stop");local t=os.clock()
 for i=1,600 do pulse("QUEST_LOG_UPDATE")end
 local burst=collectgarbage("count")-h;local wall=os.clock()-t
 collectgarbage("restart");collectgarbage("collect")
 local d=delta(before);d.objective=objectiveCount-b;d.frames=#objs;d.heapBurstKB=burst;d.retainedKB=collectgarbage("count")-h;d.wall=wall
 return d
elseif mode=="memberships" then
 return capture(1434,"Stranglethorn Vale")
elseif mode=="ambiguity" then
 entries[1].title="Duskwood"
 return capture(nil,nil)
elseif mode=="current-override" then
 entries[1].title="Duskwood"
 return capture(1434,"Duskwood")
elseif mode=="cache-isolation" then
 entries[1].title="Duskwood"
 local first=capture(1434,"Duskwood")
 local second=capture(nil,nil)
 return {first=first,second=second}
elseif mode=="native-quest-order" then
 local first=capture(nil,nil)
 entries[#entries+1]={questID=21,title="New quest"}
 dest[21]=1434;entries[3].questID=22
 pulse("SUPER_TRACKING_CHANGED")
 return {first=first,second=capture(nil,nil)}
elseif mode=="provider-zone-change" then
 local first=capture(1434,"Stranglethorn Vale")
 map=501;pulse("ZONE_CHANGED_NEW_AREA")
 entries[1].title="Duskwood"
 return {first=first,second=capture(1431,"Duskwood")}
elseif mode:match("^progress%-") then
 local function stamp()
  local a,b=AT.GetRankQuestHighlight(12)
  return tostring(a)..":"..tostring(b)
 end
 local initial=stamp();assert(initial=="inside:false")
 pulse("QUEST_LOG_UPDATE");local stationary=stamp();assert(stationary==initial)
 if mode=="progress-count" then
  stepCount=3;stepText="Collect evidence: 3/5"
  pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:true")
 elseif mode=="progress-required-only" then
  stepRequired=6;stepText="Collect evidence: 2/6"
  pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:false")
 elseif mode=="progress-finished" then
  stepFinished=true;pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:true")
 elseif mode=="progress-missing-then-recover" then
  objectiveMode="missing";pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:false")
  objectiveMode="ordinary";stepCount=3;stepText="Collect evidence: 3/5"
  pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:true")
 elseif mode=="progress-opaque-recovery" then
  objectiveMode="opaque";pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:false")
  objectiveMode="ordinary";stepCount=3;stepText="Collect evidence: 3/5"
  pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:true")
 elseif mode=="progress-multiple-objectives" then
  objectiveMode="sparse";pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:false")
  stepCount=3;stepText="Collect evidence: 3/5";pulse("QUEST_LOG_UPDATE");assert(stamp()=="inside:true")
 else error("unknown progress mode") end
 return {initial=initial,stationary=stationary,final=stamp(),objectiveReads=objectiveCount}
end
error("unknown mode")

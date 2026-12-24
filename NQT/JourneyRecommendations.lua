-- Pure Journey recommendations from a fresh Level Guide snapshot.
-- This module never accepts, turns in, tracks, moves or chooses a game action.
local _,AT=...
local kinds={zone=true,dungeon=true}
local primary={turn_in=true,objective=true,pick_up=true}
local profiles={balanced={1,1,1},quick={1,1.5,.8},experience={1.65,.40,.65},rewards={.85,1,1.5}}
local function number(v)
 return type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function id(v)return number(v) and v>0 and v%1==0 end
local function scoreN(v,cap) return number(v) and math.min(cap,math.max(0,v)) or 0 end
local function text(v) return type(v)=="string" and v~="" and v or nil end
local function flag(v) return (not issecretvalue or not issecretvalue(v)) and v==true end
local function classify(q,locked)
 -- Rows in the prerequisite bucket are previews, even if retained fields
 -- contain an old offer or held state. A genuine journal row is separate.
 if locked or q.locked or q.status=="Locked follow-up" then return "locked","strict_or_documented_chain" end
 if q.status=="Turn in" and q.held then return "turn_in","quest_log" end
 if q.held then return "objective","quest_log" end
 if q.status=="Pick up" then return "pick_up","live_offer" end
 if q.status=="Recorded start" then return "investigate","recorded_hint" end
 return "unknown","unknown"
end
local priority={turn_in=5,objective=4,pick_up=3,locked=2,investigate=1,unknown=0}
local function routeProof(s,q,action)
 local p=type(s)=="table" and s.route
 if type(p)~="table" or p.verified~=true or p.questID~=q or p.action~=action
   or not id(p.map) or not number(p.x) or not number(p.y) or p.x<=0 or p.y<=0 or p.x>=1 or p.y>=1 then return end
 return {map=p.map,x=p.x,y=p.y,yards=number(p.yards) and scoreN(p.yards,100000) or nil}
end
local function compare(a,b,preferScore)
 if a.priority~=b.priority then return a.priority>b.priority end
 if preferScore then
  if a.actionable~=b.actionable then return a.actionable end
  -- For explicit Quick/XP, use the actual eligible same-stage work.
  -- Authored order is still the Balanced default and a tie-breaker;
  -- it cannot override a deliberate strategy or unlock another stage.
  if a.actionable and a.score~=b.score then return a.score>b.score end
 end
 if (a.sequenceRank~=nil)~=(b.sequenceRank~=nil) then return a.sequenceRank~=nil end
 if a.sequenceRank and a.sequenceRank~=b.sequenceRank then return a.sequenceRank<b.sequenceRank end
 if a.score~=b.score then return a.score>b.score end
 if a.id~=b.id then return a.id<b.id end
 return tostring(a.placeID)<tostring(b.placeID)
end
local function choosePlace(a,b)
 if a.evidence~=b.evidence then return a.priority>b.priority end
 if a.kind~=b.kind then
  -- Explicit dungeon categories beat a pickup zone mirror; category survives UI filtering.
  return a.kind=="dungeon"
 end
 if a.localArea~=b.localArea then return a.localArea end
 return compare(a,b)
end
function AT.BuildJourneyRecommendations(snapshot,profile)
 snapshot=type(snapshot)=="table" and snapshot or {}
 profile=type(profile)=="table" and profile or {}
 local weight=profiles[profile.strategy] or profiles.balanced
 local max=number(profile.limit) and math.min(30,math.max(1,math.floor(profile.limit))) or 12
 local world=profile.zoneID or snapshot.currentMap or snapshot.current
 if not id(world) then world=nil end
 local here=profile.placeID
 if not id(here) and not text(here) then here=nil end
 local slots=number(profile.freeSlots) and math.max(0,math.floor(profile.freeSlots)) or nil
 local allowDungeon=profile.dungeons==true
 local catchup=type(profile.catchup)=="table" and profile.catchup or {}
 local signals=type(profile.signals)=="table" and profile.signals or {}
 local rowsByQuest,plans,negative={}, {}, {}
 local rowsSeen=0
 for _,p in ipairs(type(snapshot.places)=="table" and snapshot.places or {}) do
  if type(p)=="table" and kinds[p.kind] and (id(p.id or p.map) or text(p.id)) then
   local placeID=p.id or p.map
   for phase=1,2 do
    local a
    if phase==1 then a=p.quests else a=p.lockedChains end
    for _,q in ipairs(type(a)=="table" and a or {}) do
     if type(q)=="table" and id(q.id) and rowsSeen<24000 then
      rowsSeen=rowsSeen+1
      local action,evidence=classify(q,phase==2)
      local allowed,reason=primary[action]==true,nil
      local s=signals[q.id]
      -- Negative guards are authoritative; positive hints cannot upgrade catalog rows.
      if type(s)=="table" then
       if s.completed==true then action,allowed,reason="complete",false,"completed"
       elseif s.eligible==false then allowed,reason=false,"not_eligible"
       elseif action=="pick_up" and s.offer==false then allowed,reason=false,"offer_lost" end
      end
      -- Current held failure or unavailable state is a negative fact,
      -- not an actionable objective. Native failure can arrive after a
      -- snapshot was painted. A second zone/dungeon mirror cannot erase
      -- the same quest's positive negative-state evidence.
      local failed=flag(q.journeyFailed) or type(s)=="table" and flag(s.failed)
      local unavailable=flag(q.journeyUnavailable)
      if failed or unavailable then
       if failed or not negative[q.id] then negative[q.id]=failed and "failed" or "not_eligible" end
       if action~="complete" then allowed,reason=false,negative[q.id] end
      end
      if not reason and p.kind=="dungeon" and not allowDungeon then allowed,reason=false,"dungeon_opt_in"
      elseif not reason and action=="pick_up" and slots==0 then allowed,reason=false,"log_full"
      elseif not reason and action=="pick_up" and slots==nil then allowed,reason=false,"capacity_unknown"
      elseif not reason and not primary[action] then reason=action=="locked" and "prerequisite" or "unconfirmed" end
      local r=routeProof(s,q.id,action)
      local xpConfirmed=number(q.exactXP) and q.exactXP>=0
      local estimate,relative=q.estimatedXP,q.potential
      -- Match Top 10 for outdoor starts. The legacy conversion ratio
      -- can depend on unrelated held rewards. Missing stays unknown.
      if action=="pick_up" and p.kind=="zone" and q.levelingForecast==true
       and number(relative) and relative>0 then
       estimate,relative=q.levelingEstimatedXP,q.levelingPotential
      end
      local xp=xpConfirmed and scoreN(q.exactXP,250000) or scoreN(estimate,250000)
       local modelZero=not xpConfirmed and estimate==0 and
          (action=="pick_up" and p.kind=="zone" and q.levelingForecast==true and q.levelingEstimatedZero==true
              or (action=="objective" or action=="turn_in") and q.held==true and q.heldEstimatedZero==true)
      relative=scoreN(relative,250000)
      if q.lowXP then xp,xpConfirmed,relative=0,false,0 end
      local localArea=here~=nil and placeID==here or here==nil and world~=nil and p.map==world
      local work=math.max(1,scoreN(q.work,500))
      -- Exact endpoint proximity adjusts ranking only; it is not a
      -- verified walk, shortcut, route permission, or time estimate.
      local near=type(s)=="table" and s.proximity
      local close=(action=="turn_in" or profile.strategy=="quick" and action=="pick_up"
          and allowed and type(s)=="table" and s.offer==true and s.eligible==true
          and type(near)=="table" and near.action=="pick_up")
        and localArea and type(near)=="table" and near.verified==true
        and near.questID==q.id and near.map==world and near.map==p.map and number(near.yards) and near.yards>=0
        and scoreN(near.yards,100000) or nil
      local travel=r and r.yards and (r.yards/120) or close and close/120 or (localArea and 4 or 22)
      -- Units are a ranking heuristic, not a promised time-to-complete.
      local effort=work+travel+((action=="pick_up") and 1.5 or 0)
      if action=="turn_in" then effort=1+travel end
      local reward=type(s)=="table" and s.rewardVerified==true and scoreN(s.rewardValue,100) or 0
      -- An exact zero is known, not missing; do not score it as catalog XP.
      local rankingXP=(xpConfirmed or xp>0 or modelZero) and xp or relative
      local rank=(math.sqrt(rankingXP)*weight[1]+reward*weight[3]+(localArea and 5 or 0))/(effort^(.5*weight[2]))
       if modelZero and (profile.strategy=="quick" or profile.strategy=="experience") then rank=0 end
      local entry={id=q.id,name=text(q.name) or ("Quest #"..q.id),status=q.status,action=action,evidence=evidence,
        actionable=allowed,blockedReason=reason,kind=p.kind,placeID=placeID,placeName=text(p.name),map=p.map,localArea=localArea,
        xp=xp,xpConfidence=xpConfirmed and "verified" or (xp>0 or modelZero) and "estimate" or "none",
         xpModelZero=modelZero or nil,work=work,effort=effort,reward=reward,
        kindOfWork=text(action=="objective" and q.remainingKind) or text(q.kind),offerPlaceName=action=="pick_up" and text(q.offerPlaceName) or nil,
        dungeonXP=p.kind=="dungeon" and action=="objective"
          and (q.dungeonXP=="split" or q.dungeonXP=="unknown" or q.dungeonXP=="mixed") and q.dungeonXP or nil,
        priority=priority[action] or 0,score=rank,route=allowed and r or nil,requiresRevalidation=allowed and true or false}
      local old=rowsByQuest[q.id]
      if action~="complete" and (not old or choosePlace(entry,old)) then rowsByQuest[q.id]=entry end
     end
    end
   end
  end
 end
 for q,reason in pairs(negative) do
  local row=rowsByQuest[q]
  if row then row.actionable,row.blockedReason,row.route,row.requiresRevalidation=false,reason,nil,false end
 end
 local sequence
 local S=AT.GuidedSequence
 local level=profile.level or snapshot.level
 local faction=profile.faction
 if S and id(world) and id(level) and (faction=="Alliance" or faction=="Horde") then
  local authored=S.GetProfile(world,faction,level)
  if authored then
   local live={}
   -- A turned-in predecessor is deliberately absent from the current
   -- actions. Retain only positive census facts for this exact sequence;
   -- neither history nor an authored node is current pickup evidence.
   local history=type(snapshot.completed)=="table" and snapshot.completed
   for _,node in ipairs(authored.nodes) do
    local r=rowsByQuest[node.id]
    local signal=signals[node.id]
    local observed=history and history[node.id]
    local complete=type(signal)=="table" and signal.completed==true
      or (not issecretvalue or not issecretvalue(observed)) and observed==true
    live[node.id]={turnedIn=complete,held=r and r.actionable and r.evidence=="quest_log" or false,
      eligible=r and r.actionable and r.action=="pick_up" or nil,
      prerequisite=r and r.actionable and r.evidence=="live_offer" or nil}
   end
   local ids,preview,idName=S.BuildPlan(authored,live,{}, {map=world,faction=faction,level=level})
   if idName then
    sequence={id=idName,steps={}}
    for j,q in ipairs(ids) do
     local r=rowsByQuest[q]
     local d=preview[q]
     local available=r and r.actionable or false
     if available then r.sequenceRank=j end
     sequence.steps[#sequence.steps+1]={id=q,title=d and d.title or r and r.name,role=d and d.role,previewOnly=not available,
      action=available and r.action or nil,descriptor=d}
    end
   end
  end
 end
 local actions,blocked,leads,lock={}, {}, {}, {}
 local out={actions=actions,blocked=blocked,leads=leads,locked=lock,zonePlans={},profile=profiles[profile.strategy] and profile.strategy or "balanced"}
 local ordered={}
 for _,r in pairs(rowsByQuest) do ordered[#ordered+1]=r end
 local preferScore=profile.strategy=="quick" or profile.strategy=="experience"
 table.sort(ordered,function(a,b)return compare(a,b,preferScore)end)
 for _,r in ipairs(ordered) do
  if r.actionable and r.action=="pick_up" then
   if slots<=0 then r.actionable,r.blockedReason,r.route,r.requiresRevalidation=false,"log_full",nil,false
   else slots=slots-1 end
  end
  if r.actionable then
   actions[#actions+1]=r
   local key=r.kind..":"..r.placeID
   local z=plans[key]
   if not z then z={id=r.placeID,name=r.placeName,kind=r.kind,actions={},verifiedXP=0,estimatedXP=0,score=0};plans[key]=z end
   z.actions[#z.actions+1]=r;z.score=z.score+r.score
   if r.xpConfidence=="verified" then z.verifiedXP=z.verifiedXP+r.xp elseif r.xpConfidence=="estimate" then z.estimatedXP=z.estimatedXP+r.xp end
  else
   if #blocked<max then blocked[#blocked+1]=r end
   if (r.action=="investigate" or r.action=="unknown") and #leads<max then leads[#leads+1]=r end
   if r.action=="locked" and #lock<max then
    local c=catchup[r.id]
    local p=c and c.goal==r.id and c.next and rowsByQuest[c.next.id]
    local corresponding=p and ((c.next.action=="continue_held" and p.evidence=="quest_log") or
        (c.next.action=="pick_up" and p.action=="pick_up" and p.evidence=="live_offer"))
    if corresponding and p.actionable then r.prerequisite={id=p.id,name=p.name,action=p.action} end
    lock[#lock+1]=r
   end
  end
 end
 for _,z in pairs(plans) do out.zonePlans[#out.zonePlans+1]=z end
 table.sort(out.zonePlans,function(a,b)
  if a.score~=b.score then return a.score>b.score end
  if a.kind~=b.kind then return a.kind<b.kind end
  return tostring(a.id)<tostring(b.id)
 end)
 -- Visibility limits are applied after scheduling; an unconfirmed lead never enters a plan.
 for i=#actions,max+1,-1 do actions[i]=nil end
 out.next=actions[1]
 out.rows=actions
 out.sequence=sequence
 if sequence then
  for _,step in ipairs(sequence.steps) do
   local r=rowsByQuest[step.id]
   if not (r and r.actionable) then step.previewOnly,step.action=true,nil end
  end
 end
 return out
end

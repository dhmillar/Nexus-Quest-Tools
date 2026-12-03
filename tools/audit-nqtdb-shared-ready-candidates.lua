-- Offline audit only. It neither changes routes nor treats an NPC that starts
-- a quest as its recipient. Parsed coordinates are quest catalog references,
-- not signed world vertices or a guarantee that a live POV uses them.
local AT={}
local root=(arg and arg[1]) or "NQT"
for _,f in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideGivers","NQTDB"})do
 assert(loadfile(root.."/"..f..".lua"))("NQT",AT)
end
local db=AT.NQTDB
local byQuest,byActor={},{}
local seen={}
local function add(refs,grade,giver)
 for q,list in pairs(refs or {})do
  if type(q)=="number" and type(list)=="table" then
   for _,r in ipairs(list)do
    if type(r)=="table" then
     local m,x,y=r[1],r[2],r[3]
     local k,id,side,name
     if giver then k,id,side,name=1,r[5],r[4],r[6] else k,id,side,name=r[4],r[5],r[6],r[7] end
     if k==1 and type(m)=="number" and type(id)=="number" and type(x)=="number" and type(y)=="number"
        and type(side)=="number" and type(name)=="string" and x>0 and x<1 and y>0 and y<1 then
      local key=table.concat({q,m,id,side,("%.4f"):format(x),("%.4f"):format(y),grade},":")
      if not seen[key] then
       seen[key]=true
       local v={q=q,m=m,x=x,y=y,id=id,side=side,name=name,grade=grade,giver=giver}
       local actor=m..":"..id
       byActor[actor]=byActor[actor] or {};table.insert(byActor[actor],v)
       byQuest[q]=byQuest[q] or {};table.insert(byQuest[q],v)
      end
     end
    end
   end
  end
 end
end
add(db.VerifiedCompletionTurnIns,"completion")
add(AT.ForeverVerifiedEndpointReferences,"verified")
add(AT.ObservedQuestTurnIns,"observed")
add(db.CorroboratedTurnInLabels,"reference")
add(AT.LevelGuideQuestGivers,"giver",true)
local function sideOK(v,s) return v==0 or v==s end
local recs,rows,unmatched,seenRoute={},{},{},{}
for _,data in ipairs({db.NativeSurveyLegs,db.HordeNativeSurveyLegs})do
 for m,t in pairs(data or {})do
  for _,l in ipairs(t.legs or {})do
   local q=l.returnQuest
   if type(q)=="number" and t.build=="71139" and type(t.side)=="number" then
    local p,e=l[1],l[2]
    local route={map=m,side=t.side,q=q,ox=p[4],oy=p[5],tx=e[4],ty=e[5]}
    local key=table.concat({m,t.side,q,p[4],p[5],e[4],e[5]},":")
    if not seenRoute[key] then seenRoute[key]=true;recs[#recs+1]=route end
   end
  end
 end
end
table.sort(recs,function(a,b)
 if a.map~=b.map then return a.map<b.map end
 if a.q~=b.q then return a.q<b.q end
 if a.side~=b.side then return a.side<b.side end
 if a.ox~=b.ox then return a.ox<b.ox end
 return a.oy<b.oy
end)
for _,l in ipairs(recs)do
 local base={}
 for _,cur in ipairs(byQuest[l.q] or {})do
  if cur.m==l.map and sideOK(cur.side,l.side) then base[#base+1]=cur end
 end
 local cache={}
 for _,a in ipairs(base)do
  for _,b in ipairs(byActor[a.m..":"..a.id] or {})do
   if b.q~=l.q and sideOK(b.side,l.side) then
    local exact=math.abs(a.x-b.x)<1e-8 and math.abs(a.y-b.y)<1e-8
    local strength=not a.giver and not b.giver and (exact and 4 or 3) or (exact and 2 or 1)
    if not cache[b.q] or strength>cache[b.q].strength then
     cache[b.q]={strength=strength,a=a,b=b}
    end
   end
  end
 end
 local keys={}
 for q in pairs(cache)do keys[#keys+1]=q end;table.sort(keys)
 if #keys==0 then unmatched[#unmatched+1]=l end
 for _,q in ipairs(keys)do
  local z=cache[q];local a,b=z.a,z.b
  rows[#rows+1]=table.concat({l.map,l.side,l.q,q,a.id,a.name,z.strength,a.grade,b.grade,("%.4f"):format(a.x),("%.4f"):format(a.y),("%.4f"):format(b.x),("%.4f"):format(b.y),l.ox,l.oy,l.tx,l.ty},"\t")
 end
end
print("map\tside\tsigned_quest\tcandidate_quest\tnpc\tname\tevidence_band\tsigned_ref\tcandidate_ref\tsigned_ref_x\tsigned_ref_y\tcandidate_ref_x\tcandidate_ref_y\torigin_x\torigin_y\tend_x\tend_y")
for _,r in ipairs(rows)do print(r)end
io.stderr:write(("Audited %d signed ready-route rows; %d candidate rows; %d routes had no catalog-linked candidate. Candidate does not mean eligible or routed.\n"):format(#recs,#rows,#unmatched))

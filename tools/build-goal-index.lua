
local addonPath=assert(os.getenv("NQT_ATLAS_SOURCE"))
local AT={db={enabled=true,showQuestRoute=true}}
assert(loadfile(addonPath))("NQT",AT)
local output=assert(os.getenv("NQT_ATLAS_INDEX"))
local cellStride=16384
local B36="0123456789abcdefghijklmnopqrstuvwxyz"
local function base36(id,width)
  local s=""
  repeat local c=id%36+1;s=B36:sub(c,c)..s;id=math.floor(id/36) until id==0
  assert(#s<=width);return string.rep("0",width-#s)..s
end
local function keys(t)
  local list={}
  for k in pairs(t) do list[#list+1]=k end
  table.sort(list)
  return list
end
local rows={}
local bucketCount,legCount,maxBucket,edges=0,0,0,0
local function cellKey(a)
  assert(type(a[1])=="number" and a[1]%1==0 and a[1]>=0 and a[1]<cellStride)
  assert(type(a[2])=="number" and a[2]%1==0 and a[2]>=0 and a[2]<cellStride)
  return a[1]*cellStride+a[2]
end
for side=1,2 do
  local db=side==1 and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
  for _,origin in ipairs(keys(db)) do
    local chart=db[origin]
    assert(chart.side==side and chart.build=="71139")
    assert(#chart.legs<36^2)
    local bucket={}
    local function add(target,key,id)
      assert(type(target)=="number" and target>0 and target<36^3 and target%1==0)
      assert(type(key)=="number" and key>=0 and key<cellStride^2 and key%1==0)
      bucket[target]=bucket[target] or {}
      local byCell=bucket[target]
      local ids=byCell[key] or {};byCell[key]=ids
      if ids[#ids]~=id then ids[#ids+1]=id end
    end
    for id,leg in ipairs(chart.legs) do
      legCount=legCount+1
      for dir=1,2 do
        local dst=dir==1 and 2 or 1
        local compatible=not leg.maps or origin==leg.maps[dir]
        if compatible then
          local target=leg.maps and leg.maps[dst] or origin
          add(target,cellKey(leg[dst]),id)
          for pos in pairs(leg.pinPads and leg.pinPads[dst] or {}) do add(target,pos,id) end
        end
      end
    end
    for _,target in ipairs(keys(bucket)) do
      for _,coord in ipairs(keys(bucket[target])) do
        local ids=bucket[target][coord]
        local packed={}
        for _,id in ipairs(ids) do packed[#packed+1]=base36(id,2) end
        local row=base36(side,1)..base36(origin,3)..base36(target,3)..base36(coord,6)..table.concat(packed)
        rows[#rows+1]=row
        bucketCount=bucketCount+1;edges=edges+#ids
        maxBucket=math.max(maxBucket,#ids)
      end
    end
  end
end
local function validate(text)
  local rows={}
  for line in text:gmatch("[^\n]+") do
    assert(#line>=15 and (#line-13)%2==0)
    local k=line:sub(1,13)
    assert(not rows[k]);rows[k]=line
    for i=14,#line,2 do
      assert(tonumber(line:sub(i,i+1),36)>0)
      if i>14 then assert(line:sub(i-2,i-1)<line:sub(i,i+1)) end
    end
  end
  local checks=0
  -- Brute-force enumerate the eligible leg ordinals under runtime chart and direction semantics.
  for k,line in pairs(rows) do
    local side,origin,target,coord=tonumber(k:sub(1,1),36),tonumber(k:sub(2,4),36),tonumber(k:sub(5,7),36),tonumber(k:sub(8,13),36)
    local atlas=side==1 and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
    local ids={}
    for id,leg in ipairs(assert(atlas[origin]).legs) do
      for _,rev in ipairs({false,true}) do
        local a,b=rev and 2 or 1,rev and 1 or 2
        if (not leg.maps and origin==target or leg.maps and origin==leg.maps[a] and target==leg.maps[b]) and
          (coord==cellKey(leg[b]) or leg.pinPads and leg.pinPads[b] and leg.pinPads[b][coord]) then
          ids[#ids+1]=base36(id,2);break
        end
      end
    end
    assert(table.concat(ids)==line:sub(14),"ordinal mismatch "..k)
    checks=checks+#ids
  end
  assert(checks==edges)
end
local packed=table.concat(rows,"\n").."\n"
validate(packed)
local f=assert(io.open(output,"wb"));assert(f:write(packed));assert(f:close())
print(("Exact source matrix: %d legs, %d origin/target/faction/cell buckets, %d candidate edges, max %d ordinals, %d bytes. Brute-force validation passed."):format(legCount,bucketCount,edges,maxBucket,#packed))

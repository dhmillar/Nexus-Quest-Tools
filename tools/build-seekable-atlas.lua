
local src=assert(os.getenv("NQT_ATLAS_SOURCE"))
local dest=assert(os.getenv("NQT_ATLAS_DEST"))
local AT={db={enabled=true,showQuestRoute=true}}
assert(loadfile(src))("NQT",AT)
local A,H=AT.NQTDB.NativeSurveyLegs,AT.NQTDB.HordeNativeSurveyLegs

local chartMaps,owners,parent={}, {}, {}
for k in pairs(A) do chartMaps[k]=true end
for k in pairs(H) do chartMaps[k]=true end
local maps={}
for k in pairs(chartMaps) do maps[#maps+1]=k;parent[k]=k end
table.sort(maps)
local function root(k)
 while parent[k]~=k do k=parent[k] end
 return k
end
local function visit(x,map)
 if type(x)~="table" then return end
 local old=owners[x]
 if old then
   local a,b=root(old),root(map)
   if a~=b then parent[math.max(a,b)]=math.min(a,b) end
   return
 end
 owners[x]=map
 for k,v in pairs(x) do visit(k,map);visit(v,map) end
end
for _,map in ipairs(maps) do visit(A[map],map);visit(H[map],map) end
local groups,byGroup={},{}
for _,map in ipairs(maps) do
  local id=root(map)
  local g=byGroup[id]
  if not g then g={map=id,maps={},root={}}; byGroup[id]=g;groups[#groups+1]=g end
  g.maps[#g.maps+1]=map
  g.root[map]={[1]=A[map],[2]=H[map]}
end
owners=nil

-- Exact native tables may be shared across maps, but not across independently decoded groups.
local owner={}
local output={}
local function write(path,bytes)
  local f=assert(io.open(path,"wb"));assert(f:write(bytes));assert(f:close())
end
local function b36(n)
  local digits="0123456789abcdefghijklmnopqrstuvwxyz"
  local s=""
  for i=1,5 do
    local a=n%36+1;s=digits:sub(a,a)..s;n=math.floor(n/36)
  end
  assert(n==0)
  return s
end
local totalBytes,totalRows,totalSeek=0,0,0
for _,g in ipairs(groups) do
  local order,ids={g.root},{[g.root]=1}
  local lines,offsets,position={}, {},1
  local function token(x)
    local t=type(x)
    if t=="table" then
      local id=ids[x]
      if not id then
        assert(not owner[x] or owner[x]==g.map,"cross-group table alias")
        owner[x]=g.map;id=#order+1;order[id]=x;ids[x]=id
      end
      return "@"..id
    elseif t=="number" then
      assert(x==x and math.abs(x)~=math.huge)
      local s=string.format("%.17g",x)
      assert(tonumber(s)==x);return s
    elseif t=="string" then
      assert(x:match("^[A-Za-z0-9_]+$"));return "$"..x
    elseif t=="boolean" then return x and "+" or "-" end
    error(t)
  end
  local n=1
  while n<=#order do
    local t=order[n]
    local arr,dict,keys={}, {},{}
    local k=1
    while t[k]~=nil do arr[k]=token(t[k]);k=k+1 end
    for key in pairs(t) do
      local typ=type(key)
      assert(typ=="string" or typ=="number")
      if typ~="number" or key%1~=0 or key<1 or key>=k then keys[#keys+1]=key end
    end
    table.sort(keys,function(a,b) if type(a)==type(b) then return a<b end return type(a)<type(b) end)
    for j,key in ipairs(keys) do dict[j]=token(key)..":"..token(t[key]) end
    local line=table.concat(arr,",").."|"..table.concat(dict,",").."\n"
    offsets[n]=b36(position);lines[n]=line;position=position+#line;n=n+1
  end
  local payload,seek=table.concat(lines),table.concat(offsets)
  assert(#lines<200000 and #payload<8*1024*1024)
  write(dest.."/chart-"..g.map..".txt",payload)
  write(dest.."/offset-"..g.map..".txt",seek)
  output[#output+1]=g.map.."\t"..table.concat(g.maps,",").."\t"..#lines.."\t"..#payload
  totalBytes=totalBytes+#payload;totalRows=totalRows+#lines;totalSeek=totalSeek+#seek
end
write(dest.."/manifest.tsv",table.concat(output,"\n").."\n")
print("Exact packed atlas",#groups,#maps,totalRows,totalBytes,totalSeek)

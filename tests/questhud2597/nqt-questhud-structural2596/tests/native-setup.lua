local zoneRows=ZONE_ROWS_HERE
local zonesByID={}
for _,row in ipairs(zoneRows)do zonesByID[row.mapID]=row end
assert(#zoneRows==22)
local oldMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(i)
 if i==500 or i==501 then counts.map=counts.map+1;return {mapID=i,mapType=4,name="Deadmines",parentMapID=1436} end
 if i==1415 then counts.map=counts.map+1;return {mapID=i,mapType=2,name="Eastern Kingdoms"} end
 if zonesByID[i] then counts.map=counts.map+1;return zonesByID[i]end
 return oldMap(i)
end
local oldChildren=C_Map.GetMapChildrenInfo
C_Map.GetMapChildrenInfo=function(root,kind,deep)
 if root==1415 and kind==3 then
  counts.children=counts.children+1
  if mode=="ambiguity" then
   local copy={};for i,r in ipairs(zoneRows)do copy[i]=r end
   copy[#copy+1]={mapID=9999,mapType=3,name="Duskwood",parentMapID=1415}
   return copy
  end
  return zoneRows
 end
 return oldChildren(root,kind,deep)
end
AT.char.zoneQuestOrigins[12]=1434
dest[11],dest[12],dest[13],dest[17]=1431,1434,1431,1434
local objectiveCount=0
local rawObjectives=C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives=function(...)
 objectiveCount=objectiveCount+1
 local rows=rawObjectives(...)
 for _,r in ipairs(rows)do
  local a,b=r.text:match("(%d+)/(%d+)")
  r.numFulfilled=tonumber(a);r.numRequired=tonumber(b)
 end
 return rows
end

local objectiveMode,stepCount,stepRequired,stepFinished,stepText="ordinary",2,5,false,"Collect evidence: 2/5"
if mode:match("^progress%-") then
 AT.SampleQuestAreas=function(ids)
  local r={};if ids[12] then r[12]="inside" end;return r
 end
 local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(q)
  if q~=12 then return old(q) end
  objectiveCount=objectiveCount+1
  if objectiveMode=="missing" then return {} end
  if objectiveMode=="opaque" then return {{text=stepText,numFulfilled=opaque,numRequired=stepRequired,finished=stepFinished}} end
  if objectiveMode=="sparse" then return {{text=stepText,numFulfilled=stepCount,numRequired=stepRequired,finished=stepFinished},{text="Scouts: 1/3",numFulfilled=1,numRequired=3,finished=false}} end
  return {{text=stepText,numFulfilled=stepCount,numRequired=stepRequired,finished=stepFinished}}
 end
end

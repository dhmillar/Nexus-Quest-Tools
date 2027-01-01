local path=arg[1]
local AT={}
function GetBuildInfo() return "1.60.1","71619" end
function issecretvalue(v) return false end
local function count() collectgarbage("collect");collectgarbage("collect");return collectgarbage("count") end
local base=count()
local function loadOne(name)
  local a=count()
  local fn,err=loadfile(path.."/"..name)
  if not fn then print("compile failed",name,err);return false end
  local ok,res=pcall(fn,"NQT",AT)
  fn=nil
  if not ok then print("load failed",name,res);return false end
  local b=count()
  print(string.format("%s\t%.2f\t%.2f",name,b-a,b-base))
  return true
end
loadOne("NQTDB.lua")
local toc=assert(io.open(path.."/NQT.toc"))
for name in toc:lines() do
 name=name:gsub("\r","")
 if name~="NQTDB.lua" and (name:match("^NQTDB.*%.lua$") or name:match("^CaveWorld.*%.lua$") or name:match("^LevelGuide.*Data%.lua$") or name:match("^LevelGuideObjectiveText%.lua$")) then
   loadOne(name)
 end
end
print("TOTAL_KiB",count()-base)

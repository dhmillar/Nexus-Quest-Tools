local AT={NQTDB={GuideLevelXP={[40]=90600}}}
assert(loadfile("NQT/LevelGuideBatchView.lua"))("NQT",AT)
local function area(name,xp,n,work,here,kind,est)
 local rows={};for i=1,n do rows[i]={id=i} end
 return {id=name,name=name,kind=kind or "zone",lo=35,hi=48,verified=xp,estimated=est or 0,score=work,rows=rows,here=here}
end
local rank=AT.RankJourneyLevelingZones
local a,b,c=area("Local",4000,3,54,true),area("Remote",6000,3,60,false),area("Late load",14000,1,8,false)
local dungeon,recorded=area("Dungeon",999999,10,200,false,"dungeon"),area("Recorded only",99999,0,200,false)
assert(rank({a,b},40,true)[1]==b)
for _,input in ipairs({{a,b,c},{a,c,b},{b,a,c},{b,c,a},{c,a,b},{c,b,a}}) do
 table.insert(input,dungeon);table.insert(input,recorded)
 local result=rank(input,40,true)
 assert(#result==3 and result[1]==b and result[2]==a and result[3]==c,"irrelevant offer changed the winner")
end
local near,far=area("Near",4500,3,40,true),area("Far",4750,3,40)
assert(rank({near,far},40,true)[1]==near and rank({near,far},40,false)[1]==far)
local estimated,verified=area("Estimate",0,1,20,false,nil,6500),area("Verified",5600,1,20)
assert(rank({estimated,verified},40,true)[1]==verified and estimated.verified==0)
b.verified,b.rows,b.score=1500,{b.rows[1]},20
assert(rank({a,b,c},40,true)[1]==a,"actual completion should promote better remaining work")
b.rows={}
assert(#rank({a,b,c},40,true)==2 and #rank({a,b,c},60,true)==0)
print("PASS stable order under unrelated offers; completed work and nearby preference still rerank")

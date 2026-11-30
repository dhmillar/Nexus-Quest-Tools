local AT={}
assert(loadfile("NQT/JourneyRecommendations.lua"))("NQT",AT)
local build=AT.BuildJourneyRecommendations
local function quest(i,status,held,xp,effort)
 return {id=i,name="q"..i,status=status,held=held,exactXP=xp,work=effort or 3,potential=1000}
end
local z={id="zone:1434",map=1434,kind="zone",name="Stranglethorn",quests={
 quest(1,"Recorded start",false,90000),
 quest(2,"Pick up",false,500),
 quest(3,"Turn in",true,220),
 quest(4,"In log",true,nil,8),
 quest(5,"Pick up",false,700)
},lockedChains={quest(6,"Locked follow-up",false,10000)}}
local d={id="dungeon:foo",map=1434,kind="dungeon",name="Foo",quests={quest(5,"Pick up",false,700)}}
local verifiedRoute={verified=true,questID=3,action="turn_in",map=1434,x=.4,y=.5,yards=50}
local signal={[3]={route=verifiedRoute},[1]={offer=true},[4]={route={verified=true,questID=4,action="turn_in",map=1434,x=.4,y=.5}}}
local profile={zoneID=1434,freeSlots=1,signals=signal,catchup={[6]={goal=6,next={id=4,action="continue_held"}}}}
local a=build({places={z,d}},profile)
assert(a.next.id==3 and a.next.route.yards==50 and a.next.requiresRevalidation)
assert(#a.actions==3 and a.actions[2].id==4 and not a.actions[2].route and a.actions[2].xpConfidence=="none")
assert(a.actions[3].id==2 and a.leads[1].id==1 and not a.leads[1].actionable)
assert(a.locked[1].id==6 and a.locked[1].prerequisite.id==4)
assert(#a.zonePlans==1 and a.zonePlans[1].verifiedXP==720 and a.zonePlans[1].estimatedXP==0)
profile.dungeons=true;a=build({places={z,d}},profile)
assert(#a.actions==3 and a.actions[3].id==5 and a.actions[3].kind=="dungeon")
assert(not z.quests[5].action and verifiedRoute.yards==50) -- immutable snapshot
profile.freeSlots=nil;a=build({places={z,d}},profile);assert(#a.actions==2)
profile.freeSlots=0;signal[3].completed=true;a=build({places={z,d}},profile);assert(#a.actions==1 and a.next.id==4)
profile.freeSlots=1;signal[2]={offer=false};signal[5]={offer=false};a=build({places={z,d}},profile);assert(#a.actions==1)
local z2={id="zone:1",map=1,kind="zone",quests={quest(10,"In log",true,300,1),quest(11,"In log",true,800,25)}}
local r=build({places={z2}},{zoneID=1,strategy="quick"})
assert(r.next.id==10)
r=build({places={z2}},{zoneID=1,strategy="experience"})
assert(r.next.id==11)
print("Journey recommendation: live/held stage order, log slots, dungeon duplicates, XP provenance, profiles, route proof, catch-up guard and purity")

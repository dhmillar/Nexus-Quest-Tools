function GetLocale() return "enUS" end
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function collect(item,quest)
    local seen={}
    for _,n in ipairs(AT.GetQuestDropMobNames(item,quest) or {}) do
        assert(not seen[n], "duplicate source display")
        seen[n]=true
    end
    return seen
end
local sources=collect(274028,96334)
for _,name in ipairs({"Alcaz Chaplain","Defias Bounty Hunter","Renegade Conjurer","Alcaz Jailer","Overseer Wrex"}) do
    assert(sources[name],"preserve prior source: "..name)
end
assert(sources["Defias Mercenary"], "both exact same-name native sources absent")
local art,npc,shared=AT.GetQuestMobDisplayID("Defias Mercenary",true,96334,274028)
assert(art==2314 and npc==nil and shared==true,"one agreed portrait, no fake identity")
assert(AT.GetQuestMobDisplayID("Defias Mercenary",true,96334,274028,255276)==2314)
assert(AT.GetQuestMobDisplayID("Defias Mercenary",true,96334,274028,271780)==2314)
assert(not collect(274028,1)["Defias Mercenary"] and not collect(915,214)["Defias Mercenary"],"no other quest or item contamination")
print("PASS #96334 #472865: one shared Defias Mercenary source, prior sources and scope retained")

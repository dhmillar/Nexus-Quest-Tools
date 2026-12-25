local _,AT=...
-- Exact membership plus independently confirmed prerequisites that start
-- inside. IDs only: updated Forever Dungeon Journal data and the bundled
-- Forever quest cache (with its exact dungeon category and dungeon tag).
-- Instance IDs are not UI-map IDs or quest-category IDs.
-- Pix Xizzix weekly memberships follow the exact dungeon bosses named in
-- the 71139 quest objectives, not the outdoor Booty Bay pickup.
local catalog={
    [389]={"Ragefire Chasm",{5722,5723,5724,5725,5728,5761}},
    [36]={"Deadmines",{166,167,168,214,373,1654,2040,92753}},
    [43]={"Wailing Caverns",{914,959,962,1486,1487,1491,6981}},
    [33]={"Shadowfang Keep",{1013,1014,1098,1654,1740,78307}},
    [34]={"Stockade",{377,378,386,387,388,391}},
    [48]={"Blackfathom Deeps",{971,1198,1199,1200,1275,1654,1740,6561,6563,6564,6565,6921,6922}},
    [90]={"Gnomeregan",{2841,2904,2922,2924,2926,2928,2929,2930,2945,2947,2948,2950,2951,2952,2962}},
    [47]={"Razorfen Kraul",{1101,1102,1109,1142,1144,1221,6522,79360,79442,96016,96264}},
    [189]={"Scarlet Monastery",{1048,1049,1050,1051,1053,1113,1160,1951,78699,79946,79963,79970,96800}},
    [129]={"Razorfen Downs",{3341,3523,3525,3636,6521,6626,96773,97196}},
    [70]={"Uldaman",{17,704,709,721,722,1139,1360,1956,2198,2200,2201,2202,2204,2240,2278,2279,2280,2283,2284,2339,2341,2342,2361,2398,2418,2439}},
    [209]={"Zul'Farrak",{2768,2769,2770,2846,2861,2864,2865,2936,2991,3042,3527,80411,82084,96770,96775}},
    [349]={"Maraudon",{7028,7029,7041,7044,7046,7064,7065,7066,7067,7068,7070,81790,93404,96776}},
    [109]={"Sunken Temple",{1445,1446,1475,3373,3446,3447,3528,4143,4146,8232,8236,8250,8253,8254,8257,8413,8418,8422,8425,9053,82083,96088}},
    [230]={"Blackrock Depths",{3801,3802,3907,3981,3982,4001,4003,4004,4024,4063,4081,4082,4083,4123,4126,4132,4134,4136,4201,4241,4242,4263,4264,4282,4286,4322,4341,4342,4361,4362,4363,7201,7487,7604,7848,9015,81790,82062,96075,97197}},
    [229]={"Blackrock Spire",{4701,4724,4729,4734,4735,4742,4743,4764,4766,4768,4769,4788,4862,4866,4867,4903,4974,4981,4982,4983,5001,5002,5047,5081,5089,5102,5103,5127,5160,5306,6502,6569,6602,7761,8949,8966,8989,8995,96075}},
    [429]={"Dire Maul",{1193,1318,5247,5518,5525,5526,5528,7441,7461,7462,7463,7481,7482,7483,7484,7485,7488,7489,7498,7499,7500,7501,7502,7503,7504,7505,7506,7507,7508,7581,7631,7643,7650,7651,7703,7877,8948,8949,8950,8967,8990,84548,84549,84550,84551,84555,96076,97182,98830}},
    [329]={"Stratholme",{5122,5125,5212,5213,5214,5243,5251,5262,5263,5281,5282,5305,5307,5463,5848,6163,8945,8869,8968,8991,84330,96087,97179}},
    [289]={"Scholomance",{4771,5341,5343,5382,5383,5384,5466,5515,5529,5531,5582,7629,7647,7668,8258,8969,8992,96087,97169,97185}},
    [3065]={"Hall of Thanes",{96393,96394,96395,96403,98423}},
    [2999]={"Ruins of Lordaeron",{92401,92415,92421,92422,95189,95195,95204,95216,95250,97288}},
    [2998]={"Excavation Site: Wetlands",{95646,95647,95663,95664,95682,95697,95737,95772,95795,95809,95810,98815,98823,98824}},
    [2959]={"City of Dalaran",{92456,92457,92458,92489,96984,96986,96987,96988}},
    [2970]={"The Drowned City",{95775,95776,95787,95788,95789,95791,95798,95799,96078,96774,97130}},
    [3039]={"Krol'dok Stronghold",{94968,94969,94972,94973,94974,94975,94980,94981,94982,94983,94984,94998,96771}},
    [2994]={"Alcaz Prison",{95262,95263,95309,95454,95483,96332,96334,96335,96337,96376,96377,96381,96772}},
    [2974]={"Blackmaw Hold",{92065,92066,92067,92069,92070,92343,92344,96088,96246,97173,97198,97327,99187}},
    [3001]={"Shaper's Terrace",{95790,95924,95925,95926,95928,96088,97049}},
}
-- Related chain steps whose pickup and objective are outside an instance,
-- synthetic journal entries, and Blizzard's explicit outdoor correction.
local outdoors={}
for _,qid in ipairs({707,1394,1489,1490,1782,1806,1848,2440,2843,3765,4002,4121,4122,4128,4133,4299,4324,4907,5250,5961,6141,6562,7492,7494,8151,8233,8415,8417,9030,9063,93604,95140,98325}) do outdoors[qid]=true end
local quests,names={},{}
local function ordinary(value)
    return not issecretvalue or not issecretvalue(value)
end
local function key(name)
    if not ordinary(name) or type(name)~="string" then return end
    return (strlower or string.lower)(name):gsub("’","'"):gsub("^%s+",""):gsub("%s+$",""):gsub("^the%s+","")
end
for _,entry in pairs(catalog) do
    names[key(entry[1])]=entry[1]
    for _,qid in ipairs(entry[2]) do
        assert(not outdoors[qid],"dungeon exclusion conflict")
        local list=quests[qid]
        if not list then list={};quests[qid]=list end
        list[#list+1]=entry[1]
    end
end
for _,list in pairs(quests) do table.sort(list) end
-- Native 71139 #8949: either dungeon supplies beads; the hand-in remains in Dire Maul.
quests[8949]={"Dire Maul","Blackrock Spire"}
local aliases={
    ["excavation site"]="Excavation Site: Wetlands",
    ["temple of atal'hakkar"]="Sunken Temple",["atal'hakkar"]="Sunken Temple",
    ["lower blackrock spire"]="Blackrock Spire",["upper blackrock spire"]="Blackrock Spire",
    ["blackrock spire: lower"]="Blackrock Spire",["blackrock spire: upper"]="Blackrock Spire",
    ["scarlet monastery: graveyard"]="Scarlet Monastery",["scarlet monastery: library"]="Scarlet Monastery",
    ["scarlet monastery: armory"]="Scarlet Monastery",["scarlet monastery: armoury"]="Scarlet Monastery",
    ["scarlet monastery: cathedral"]="Scarlet Monastery",
    ["dire maul: east"]="Dire Maul",["dire maul: north"]="Dire Maul",["dire maul: west"]="Dire Maul",
    ["stratholme: living"]="Stratholme",["stratholme: undead"]="Stratholme",
    ["stratholme: service entrance"]="Stratholme",["stockades"]="Stockade",
}
for alias,name in pairs(aliases) do names[alias]=name end

-- Public browse membership uses the same effective relation as the
-- rest of the addon (including the native dual membership for #8949).
local browseIDs={}
for id,list in pairs(quests) do
    for _,name in ipairs(list) do
        local k=key(name)
        browseIDs[k]=browseIDs[k] or {}
        browseIDs[k][#browseIDs[k]+1]=id
    end
end
for _,list in pairs(browseIDs) do table.sort(list) end
-- Exact current publisher category associations, only for passive Browse.
-- Do not update quests/catalog: prospective membership, pickup evidence,
-- dungeon entrance and navigation must remain the original relations.
-- 71542 later current publisher observations also confirm the passive
-- Dire Maul category for #97269 and the Razorfen Downs *related* chain
-- category for the RFK item-start #6522. Original journal membership wins
-- for actual planning/route; browse only in the second category.
-- Additional launch-dungeon categories are separately signed in shipped
-- KroldokQuestEvidence (16842), AlcazQuestEvidence (16620), and
-- LordaeronQuestEvidence (16611). Exact current category observations
-- supplement Browse only; no inferred journal or actionable membership.
local currentBrowseOnly={["sunken temple"]={82081,3380},["dire maul"]={98685,97269,5519,7429},["blackrock depths"]={4295},["razorfen downs"]={6522},
    ["krol'dok stronghold"]={94997,95056},["alcaz prison"]={96369,96379},["ruins of lordaeron"]={97289,97291,97292},
    ["excavation site: wetlands"]={95663,95737,95810}}
function AT.GetForeverDungeonBrowseIDs(name)
    local k=key(name)
    k=k and key(names[k] or name)
    local base=k and browseIDs[k]
    local extra=k and currentBrowseOnly[k]
    if not (base and extra and AT.GetCurrentDungeonBrowseMetadata) then return base end
    local merged
    for _,q in ipairs(extra) do
        if AT.GetCurrentDungeonBrowseMetadata(q,names[k] or name) then
            if not merged then
                merged={}
                for i,id in ipairs(base) do merged[i]=id end
            end
            merged[#merged+1]=q
        end
    end
    if merged then table.sort(merged);return merged end
    return base
end

function AT.ForeverDungeonName(instanceID,name)
    local entry=ordinary(instanceID) and catalog[instanceID]
    return entry and entry[1] or names[key(name)]
end
function AT.IsForeverOutdoorQuest(questID)
    return ordinary(questID) and outdoors[questID]==true
end
function AT.ForeverDungeonsForQuest(questID)
    if ordinary(questID) then return quests[questID] end
end
function AT.ForeverDungeonForQuest(questID,preferred)
    local list=AT.ForeverDungeonsForQuest(questID)
    if not list then return end
    if preferred then for _,name in ipairs(list) do if name==preferred then return name end end end
    return list[1]
end

-- Stock boss names/creature IDs from WoW Forever, cross-checked with DungeonJournal 2.1.5.
local bossFacts={
    [33]={{3914,"Rethilgore"},{3886,"Razorclaw the Butcher"},{3887,"Baron Silverlaine"},{4278,"Commander Springvale"},{4279,"Odo the Blindwatcher"},{3872,"Deathsworn Captain"},{4627,"Arugal's Voidwalker"},{4274,"Fenrus the Devourer"},{3927,"Wolf Master Nandos"},{4275,"Archmage Arugal"},},
    [34]={{1696,"Targorr the Dread"},{1717,"Hamhock"},{1666,"Kam Deepfury"},{1663,"Dextren Ward"},{1716,"Bazil Thredd"},{1720,"Bruegal Ironknuckle"},},
    [36]={{644,"Rhahk'Zor"},{3586,"Miner Johnson"},{642,"Sneed's Shredder"},{643,"Sneed"},{1763,"Gilnid"},{646,"Mr. Smite"},{647,"Captain Greenskin"},{639,"Edwin VanCleef"},{645,"Cookie"},},
    [43]={{3669,"Lord Cobrahn"},{3671,"Lady Anacondra"},{3653,"Kresh"},{3670,"Lord Pythas"},{3674,"Skum"},{3673,"Lord Serpentis"},{5775,"Verdan the Everliving"},{3654,"Mutanus the Devourer"},{5912,"Deviate Faerie Dragon"},},
    [47]={{6168,"Roogug"},{4424,"Aggem Thorncurse"},{4428,"Death Speaker Jargba"},{4420,"Overlord Ramtusk"},{4422,"Agathelos the Raging"},{4421,"Charlga Razorflank"},{4425,"Blind Hunter"},{4842,"Earthcaller Halmgar"},},
    [48]={{4887,"Ghamoo-ra"},{4831,"Lady Sarevess"},{6243,"Gelihast"},{12902,"Lorgus Jett"},{4830,"Old Serra'kis"},{4832,"Twilight Lord Kelris"},{4829,"Aku'mai"},},
    [70]={{6910,"Revelosh"},{6906,"The Lost Dwarves"},{7228,"Ironaya"},{7023,"Obsidian Sentinel"},{7206,"Ancient Stone Keeper"},{7291,"Galgann Firehammer"},{4854,"Grimlok"},{2748,"Archaedas"},},
    [90]={{7361,"Grubbis"},{7079,"Viscous Fallout"},{6235,"Electrocutioner 6000"},{6229,"Crowd Pummeler 9-60"},{7800,"Mekgineer Thermaplugg"},{6228,"Dark Iron Ambassador"},},
    [109]={{5713,"Gasher"},{5715,"Hukku"},{5714,"Loro"},{5717,"Mijan"},{5712,"Zolo"},{5716,"Zul'Lor"},{8580,"Atal'alarion"},{5719,"Morphaz"},{5722,"Hazzas"},{5710,"Jammal'an the Prophet"},{5711,"Ogom the Wretched"},{5721,"Dreamscythe"},{5720,"Weaver"},{5709,"Shade of Eranikus"},{8443,"Avatar of Hakkar"},},
    [129]={{7355,"Tuten'kash"},{7356,"Plaguemaw the Rotting"},{7357,"Mordresh Fire Eye"},{8567,"Glutton"},{7354,"Ragglesnout"},{7358,"Amnennar the Coldbringer"},},
    [189]={{3975,"Herod"},{4542,"High Inquisitor Fairbanks"},{3976,"Scarlet Commander Mograine"},{3977,"High Inquisitor Whitemane"},{3983,"Interrogator Vishas"},{6490,"Azshir the Sleepless"},{6488,"Fallen Champion"},{6489,"Ironspine"},{4543,"Bloodmage Thalnos"},{3974,"Houndmaster Loksey"},{6487,"Arcanist Doan"},},
    [209]={{7272,"Theka the Martyr"},{8127,"Antu'sul"},{7271,"Witch Doctor Zum'rah"},{7796,"Nekrum Gutchewer"},{7275,"Shadowpriest Sezz'ziz"},{7604,"Sergeant Bly"},{7795,"Hydromancer Velratha"},{7273,"Gahz'rilla"},{10082,"Zerillis"},{10080,"Sandarr Dunereaver"},{10081,"Dustwraith"},{7797,"Ruuzlu"},{7267,"Chief Ukorz Sandscalp"},},
    [229]={{9219,"Spirestone Butcher"},{9218,"Spirestone Battle Lord"},{9217,"Spirestone Lord Magus"},{9196,"Highlord Omokk"},{9236,"Shadow Hunter Vosh'gajin"},{9237,"War Master Voone"},{16080,"Mor Grayhoof"},{10596,"Mother Smolderweb"},{10376,"Crystal Fang"},{10584,"Urok Doomhowl"},{9596,"Bannok Grimaxe"},{10263,"Burning Felguard"},{9736,"Quartermaster Zigris"},{10220,"Halycon"},{10268,"Gizrul the Slavener"},{9718,"Ghok Bashguud"},{9568,"Overlord Wyrmthalak"},{9816,"Pyroguard Emberseer"},{10264,"Solakar Flamewreath"},{10509,"Jed Runewatcher"},{10899,"Goraluk Anvilcrack"},{10339,"Gyth"},{10429,"Warchief Rend Blackhand"},{10430,"The Beast"},{16042,"Lord Valthalak"},{10363,"General Drakkisath"},},
    [230]={{9018,"High Interrogator Gerstahn"},{9025,"Lord Roccor"},{9319,"Houndmaster Grebmar"},{9027,"Gorosh the Dervish"},{9028,"Grizzle"},{9029,"Eviscerator"},{9030,"Ok'thor the Breaker"},{9031,"Anub'shiah"},{9032,"Hedrum the Creeper"},{16059,"Theldren"},{9024,"Pyromancer Loregrain"},{9056,"Fineous Darkvire"},{9041,"Warder Stilgiss"},{9017,"Lord Incendius"},{9016,"Bael'Gar"},{9033,"General Angerforge"},{8983,"Golem Lord Argelmach"},{9537,"Hurley Blackbreath"},{9502,"Phalanx"},{9543,"Ribbly Screwspigot"},{9499,"Plugger Spazzring"},{9156,"Ambassador Flamelash"},{8923,"Panzor the Invincible"},{9039,"The Seven"},{9938,"Magmus"},{8929,"Princess Moira Bronzebeard"},{9019,"Emperor Dagran Thaurissan"},},
    [289]={{10506,"Kirtonos the Herald"},{10503,"Jandice Barov"},{11622,"Rattlegore"},{10433,"Marduk Blackpool"},{10432,"Vectus"},{10508,"Ras Frostwhisper"},{10505,"Instructor Malicia"},{11261,"Doctor Theolen Krastinov"},{10901,"Lorekeeper Polkelt"},{10507,"The Ravenian"},{10504,"Lord Alexei Barov"},{10502,"Lady Illucia Barov"},{1853,"Darkmaster Gandling"},{14516,"Death Knight Darkreaver"},{16118,"Kormok"},},
    [329]={{10393,"Skul"},{10558,"Hearthsinger Forresten"},{10516,"The Unforgiven"},{10808,"Timmy the Cruel"},{11032,"Malor the Zealous"},{11143,"Postmaster Malown"},{11058,"Ezra Grimm"},{10997,"Cannon Master Willey"},{10811,"Archivist Galford"},{10813,"Balnazzar"},{16101,"Jarien"},{16102,"Sothos"},{10809,"Stonespine"},{10437,"Nerub'enkan"},{10436,"Baroness Anastari"},{10438,"Maleki the Pallid"},{10435,"Magistrate Barthilas"},{10439,"Ramstein the Gorger"},{10440,"Baron Rivendare"},},
    [349]={{13282,"Noxxion"},{12258,"Razorlash"},{12236,"Lord Vyletongue"},{12237,"Meshlok the Harvester"},{12225,"Celebras the Cursed"},{12203,"Landslide"},{13601,"Tinkerer Gizlock"},{13596,"Rotgrip"},{12201,"Princess Theradras"},},
    [389]={{11517,"Oggleflint"},{11520,"Taragaman the Hungerer"},{11518,"Jergosh the Invoker"},{11519,"Bazzalan"},},
    [429]={{14354,"Pusillin"},{11490,"Zevrim Thornhoof"},{13280,"Hydrospawn"},{14327,"Lethtendris"},{11492,"Alzzin the Wildshaper"},{16097,"Isalien"},{14326,"Guard Mol'dar"},{14322,"Stomper Kreeg"},{14321,"Guard Fengus"},{14323,"Guard Slip'kik"},{14325,"Captain Kromcrush"},{14324,"Cho'Rush the Observer"},{11501,"King Gordok"},{11489,"Tendris Warpwood"},{11467,"Tsu'zee"},{11487,"Magister Kalendris"},{11488,"Illyanna Ravenoak"},{11496,"Immol'thar"},{14506,"Lord Hel'nurath"},{11486,"Prince Tortheldrin"},},
    [2959]={{247126,"Atrexis the Grave Knight"},{245999,"Arcane Anomaly"},{246003,"Fel Ancient"},{246017,"Unstable Sentinel"},{246008,"Mana Devourer"},{246016,"Arcanic Enigma"},{247032,"Lyn the Ignored"},{246020,"Shade of the Archmage"},},
    [2970]={{258905,"Zul'Alai"},{258924,"Var'Taka"},{260042,"Captain Dreadrise"},{0,"Deathless Marrow"},{264177,"Gill"},{264172,"Umbra"},{260468,"\"Pyromancer\" Braxton"},{260274,"Min'loth the Serpent"},},
    [2974]={{247206,"Impaan the Imprisoner"},{247198,"Bonesnout the Unbroken"},{269104,"Moontouched Wanderer"},{269111,"Gortek the Apprentice"},{250034,"Tunnelweb Matriarch"},{269151,"Sabella No-Eyes"},{247195,"Withermaw"},{247209,"Elder Shaman Bloodmane"},{247207,"Blackmaw Behemoth"},{247231,"Unbound Spirit"},{247234,"Varrox Bleakhoof"},},
    [2994]={{255391,"Overseer Wrex"},{256236,"The Questioner"},{255997,"Tidemistress Ca'zass"},{257016,"Katerina the Cleaner"},{255702,"Blazeroar"},},
    [2998]={{260322,"Saltspine"},{260325,"Shadetooth"},{260326,"Relic Guardian"},},
    [2999]={{250660,"The Baron"},{250483,"Witherfang"},{256035,"Viktor the Vile"},{250631,"The Abandoned"},{256097,"Bjork"},{250657,"Rath'mael"},{0,"Lordaeron Captain"},},
    [3001]={{253201,"Titanosaur"},{261813,"Venomridge"},{261812,"Thunderhoof"},{262127,"Direhorn Matriarch"},{261974,"Cinder"},{262081,"Bolt"},{262297,"Snowtalon"},{272561,"Vitrix"},{253218,"Izha'Rel"},{0,"Tor'Rel"},{261809,"Nanaya"},},
    [3039]={{258966,"Slavecrusher Grox"},{258972,"Twilight Commander Zarmok"},{259281,"War Handler Ashka"},{258964,"Nar'gurk"},{264773,"Bossman Toof"},{262716,"Kroog"},{258968,"Overlord Mugg"},},
    [3065]={{261306,"Faldrim Anvilmar"},{0,"Magmatus"},{261311,"Plunder"},{261319,"Durgen Dirgehammer"},},
}
function AT.GetForeverDungeonBossFacts(instanceID)
    return ordinary(instanceID) and bossFacts[instanceID] or nil
end

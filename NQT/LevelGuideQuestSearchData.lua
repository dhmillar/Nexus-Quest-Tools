-- Read-only catalog for the Level Guide's Quest Search view.
-- Stock character data is captured only when the visible search UI asks for it.
local _, AT = ...
local function plain(x) return not issecretvalue or not issecretvalue(x) end
local function call(fn,...)
    if not plain(fn) or type(fn)~="function" then return end
    local ok,v=pcall(fn,...);if ok and plain(v) then return v end
end
local function field(t,k)
    if plain(t) and type(t)=="table" then local v=t[k];if plain(v) then return v end end
end
local function id(x) return plain(x) and type(x)=="number" and x>0 and x<2147483648 and x%1==0 end
local function caption(x)
    if plain(x) and type(x)=="string" and #x>0 and #x<=240 and not x:find("[%z\1-\31\127]") then return x end
end
local function fold(x)
    return x:lower():gsub("’","'"):gsub("‘","'"):gsub("[%s%p]+"," "):gsub("^ ",""):gsub(" $","")
end
-- Joining punctuation is an exact-title rescue, not an alternate tokenizer.
-- Keep contractions/names intact except for an apostrophe between letters.
-- The fast scan accepts ASCII apostrophes and the UTF-8 lead byte of U+2018/19.
local function joinedTitle(x)
    return (x:gsub("’","'"):gsub("‘","'"):gsub("([A-Za-z])'%f[A-Za-z]","%1"))
end
local function internal(q,name)
    -- Explicit source tags only. Genuine "Test of Lore" and "Target Dummy"
    -- must stay searchable. Diagnostics are isolated, never chain members.
    local n=name:lower():match("^%s*(.*)$")
    return (AT.QuestSearchInternal or {})[q]==true or n:match("^<unused>") or n:match("^<nyi>")
        or n:match("^<test>") or n:match("^%[never used%]") or n:match("^<txt>")
end
local function titleOrder(a,b)
    if a.normalized~=b.normalized then return a.normalized<b.normalized end
    return a.id<b.id
end
local function zoneOrder(a,b)
    if a.key=="unknown" or b.key=="unknown" then return a.key~=b.key and b.key=="unknown" end
    if a.label~=b.label then return a.label<b.label end
    return a.key<b.key
end
local unknown="Unsorted"
-- Quest Search only. Individually corroborated Forever gameplay facts:
-- QuestieDB v1.1.14 original player traces (blob a4c5425485d2e716fe09756d78240f946d9a45a6):
-- https://github.com/Questie/QuestieDB/blob/v1.1.14/src/corrections/Forever/traces/foreverQuestRelationTraces.lua
-- Authored Forever prerequisite corrections (blob 1963b936de486a0dfb76094c7b26ada89f31894c):
-- https://github.com/Questie/QuestieDB/blob/v1.1.14/src/corrections/Forever/foreverQuestFixes.lua
-- Link admitted only when payout immediately precedes offer, plus offer set,
-- repeated absence and co-occurrence across 100+ characters. Native IDs/titles
-- independently checked. A record is not a blanket field import or offer gate.
local payoutPrior={
 [940]={98398,"Teldrassil","The Oracle Tree"},
 [78089]={78088,"Advice From Stormwind","A Strange Artifact"},
 [78090]={78089,"A Second Opinion","Advice From Stormwind"},
 [78092]={78091,"It Must Be Destroyed","Earning Your Salt"},
 [79235]={79229,"On the Lam","Highway Robbery"},
 [79364]={79360,"Eyes on the Sky","Elemental Aid"},
 [79975]={79974,"Eagle's Fist","Wet Job"},
 [80453]={80411,"Best Laid Plans","The Talisman of Kazdor"},
 [81764]={81762,"The Mysterious Merchant","Some Good News"},
 [81765]={81764,"Elrick, Paladin of the Silver Hand","The Mysterious Merchant"},
 [81917]={81900,"Chains That Bind","The Burning Beast"},
 [81919]={81917,"Brought to Heel","Chains That Bind"},
 [84138]={84137,"Frosty Favors","Mechanical Romance"},
 [88884]={88917,"Highborne Tablets","Slithering Looters"},
 [88917]={88821,"Slithering Looters","Making Contact"},
 [89037]={88884,"Murloc Thieves","Highborne Tablets"},
 [91294]={91285,"Touring the Grounds","Murlocs at the Gates"},
 [91531]={91500,"Revenge Exacted","An Explosive Gambit"},
 [91547]={91538,"Sin'dorei Tome of Summoning","Sin'dorei Tome of Summoning"},
 [91548]={91547,"Vek'zol","Sin'dorei Tome of Summoning"},
 [91745]={91743,"Mining Consultant","Rascally Rodents"},
 [91752]={91745,"The Big Picture","Mining Consultant"},
 [91758]={91752,"Follow That Kobold!","The Big Picture"},
 [91772]={91758,"Shhh! We're Hunting Kobolds","Follow That Kobold!"},
 [91775]={91772,"Book Return","Shhh! We're Hunting Kobolds"},
 [91777]={91775,"Rare Books","Book Return"},
 [91859]={91858,"A Curious Pair","Diplomatic Incident"},
 [91860]={91859,"A Grim Fate","A Curious Pair"},
 [91921]={91920,"Return to Quinn (Again)","Wild Eyes"},
 [92009]={92008,"Crate Expectations","Premiere Parts"},
 [92011]={92009,"Rubble Rummage","Crate Expectations"},
 [92014]={92015,"Fox Hole","Area Denial Skunks"},
 [92169]={90647,"Paying Back the Pact","The Staff of the Mountain"},
 [92171]={93773,"Taking to New Heights","The Pact"},
 [92317]={96939,"Stolen Life","The Balance of Life and Death"},
 [92328]={92011,"Siegecraft","Rubble Rummage"},
 [92329]={92328,"Drum Up Trouble","Siegecraft"},
 [92335]={96964,"Ashes of the Legion Ascent","A Clever Creature"},
 [92458]={92432,"Heart of Disruption","An Alarming Request"},
 [92461]={92460,"Harmony in Balance","Coming of Age"},
 [92469]={92465,"Return to Rorian","Agitators"},
 [92472]={92470,"The Next Step","Foul Matriarch"},
 [92500]={92171,"A Bit of the Sky","Taking to New Heights"},
 [92519]={97539,"Ward Restocking","Silky Sutures"},
 [92529]={93036,"Falaath Village","Infiltrating the Cult"},
 [92612]={96131,"Aid from Moonglade","An Oldstone But An Old Friend"},
 [92640]={94568,"Desperate Times","The Cult's True Plans"},
 [92643]={92881,"The Turncoat","The High Elder's Request"},
 [92644]={92643,"Unfortunate News","The Turncoat"},
 [92682]={92679,"Make Yourself Useful","Blood Tithe"},
 [92703]={92693,"Deliver the News","Standing Our Ground"},
 [92743]={1369,"A Conqueror's Crown","Broken Tears"},
 [92833]={92169,"Ve'han's Fall","Paying Back the Pact"},
 [92834]={92840,"Avenged Tenfold","Catching Wind"},
 [92840]={99260,"Catching Wind","Fillion's Mission"},
 [92841]={92743,"Valley of Bones","A Conqueror's Crown"},
 [92850]={92849,"The Missing Scholar","The Missing Scholar"},
 [92873]={92847,"Proof of Concept","Corrupting Tears"},
 [92894]={92873,"Bone Raising","Proof of Concept"},
 [92947]={93065,"Making Our Move","Prepare for Battle"},
 [93065]={92640,"Prepare for Battle","Desperate Times"},
 [93090]={93836,"What Comes Next","The Fate of Zephras"},
 [93128]={93122,"Khan Jehn","Checking Things Out"},
 [93196]={93188,"Khan Jehn","Return to Orgrul"},
 [93269]={93406,"Top of the Post","Unfrozen Deliveries"},
 [93383]={96559,"Contents Under Pressure","Supply Drop"},
 [93404]={93594,"Rot and Regret","Word of the Woods"},
 [93406]={93197,"Unfrozen Deliveries","Mending Communications"},
 [93465]={93464,"Notes on Draenethyst","The Visiting Mage"},
 [93547]={93407,"A Thorny Solution","A Thorn in the Paw"},
 [93684]={93679,"The Found One","Visions of Another"},
 [93685]={93684,"To Serve Kum'isha","The Found One"},
 [93738]={93737,"The Broken Construct","The Broken Construct"},
 [93739]={95350,"Exploring the Horde","Welcome to Azeroth"},
 [93773]={95006,"The Pact","Stolen Power"},
 [93797]={93791,"Boughs in the Wind","Speak with Belann"},
 [93831]={92111,"Sweetpaw Jam","Of Friend and Fur"},
 [93836]={92646,"The Fate of Zephras","Confront Lorthuna"},
 [93848]={92833,"Work Well Done","Ve'han's Fall"},
 [93927]={93926,"A Last Request","The Western Watch"},
 [93976]={93788,"The Goblin Trader","Borrowed Blades"},
 [94435]={94434,"A Lesson in Divinity","A Lesson in Divinity"},
 [94436]={94435,"A Lesson in Divinity","A Lesson in Divinity"},
 [94438]={94436,"A Lesson in Divinity","A Lesson in Divinity"},
 [94441]={94440,"A Lesson in Divinity","A Lesson in Divinity"},
 [94466]={94465,"Call of Fire","Call of Fire"},
 [94468]={94467,"Call of Fire","Call of Fire"},
 [94481]={94480,"A Serving of Strength","A Gift From Our Enemies"},
 [94500]={94499,"Call of Water","Call of Water"},
 [94501]={94500,"Call of Water","Call of Water"},
 [94502]={94501,"Call of Water","Call of Water"},
 [94568]={92644,"The Cult's True Plans","Unfortunate News"},
 [94615]={94613,"Foal Play","My Kingdom for a Horse"},
 [94617]={94615,"Coyote Huntin'","Foal Play"},
 [94669]={94668,"Pay to Play","Bloodmaster's Ring"},
 [94670]={94669,"Bloodmaster's Ring","Pay to Play"},
 [94733]={94964,"Our Ogre Friend","Bloodmaster's Ring"},
 [94739]={94670,"Bloodmaster's Ring","Bloodmaster's Ring"},
 [94744]={95428,"The Wayward Warrior","Clugfist's Decree"},
 [94793]={94864,"Training the Beast","Taming the Beast"},
 [94863]={94792,"Taming the Beast","Taming the Beast"},
 [94864]={94863,"Taming the Beast","Taming the Beast"},
 [94887]={94885,"Saving Marshal Ryan","Field Marshal's Log"},
 [94891]={94890,"News to Farholde","Bring Me His Head"},
 [94928]={94925,"A Few Furs for Friz","A Fur Trade"},
 [94962]={94739,"Bloodmaster's Ring","Bloodmaster's Ring"},
 [94964]={94962,"Bloodmaster's Ring","Bloodmaster's Ring"},
 [94965]={94737,"Bloodmaster's Ring","A Treat for a Friend"},
 [94974]={94973,"Key Ingredients","Krol'dok Moulding"},
 [94981]={94980,"Key Ingredients","Krol'dok Moulding"},
 [94984]={94907,"Tome of Twilight","A Small Favor"},
 [95006]={96209,"Stolen Power","The Ancient, Orokai"},
 [95034]={96204,"The Debt","The Windshaper's Wrath"},
 [95036]={95034,"A Moon-Kissed Blade","The Debt"},
 [95063]={94965,"Bloodmaster's Ring","Bloodmaster's Ring"},
 [95111]={95036,"An Underrated Talent","A Moon-Kissed Blade"},
 [95125]={95111,"Ott's Masterwork","An Underrated Talent"},
 [95126]={95125,"The Moonsilver Blade","Ott's Masterwork"},
 [95161]={92415,"Remember That I Love You","Remember That I Love You"},
 [95262]={95198,"The Secret Prison","The Return of the King?"},
 [95285]={95284,"Right Place, Wrong Time","The Elite of the Elite"},
 [95293]={95288,"Smuggler's Special","Smuggler's Paradise"},
 [95296]={95294,"Shipping and Handling","Smuggler's Bargain"},
 [95309]={95285,"No Orc Left Behind","Right Place, Wrong Time"},
 [95312]={95383,"Coming to Collect","Shipping and Handling"},
 [95319]={95318,"Crystalline Collection","Taste of Ash"},
 [95321]={95312,"Tazzik's Dues","Coming to Collect"},
 [95322]={95295,"Get the Goods","I Know a Guy"},
 [95325]={95322,"We've Been Robbed!","Get the Goods"},
 [95349]={93090,"The Earthen Ring","What Comes Next"},
 [95383]={95296,"Shipping and Handling","Shipping and Handling"},
 [95418]={95427,"Spread the Word","Twilight No More!"},
 [95420]={95418,"Land of Giants","Spread the Word"},
 [95472]={95321,"Consolation Prize","Tazzik's Dues"},
 [95774]={4921,"Her Name Is Olgra","Lost in Battle"},
 [95955]={95951,"Stick 'Em","Fetch 'n' Fletch"},
 [95984]={95983,"Song of the Strider","A Feast for Buzzards"},
 [96010]={92914,"Fragments of the Pylons","Strange Pylons"},
 [96018]={96010,"Powering the Pylons","Fragments of the Pylons"},
 [96060]={93546,"Tempered Expectations","Spectral Iron Ore"},
 [96104]={96103,"Song of the Strider","A Feast for Buzzards"},
 [96105]={96104,"King of the Wild Plains","Song of the Strider"},
 [96108]={96107,"Poison Tips","Feathers for Fletching"},
 [96109]={96108,"A Hunter's Quiver","Poison Tips"},
 [96131]={96321,"An Oldstone But An Old Friend","The Dying God"},
 [96135]={79358,"Heed My Call","Storm, Earth, and Fire"},
 [96209]={92612,"The Ancient, Orokai","Aid from Moonglade"},
 [96390]={96392,"Nip 'Em in the Bud","Farsen's Watch"},
 [96393]={96391,"Old Ironforge Incursion","Underground Map"},
 [96494]={92593,"Gathering Storm","Avalanche of Corruption"},
 [96529]={96494,"A Shaw Deal","Gathering Storm"},
 [96559]={92064,"Supply Drop","Tree Free"},
 [96676]={96529,"Unsealing Blackthorne Pact","A Shaw Deal"},
 [96782]={96781,"Covert Extraction","What's the Big Idea?"},
 [96796]={94479,"Woods Workshop","One Person's Trash"},
 [96812]={96799,"Thicker Than Water","A Heavy Responsibility"},
 [96896]={96899,"A Righteous Cause","Bandarion Keep"},
 [96930]={93773,"The Capricious Corvid","The Pact"},
 [96931]={96930,"Heading Up the Mountain","The Capricious Corvid"},
 [96939]={96931,"The Balance of Life and Death","Heading Up the Mountain"},
 [96964]={96931,"A Clever Creature","Heading Up the Mountain"},
 [96971]={96964,"To Outfox a Demon","A Clever Creature"},
 [96978]={96931,"Violent Venison","Heading Up the Mountain"},
 [96983]={96959,"Yashiro's Windwalk","Blademaster's Bonfires"},
 [96984]={92434,"Heart of Disruption","Blood in the Streets"},
 [96999]={96998,"Wrap Return","Tribal Colors"},
 [97010]={97009,"Blind Vengeance","Maerion's Misery"},
 [97222]={97220,"Gatehouse Goods","Philmor's Favor"},
 [97249]={97246,"Favorite Food","Meal Appeal"},
 [97290]={97289,"Unending Torment","Unending Torment"},
 [97291]={97290,"Unending Torment","Unending Torment"},
 [97292]={97291,"Unending Torment","Unending Torment"},
 [97986]={8152,"Argent Arbiter","Rapid Escape"},
 [98065]={98046,"Crown of the Earth","Crown of the Earth"},
 [98095]={98094,"Valuable Vantages","Scout Support"},
 [98109]={97986,"Bleeding Edge","Argent Arbiter"},
 [98209]={98208,"Bloom of the Heavens","Bloom of the Heavens"},
 [98216]={299,"Understanding Our Present","Uncovering the Past"},
 [98240]={98072,"Crimson Crate Delivery","Crocs of the Sky"},
 [98283]={275,"Carnage","Blisters on the Land"},
 [98298]={99,"Arugal's Folly","Arugal's Folly"},
 [98310]={98216,"Gleaning Our Future","Understanding Our Present"},
 [98313]={98310,"For Further Study","Gleaning Our Future"},
 [98392]={937,"Darkness in the Glade","The Enchanted Glade"},
 [98398]={98392,"The Oracle Tree","Darkness in the Glade"},
 [98403]={932,"Twisted Hatred","Twisted Hatred"},
 [98427]={98424,"Ceasing Operations","Fizsprocket's Notes"},
 [98545]={96896,"Leonid's Letter","A Righteous Cause"},
 [98823]={95664,"Earthen Echo","Elder Knowledge"},
 [98824]={95810,"Prehistoric Prism","Lost Relic Carry"},
 [99050]={99047,"The Great Tree Provides","Not Dead Yet"},
 [99080]={99101,"Drive Them Out","Our Ancient Enemy"},
 [99082]={99080,"The High Chieftain","Drive Them Out"},
 [99101]={99081,"Our Ancient Enemy","Grim Tidings"},
 [99156]={356,"Rear Guard Patrol","Rear Guard Patrol"},
 [99258]={99257,"Mana Mania","A Heart of Crystal"},
 [99260]={92850,"Fillion's Mission","The Missing Scholar"},
}
-- Exact paid-to-offered witnesses for key and raid attunement steps.
-- QuestieDB Forever v1.1.14 relation trace a4c5425485d2e716fe09756d78240f946d9a45a6
-- shows handoff, offer-set, absence and co-occurrence for each named pair.
-- Search only: do not add these to the catalog-preview veto or offer gates.
local searchKeyPayoutPrior={
 [3802]={3801,"Dark Iron Legacy","Dark Iron Legacy"},
 [6502]={6501,"Drakefire Amulet","The Dragon's Eye"},
 [6602]={6601,"Blood of the Black Dragon Champion","Ascension..."},
}
-- Search-only singleton prerequisites for two distinct Forever chapters.
-- Exact 100+ character paid-to-offered handoff, offer-set, absence and
-- co-occurrence witnesses: a4c54254, also signed in corrections 1963b936.
-- Keep the parallel Westfall branches separate, and do not infer their
-- shared successor or the adjacent Mistpaw sibling from recorded order.
local searchChapterPayoutPrior={
 [92747]={92745,"Moonbrook Espionage","The State of the Mines"},
 [92748]={92747,"Explosive Consultation","Moonbrook Espionage"},
 [92750]={92748,"Detonation at a Distance","Explosive Consultation"},
 [92111]={93952,"Of Friend and Fur","Balance Through Strength"},
 [91697]={93831,"Meet the Elders","Sweetpaw Jam"},
 [93826]={91697,"Deal Dread to Deadwood","Meet the Elders"},
}
-- Recorded current-catalog prerequisites. Exact Forever QuestieDB
-- v1.1.14 paid-to-offered witnesses a4c54254, authored 1963b936, and
-- matching 71542 titles/zone/side. The two parents at #88813 are AND.
-- No use by the Leveling availability, reward or route providers.
local searchRegionalRequirements={
    {16,"55155555b1354c4d",{
        [88807]="Slay the Spitelash",[88809]="Preserving Eldarath",
        [88812]="Reclaiming Ravencrest",[88813]="The Head of the Serpent",
        [88821]="Making Contact",
    },{
        [88809]={88807},[88812]={88807},[88821]={88807},
        [88813]={88809,88812},
    }},
    {616,"ffffffffffffffff",{
        [95319]="Crystalline Collection",[95378]="The Hydra's Head",
        [95379]="A Revenge So Sweet",[96435]="A Fitting End",
    },{
        [95378]={95319},[95379]={95319},[96435]={95378},
    }},
    {16591,"ffffffffffffffff",{
        [95119]="Unfriendly Competition",[95122]="Unchecked Expansion",
        [95123]="A Blast Ye Scurvy Dogs!",[95124]="Admiral Lamora",
        [95165]="See Ya, Scallywags!",
    },{
        [95122]={95119},[95123]={95119},[95124]={95123},[95165]={95123},
    }},
}
-- Share only this small signed AND table with the unconfirmed zone
-- comparison. Do not load the Search index, infer gates from quest order,
-- or change the availability, reward or waypoint providers.
do
    local byQuest={}
    for _,region in ipairs(searchRegionalRequirements) do
        for target in pairs(region[4]) do byQuest[target]=region end
    end
    function AT.ReviewRecordedZonePrerequisite(q,s)
        local region=byQuest[q.id]
        if not (region and q.status=="Recorded start" and q.eligible==true and q.fits==true and not q.held
            and not q.confirmed and not q.journeyOffers and s.historyLoaded==true and s.completed
            and s.completed[q.id]==false and s.listedQuestIDs and s.pendingAccepted and s.hiddenQuestIDs
            and type(GetBuildInfo)=="function") then return end
        local ok,version,build=pcall(GetBuildInfo)
        if not (ok and plain(version) and version=="1.60.1" and plain(build) and build=="71542") then return end
        local zone,mask,titles,requirements=unpack(region)
        local function matches(key)
            local record=field(AT.ForeverLevelGuideQuests,key)
            return caption(titles[key]) and field(record,3)==zone and field(record,4)==0
                and field(record,5)==mask and field(record,9)==titles[key]
        end
        if not matches(q.id) or q.name~=titles[q.id] then return end
        local check
        for _,key in ipairs(requirements[q.id]) do
            if not matches(key) then return end
            if not check and (s.completed[key]~=true or s.listedQuestIDs[key] or s.pendingAccepted[key]
                or s.hiddenQuestIDs[key] or s.retiredPending and s.retiredPending[key]) then check=titles[key] end
        end
        return check
    end
end
-- A display-only veto for a named catalog reference. It does not grant an
-- offer, change ranking, read the Search index, or supply routing evidence.
function AT.GetLevelingCatalogPayoutPrerequisite(q,title)
    local row=id(q) and payoutPrior[q]
    if not row then return end
    local base=AT.ForeverLevelGuideQuests
    local from=field(row,1)
    if id(from) and caption(title) and title==field(row,2) and field(field(base,q),9)==title
        and field(field(base,from),9)==field(row,3) then return from end
    return false
end
-- Search-only attunement links. The Forever quest records show separate
-- Alliance/Horde unlock chains, including the two otherwise orphaned
-- Skeleton Key turn-ins. The Call to Arms referrals are not required.
-- Keep these out of leveling eligibility, route planning and NPC offers.
local searchAttunements={
    {
        {5092,"Clear the Way"},{5097,"All Along the Watchtowers"},
        {5533,"Scholomance"},{5537,"Skeletal Fragments"},{5538,"Mold Rhymes With..."},
        {5801,"Fire Plume Forged"},{5803,"Araj's Scarab"},{5505,"The Key to Scholomance"},
    },
    {
        {5096,"Scarlet Diversions"},{5098,"All Along the Watchtowers"},
        {838,"Scholomance"},{964,"Skeletal Fragments"},{5514,"Mold Rhymes With..."},
        {5802,"Fire Plume Forged"},{5804,"Araj's Scarab"},{5511,"The Key to Scholomance"},
    },
}
local searchAttunementFaction={}
for faction,series in ipairs(searchAttunements) do
    for _,q in ipairs(series) do searchAttunementFaction[q[1]]={q[2],faction==1 and "Alliance" or "Horde"} end
end
-- Recorded branch identities, not an offer/eligibility gate. Efficient Games,
-- CC BY 4.0, Forever 71542 quest facts at ebe76f0ddf54b82c08dbe45041d953bece0995ca.
-- Only two otherwise identical current Search rows with opposite exact masks.
local sameTitleFaction={
    [1200]={6561,"Alliance","Blackfathom Villainy",719,27},
    [3369]={3370,"Horde","In Nightmares",17,25},
    [4986]={4987,"Alliance","Glyphed Oaken Branch",28,56},
    [6028]={6029,"Alliance","The Everlook Report",618,52},
    [8929]={8930,"Alliance","In Search of Anthion",139,60},
    [78916]={78917,"Alliance","The Heart of the Void",719,25},
    [86611]={86612,"Alliance","Stag Lord's Bauble",361,55},
    [89001]={91488,"Alliance","Home on the Range",16,48},
    [89013]={91608,"Alliance","Gettin' Buzzed",16,48},
    [89015]={91611,"Alliance","Deadliest Catch",16,56},
    [90813]={91607,"Alliance","Pay Dirt!",16,53},
    [91688]={95248,"Alliance","To the Summit of Eternity",616,59},
    [92343]={92344,"Horde","Get to the Roots of It",16554,55},
    [92345]={92346,"Alliance","Beneath Nordrassil",16,55},
    [92433]={97119,"Alliance","Now We're Cooking",616,57},
    [92449]={95026,"Alliance","Blight No More",616,58},
    [92458]={96984,"Alliance","Heart of Disruption",16544,33},
    [92591]={92592,"Alliance","Final Death",616,59},
    [92609]={95027,"Horde","Feathers in Flight",616,57},
    [92646]={93835,"Horde","Confront Lorthuna",16593,12},
    [93224]={93225,"Alliance","Carved Centaur Totems",405,40},
    [94532]={94678,"Horde","Gnoll Infestation",16591,38},
    [94745]={94889,"Horde","Carving a Path",16591,44},
    [94768]={94890,"Horde","Bring Me His Head",16591,46},
    [94968]={94982,"Horde","Eye of Mugg",16842,45},
    [94972]={94984,"Horde","Tome of Twilight",16842,44},
    [94973]={94980,"Horde","Krol'dok Moulding",16842,41},
    [95059]={95062,"Alliance","Frazzlespark's Crate",16591,36},
    [95935]={95936,"Alliance","Hail the Dragonslayer",16591,43},
    [95983]={96103,"Alliance","A Feast for Buzzards",16591,38},
    [95984]={96104,"Alliance","Song of the Strider",16591,39},
    [95991]={95992,"Alliance","WANTED: Ghostmaw",16591,42},
    [97173]={97198,"Alliance","Blackmaw Magic",16554,59},
}
-- Exact 71619 publisher title/area/level/opposite-race-mask pairs.
-- A pair must still be exactly the two displayed catalogue matches.
local sameTitleFaction71619={
    [1222]={1270,"Alliance","Stinky's Escape",15,37},
    [4101]={4102,"Alliance","Cleansing Felwood",361,55},
    [89001]={91488,"Alliance","Home on the Range",16,48},
    [89015]={91611,"Alliance","Deadliest Catch",16,56},
    [91881]={94782,"Alliance","The Western Post",616,57},
    [92433]={97119,"Alliance","Now We're Cooking",616,57},
    [92449]={95026,"Alliance","Blight No More",616,58},
    [92591]={92592,"Alliance","Final Death",616,59},
    [92609]={95027,"Horde","Feathers in Flight",616,57},
    [92646]={93835,"Horde","Confront Lorthuna",16593,12},
    [94745]={94889,"Horde","Carving a Path",16591,44},
    [94768]={94890,"Horde","Bring Me His Head",16591,46},
    [94972]={94984,"Horde","Tome of Twilight",16842,44},
    [94974]={94981,"Horde","Key Ingredients",16842,41},
    [95991]={95992,"Alliance","WANTED: Ghostmaw",16591,42},
    [96773]={97196,"Alliance","The Coldbringer's Eye",722,41},
    [94969]={95056,"Alliance","Krol'dok No More!",16842,42},
}
local sameTitleFactionBuild
local function factionBranchScope()
    if sameTitleFactionBuild~=nil then return sameTitleFactionBuild end
    local get=GetBuildInfo
    local ok,version,build
    if plain(get) and type(get)=="function" then ok,version,build=pcall(get) end
    sameTitleFactionBuild=false
    if ok and plain(version) and version=="1.60.1" and plain(build) and call(GetLocale)=="enUS" then
        if build==71542 or build=="71542" then sameTitleFactionBuild=71542
        elseif build==71619 or build=="71619" then sameTitleFactionBuild=71619 end
    end
    return sameTitleFactionBuild
end
local function annotateFactionBranches(found,total,offset,input)
    if offset~=0 or total~=2 or #found~=2 then return end
    local a,b=found[1],found[2]
    local build=factionBranchScope()
    local pair=build==71619 and sameTitleFaction71619[a.id] or build==71542 and sameTitleFaction[a.id]
    if not (pair and b.id==pair[1] and a.source=="catalog" and b.source=="catalog"
        and a.title==pair[3] and b.title==a.title and input:lower()==a.title:lower()
        and a.level==pair[5] and b.level==a.level and a.zoneKey==b.zoneKey and a.zoneKey~="unknown") then return end
    local base=AT.ForeverLevelGuideQuests
    local first,second=field(base,a.id),field(base,b.id)
    local alliance,horde="55155555b1354c4d","aa2aaaaa4e0ab3b2"
    local opposite=pair[2]=="Alliance" and "Horde" or "Alliance"
    if field(first,9)==a.title and field(second,9)==b.title
        and field(first,3)==pair[4] and field(second,3)==pair[4]
        and field(first,2)==pair[5] and field(second,2)==pair[5]
        and field(first,5)==(pair[2]=="Alliance" and alliance or horde)
        and field(second,5)==(opposite=="Alliance" and alliance or horde) then
        a.branchFaction,b.branchFaction=pair[2],opposite
    end
end
-- Current catalog corroboration for the fixed outdoor parent associations only.
-- Efficient Games (CC BY 4.0), JIVESCORP/eg-link-output-wowf
-- commit ebe76f0ddf54b82c08dbe45041d953bece0995ca, data/wowf/1.60.1.71542/quests.enUS.json.
-- Each ID/title and AreaID also agrees with the shipped current Search row.
-- Missing from this snapshot means no alias, not unavailable in the game.
local searchOutdoorCurrent={
    [6]=9,[7]=9,[18]=9,[21]=9,[33]=9,[54]=9,[3903]=9,[5261]=9,[7962]=9,[91745]=9,[91752]=9,[91758]=9,[92124]=9,
    [182]=132,[183]=132,[233]=132,[282]=132,[420]=132,[3361]=132,[3364]=132,[3365]=132,[5841]=132,
    [8]=154,[363]=154,[376]=154,[380]=154,[381]=154,[382]=154,[590]=154,[3901]=154,[3902]=154,[98389]=154,
    [456]=188,[459]=188,[916]=188,[917]=188,[3519]=188,[5842]=188,[97236]=188,
    [788]=363,[792]=363,[804]=363,[805]=363,[4402]=363,[4641]=363,[5441]=363,[5843]=363,
    [750]=220,[755]=220,[780]=220,
    [86615]=348,
    [95006]=2361,[96209]=2361,
    [96622]=16848,[96674]=16848,
}
-- Current 71542 native AreaTable and exact quest-template associations.
-- Data from Efficient Games, CC BY 4.0 (https://efficient.games).
-- JIVESCORP/eg-link-output-wowf 36695d3301cdd49d4787ae2cca20547ae95e7a7e,
-- quests.enUS.json blob a71a35bfdab00ee924c8b78cd7f382c7c4e01723.
-- AreaTable: wowsims/gamedata 187d644378bde069f1c9255b120d4737bf461dd9,
-- blob 21bf445b2adf97d62f7cb743a3658de1ca314819. Signed title, level and
-- area; exclude known dungeon, raid and duel records, never move a map pin.
local currentParentSearch={
    [15]={9,"Investigate Echo Ridge",3},
    [783]={9,"A Threat Within",1},
    [3904]={9,"Milly's Harvest",4},
    [3905]={9,"Grape Manifest",4},
    [7961]={9,"Waskily Wabbits!",1},
    [91743]={9,"Rascally Rodents",2},
    [91772]={9,"Shhh! We're Hunting Kobolds",4},
    [5805]={24,"Welcome!",1},
    [91741]={24,"Nibbled-On Book",2},
    [83934]={35,"Show Me the Money!",60},
    [97277]={77,"Grund and Gozwin",6},
    [6722]={131,"The Hunter's Path",10},
    [170]={132,"A New Threat",2},
    [179]={132,"Dwarven Outfitters",1},
    [218]={132,"The Stolen Journal",5},
    [79975]={146,"Eagle's Fist",32},
    [364]={154,"The Mindless Ones",2},
    [383]={154,"Vital Intelligence",5},
    [5847]={154,"Welcome!",1},
    [6395]={154,"Marla's Last Wish",5},
    [458]={188,"The Woodland Protector",1},
    [920]={188,"Tenaron's Summons",5},
    [921]={188,"Crown of the Earth",5},
    [928]={188,"Crown of the Earth",5},
    [3521]={188,"Iverron's Antidote",4},
    [3522]={188,"Iverron's Antidote",4},
    [4495]={188,"A Good Friend",4},
    [747]={220,"The Hunt Begins",2},
    [752]={220,"A Humble Task",2},
    [753]={220,"A Humble Task",3},
    [757]={220,"Rite of Strength",4},
    [763]={220,"Rites of the Earthmother",5},
    [781]={220,"Attack on Camp Narache",4},
    [1656]={220,"A Task Unfinished",5},
    [95805]={220,"Grace of An'she and Mu'sha",4},
    [5844]={221,"Welcome!",1},
    [86620]={348,"Fledgling Rescue",41},
    [787]={363,"The New Horde",1},
    [790]={363,"Sarkoth",5},
    [794]={363,"Burning Blade Medallion",5},
    [97279]={363,"Wayward Weapons",2},
    [978]={702,"Moontouched Wildkin",55},
    [979]={702,"Find Ranshalla",57},
    [3661]={702,"Favored of Elune?",47},
    [84135]={987,"Beach Bot",60},
    [3788]={1116,"Jonespyre's Request",50},
    [3791]={1116,"The Mystery of Morrowgrain",50},
    [8461]={1769,"Deadwood of the North",55},
    [8464]={1769,"Winterfall Activity",58},
    [8481]={1769,"The Root of All Evil",60},
    [8484]={1769,"The Brokering of Peace",60,true},
    [8485]={1769,"The Brokering of Peace",60},
    [86798]={1769,"Timbermaw Reinforcements",55},
    [84137]={2317,"Mechanical Romance",60},
    [84138]={2317,"Frosty Favors",60},
    [84213]={2317,"Rift Away",62},
    [89224]={16335,"Food Shortage",60,true},
    [89340]={16335,"Preposterously Prosed Postage",60},
    [89381]={16335,"Pin Cushion",60,true},
}
-- Exact native 71619 quest AreaTable category joins. Quest Search only:
-- no addition to dungeon membership, playable availability, route or map
-- geometry. An existing non-unknown location or contrary source wins.
local searchDungeonCategory71619={
    [2199]={"Uldaman","Lore for a Price",37,41,1517,81,"55155555b1354c4d",0,{{2,2842,5}}},
    [2923]={"Gnomeregan","Tinkmaster Overspark",20,26,133,81,"ffffffffffffffff",0,{}},
    [2953]={"Gnomeregan","More Sparklematic Action",25,30,133,81,"ffffffffffffffff",0,{{2,9308,1},{3,0,300}}},
    [4601]={"Gnomeregan","The Sparklematic 5200!",25,30,133,81,"ffffffffffffffff",0,{{2,9308,1},{3,0,300}}},
    [4602]={"Gnomeregan","The Sparklematic 5200!",25,30,133,81,"ffffffffffffffff",0,{{2,9308,1},{3,0,300}}},
    [4603]={"Gnomeregan","More Sparklematic Action",25,30,133,81,"ffffffffffffffff",0,{{2,9308,1},{3,0,300}}},
    [4606]={"Gnomeregan","The Sparklematic 5200!",25,30,133,81,"ffffffffffffffff",0,{}},
    [94997]={"Krol'dok Stronghold","Lingering Essence",38,42,16842,0,"55155555b1354c4d",0,{}},
    [95056]={"Krol'dok Stronghold","Krol'dok No More!",40,42,16842,81,"aa2aaaaa4e0ab3b2",0,{}},
    [95810]={"Excavation Site: Wetlands","Lost Relic Carry",24,31,16732,81,"55155555b1354c4d",0,{{2,270865,1}}},
    [96369]={"Alcaz Prison","Bad News for Folkar",48,53,16620,81,"aa2aaaaa4e0ab3b2",0,{}},
}
local function currentSearchDungeonCategory(q,record,name,area,level)
    local w=searchDungeonCategory71619[q]
    if not w or factionBranchScope()~=71619 or name~=w[2] or area~=w[5] or level~=w[4] then return end
    if field(record,9)~=w[2] or field(record,1)~=w[3] or field(record,2)~=w[4]
        or field(record,3)~=w[5] or field(record,4)~=w[6] or field(record,5)~=w[7]
        or field(record,8)~=w[8] or call(AT.ForeverDungeonName,nil,w[1])~=w[1] then return end
    local goals=field(record,10)
    if type(goals)~="table" or #goals~=#w[9] then return end
    local n=0
    for k in pairs(goals) do
        if not id(k) or k>#w[9] then return end
        n=n+1
    end
    if n~=#w[9] then return end
    for i,t in ipairs(w[9]) do
        local o=field(goals,i)
        if field(o,1)~=t[1] or field(o,2)~=t[2] or field(o,3)~=t[3] then return end
    end
    local scope="dungeon:"..(strlower or string.lower)(w[1]):gsub("’","'"):gsub("^the%s+",""):gsub("%s+$","")
    return scope,w[1]
end
local cache
local function build(checkpoint)
    if cache then return cache end
    local base=AT.ForeverLevelGuideQuests or {}
    local supplemental,nextFor,older=AT.QuestSearchObservedQuests or {},AT.QuestSearchObservedNext or {},AT.QuestSearchOlder or {}
    if AT.GetQuestSearchSupplement then supplemental,nextFor,older=AT.GetQuestSearchSupplement() end
    local ids={}
    for k in pairs(base) do if id(k) then ids[k]=true end end
    for k in pairs(supplemental) do if id(k) then ids[k]=true end end
    local classify=call(AT.GetLevelGuideQuestSearchZoneResolver)
    local ordered,byID,byZone,zones={},{},{},{}
    local joinedTitles={}
    local function addToZone(key,label,row)
        local group=byZone[key]
        if not group then group={key=key,label=label,hits={}};byZone[key]=group;zones[#zones+1]=group end
        group.hits[#group.hits+1]=row
    end
    for q in pairs(ids) do
        if checkpoint then checkpoint() end
        local live,old=supplemental[q],base[q]
        local name=caption(field(live,1)) or caption(field(old,9))
        if name then
            local development=not not internal(q,name)
            local area=field(live,3) or field(old,3)
            -- This is a catalog association, not a pickup, entry or reachability claim.
            local place=call(classify,area,q)
            local key,label=caption(field(place,"key")),caption(field(place,"label"))
            local linked=not development and call(AT.ForeverDungeonsForQuest,q)
            if not key or not label then
                if type(linked)=="table" and #linked==1 then
                    local dungeon=caption(field(linked,1))
                    if dungeon then key,label="dungeon:"..fold(dungeon),dungeon end
                end
            end
            local level=field(live,2) or field(old,2)
            if not development and not older[q] and not linked and (not key or key=="unknown") then
                local category,categoryLabel=currentSearchDungeonCategory(q,old,name,area,level)
                if category then key,label=category,categoryLabel end
            end
            if development then key,label="internal","Internal catalog records" end
            key,label=key or "unknown",label or unknown
            if not id(level) then level=nil end
            local priorBuild=older[q]
            local row={id=q,title=name,zoneKey=key,zoneLabel=label,level=level,previewMap=not development and field(place,"previewMap") or nil,
                source=development and "internal" or priorBuild and "archive" or "catalog",normalized=fold(name)}
            -- Keep the common eight-field record compact in Lua 5.1.
            if priorBuild~=nil then row.observedBuild=priorBuild end
            byID[q]=row
            if not development then
                ordered[#ordered+1]=row
                if name:find("['\226]") then
                    local joined=fold(joinedTitle(name))
                    if joined~="" and joined~=row.normalized then
                        local previous=joinedTitles[joined]
                        if previous==nil then joinedTitles[joined]=row
                        elseif previous then
                            local first=previous[1] or previous
                            if first.title~=name then
                                -- Do not equate differently spelled catalog identities.
                                joinedTitles[joined]=false
                            elseif previous[1] then previous[#previous+1]=row
                            else joinedTitles[joined]={first,row} end
                        end
                    end
                end
                addToZone(key,label,row)
                -- A corroborated outdoor parent widens this Search filter only.
                -- Keep the authored area, preview and global directory identity intact.
                local parentWitness=currentParentSearch[q]
                local previousParent=area and searchOutdoorCurrent[q]==area
                    and field(old,3)==area and field(old,9)==name
                local exactParent=parentWitness and parentWitness[1]==area
                    and parentWitness[2]==name and parentWitness[3]==level
                    and (not parentWitness[4] and field(old,3)==area and field(old,9)==name
                        and field(old,2)==level or parentWitness[4] and not old
                        and not older[q] and field(live,3)==area and field(live,1)==name and field(live,2)==level)
                if row.source=="catalog" and not linked and (previousParent or exactParent)
                    and key:sub(1,5)=="area:" then
                    local parentKey=field(place,"searchParentKey")
                    if parentKey then
                        local parentLabel=field(place,"searchParentLabel")
                        if parentLabel then
                            row.searchParentKey=parentKey
                            addToZone(parentKey,parentLabel,row)
                        end
                    end
                end
                -- Same-build variant area records are independent passive
                -- filter memberships, never a quest giver or route. The
                -- main directory still counts this one quest ID once.
                local alternate=field(AT.QuestSearchRecordedAreaAliases,q)
                if alternate and row.source=="catalog" and name==alternate[1]
                    and level==alternate[2] and area==alternate[3] then
                    local p=call(classify,alternate[4],q)
                    local k,l=caption(field(p,"key")),caption(field(p,"label"))
                    if k and l and k~=row.zoneKey then
                        row.searchRecordedAreaKey=k;row.searchRecordedAreaLabel=l
                        addToZone(k,l,row)
                    end
                end
                -- Existing effective Dungeons Browse membership is a passive filter,
                -- never a replacement for the canonical zone or preview source.
                if type(linked)=="table" and #linked>1 then
                    local filters={}
                    for i=1,#linked do
                        local dungeon=caption(field(linked,i))
                        if dungeon then
                            -- Match Level Guide's canonical dungeon keys, preserving punctuation.
                            local scope="dungeon:"..(strlower or string.lower)(dungeon):gsub("’","'"):gsub("^the%s+",""):gsub("%s+$","")
                            if scope~=key and not filters[scope] then
                                filters[scope]=true
                                addToZone(scope,dungeon,row)
                            end
                        end
                    end
                    row.dungeonFilters=filters
                end
            end
        end
    end
    -- An empty search is a true zone directory. Named results retain exact
    -- title/prefix/substring/term order, then title and quest ID for ties.
    table.sort(zones,zoneOrder)
    table.sort(ordered,titleOrder)
    for _,match in pairs(joinedTitles) do
        if match and match[1] then table.sort(match,titleOrder) end
    end
    local directory={}
    for _,group in ipairs(zones) do
        if checkpoint then checkpoint() end
        table.sort(group.hits,titleOrder);group.count=#group.hits;group.primaryCount=0
        for _,row in ipairs(group.hits) do
            if row.zoneKey==group.key then
                group.primaryCount=group.primaryCount+1
                directory[#directory+1]=row
            end
        end
    end
    local byNode,seen,unresolved,missingChoices,alternativesFrom={},{},{},{},{}
    local function edge(from,to,kind,group,optionSide,targetSide)
        if not id(from) or not id(to) then return end
        if from==to then unresolved[from]=true;return end
        local k=from..":"..to..":"..kind..":"..(group or "")
        if seen[k] then return end;seen[k]=true
        local a,b=byID[from],byID[to]
        optionSide=(optionSide==0 or optionSide==1 or optionSide==2) and optionSide or nil
        targetSide=(targetSide==0 or targetSide==1 or targetSide==2) and targetSide or nil
        if not a or not b or a.source=="internal" or b.source=="internal" then
            if a then unresolved[from]=true end;if b then unresolved[to]=true end
            -- A catalog gap can hide an OR arm. Keep only the validated
            -- group's coverage and faction, never an invented quest row.
            local key=kind=="hard_any" and b and b.source~="internal"
                and (caption(group) or (id(group) and tostring(group)))
            if key then
                local groups=missingChoices[to]
                if not groups then groups={};missingChoices[to]=groups end
                local m=groups[key]
                if not m then
                    m={to=to,group=key,count=0,bySide={},targetSide=targetSide}
                    groups[key]=m
                end
                local side=optionSide or 0
                m.count=m.count+1;m.bySide[side]=(m.bySide[side] or 0)+1
                m.scoped=m.scoped or optionSide~=nil or targetSide~=nil
            end
            return
        end
        local e={from=from,to=to,kind=kind}
        if group~=nil then e.group=group end
        if optionSide~=nil then e.optionSide=optionSide end
        if targetSide~=nil then e.targetSide=targetSide end
        if kind=="sequence" then
            local witness=(AT.QuestSearchPriorWitness or {})[from]
            if witness then e.witnessBuild=witness end
        end
        for _,n in ipairs({from,to}) do byNode[n]=byNode[n] or {};byNode[n][#byNode[n]+1]=e end
        if kind=="hard_any" then
            local refs=alternativesFrom[from]
            if not refs then refs={};alternativesFrom[from]=refs end
            refs[#refs+1]=e
        end
    end
    local hard={}
    local function prerequisite(from,to,k,g,optionSide,targetSide)
        if id(from) and id(to) and byID[from] and byID[to] then hard[from..":"..to]=true end
        edge(from,to,k,g,optionSide,targetSide)
    end
    local db=AT.NQTDB or {}
    for to,list in pairs(db.RecordedStartPrerequisites or {}) do
        for _,from in ipairs(list) do prerequisite(from,to,"hard_all") end
    end
    -- Read-only evidence, both exact Forever titles must match. Do not turn
    -- nextQuestId into a gate and do not pass these to leveling offer/routing.
    local observedPaid={}
    for _,witnesses in ipairs({payoutPrior,searchKeyPayoutPrior,searchChapterPayoutPrior}) do
        for to,row in pairs(witnesses) do
            local from=field(row,1)
            if byID[to] and byID[from] and byID[to].title==field(row,2) and byID[from].title==field(row,3)
                and byID[to].source=="catalog" and byID[from].source=="catalog" then
                prerequisite(from,to,"hard_all")
                observedPaid[from..":"..to]=true
            end
        end
    end
    for _,region in ipairs(searchRegionalRequirements) do
        local zone,mask,titles,requirements=unpack(region)
        local function exactCurrent(quest)
            local row,record=byID[quest],base[quest]
            local name=titles[quest]
            -- #88807 retains its historical Search stamp. The current .2072
            -- catalog and independent 71542 quest record both identify it;
            -- do not promote or generalize other archived nodes.
            local current=row and (row.source=="catalog" or quest==88807
                and row.source=="archive" and row.observedBuild==71309)
            return name and current and row.title==name
                and record and record[3]==zone and record[4]==0 and record[5]==mask and record[9]==name
        end
        for to,parents in pairs(requirements) do
            local admit=exactCurrent(to)
            for _,from in ipairs(parents) do admit=admit and exactCurrent(from) end
            if admit then
                for _,from in ipairs(parents) do
                    prerequisite(from,to,"hard_all")
                    observedPaid[from..":"..to]=true
                end
            end
        end
    end
    -- Exact current Tirion Fordring chapter: independent current Forever
    -- Stratholme guide and the quest pages establish paid requirements.
    -- All three first quests are AND; the same-titled #5846/#5848 stages
    -- are distinct deliveries. Search display only, never an offer gate,
    -- route, estimated duration or new prospective XP source.
    do
        local version,rawBuild
        if type(GetBuildInfo)=="function" then
            local ok,a,b=pcall(GetBuildInfo)
            if ok and plain(a) and plain(b) then version,rawBuild=a,b end
        end
        if version=="1.60.1" and (rawBuild==71619 or rawBuild=="71619") then
            local signed={
                [5542]={{52,56,139,0,"ffffffffffffffff",5,1.0,0,"Demon Dogs"},{{1,8596,20},{1,8597,5},{1,8598,5}}},
                [5543]={{52,56,139,0,"ffffffffffffffff",5,1.0,0,"Blood Tinged Skies"},{{1,8600,30}}},
                [5544]={{52,56,139,0,"ffffffffffffffff",5,1.0,0,"Carrion Grubbage"},{{2,13853,15}}},
                [5742]={{52,56,139,0,"ffffffffffffffff",1,1.0,0,"Redemption"},{}},
                [5781]={{52,57,139,0,"ffffffffffffffff",5,1.0,0,"Of Forgotten Memories"},{{2,14613,1}}},
                [5845]={{52,58,139,0,"ffffffffffffffff",5,1.0,0,"Of Lost Honor"},{{2,14625,1}}},
                [5846]={{52,58,139,0,"ffffffffffffffff",5,1.0,0,"Of Love and Family"},{}},
                [5848]={{52,60,2017,81,"ffffffffffffffff",5,2.1,0,"Of Love and Family"},{{2,14679,1}}},
                [5861]={{52,60,28,0,"ffffffffffffffff",4,1.0,0,"Find Myranda"},{{2,14872,1}}},
                [5862]={{52,60,28,1,"ffffffffffffffff",5,1.0,0,"Scarlet Subterfuge"},{{2,14872,1}}},
            }
            local requires={
                [5742]={5542,5543,5544},
                [5781]={5742},
                [5845]={5781},
                [5846]={5845},
                [5848]={5846},
                [5861]={5848},
                [5862]={5861},
            }
            local function exact(q)
                local w,row,d=signed[q],byID[q],base[q]
                if not (w and row and row.source=="catalog" and row.title==w[1][9]
                    and d and row.level==w[1][2]) then return false end
                for i=1,9 do if field(d,i)~=w[1][i] then return false end end
                local work=field(d,10)
                if type(work)~="table" or #work~=#w[2] then return false end
                for i,o in ipairs(w[2]) do
                    local v=field(work,i)
                    if field(v,1)~=o[1] or field(v,2)~=o[2] or field(v,3)~=o[3] then return false end
                end
                return true
            end
            for to,parents in pairs(requires) do
                local admit=exact(to)
                for _,from in ipairs(parents) do admit=admit and exact(from) end
                if admit then
                    for _,from in ipairs(parents) do
                        prerequisite(from,to,"hard_all")
                        observedPaid[from..":"..to]=true
                    end
                end
            end
        end
    end
    -- Verified Forever AND dependencies for two current Search branches.
    -- Require each exact catalog identity; archived rows do not qualify.
    do
        local groups={
            {16651,"ffffffffffffffff",35,93041,"Facing the Truth",38,0,
                93035,"Ravaging Ravagers",38,35,93037,"Outing Outcasts",40,35},
            {11,"55155555b1354c4d",22,98291,"Death to the Dragonmaw",30,1,
                98245,"Razormaw Needling",29,21,98246,"Trying Times",29,21},
        }
        for _,v in ipairs(groups) do
            local function exact(q,name,level,min,tag)
                local row,record=byID[q],base[q]
                return row and row.source=="catalog" and row.title==name and record
                    and record[1]==min and record[2]==level and record[3]==v[1]
                    and record[4]==tag and record[5]==v[2] and record[9]==name
            end
            local to,left,right=v[4],v[8],v[12]
            if exact(to,v[5],v[6],v[3],v[7])
                and exact(left,v[9],v[10],v[11],0)
                and exact(right,v[13],v[14],v[15],0) then
                for _,from in ipairs({left,right}) do
                    prerequisite(from,to,"hard_all")
                    observedPaid[from..":"..to]=true
                end
            end
        end
    end
    -- Blackmaw Hold: the published OR list spans two different faction
    -- versions. Native 71542 masks and direct handoffs leave exactly one
    -- same-faction predecessor for each current Search record.
    -- QuestieDB Forever fixes 1963b936 and relation traces a4c54254;
    -- Efficient Games 71542 quest identity, CC BY 4.0 (blob dd30620f).
    do
        local function blackmawRow(q,name,zone,tag,mask)
            local row,record=byID[q],base[q]
            return row and row.source=="catalog" and row.title==name and record
                and record[1]==45 and record[2]==55 and record[3]==zone
                and record[4]==tag and record[5]==mask and record[9]==name
        end
        local function blackmawRequired(from,to,mask)
            if blackmawRow(from,"Beneath Nordrassil",16,0,mask)
                and blackmawRow(to,"Get to the Roots of It",16554,81,mask) then
                prerequisite(from,to,"hard_all")
                observedPaid[from..":"..to]=true
            end
        end
        blackmawRequired(92345,92344,"55155555b1354c4d") -- Alliance
        blackmawRequired(92346,92343,"aa2aaaaa4e0ab3b2") -- Horde
    end
    -- Search-only Riverglades AND requirement. The v1.1.14 Forever
    -- authored group and original turn-in/offer/absence traces agree.
    -- These records do not authorize an offer, party action or route.
    do
        local function headsRow(q,name,level,tag)
            local row,record=byID[q],base[q]
            return row and row.source=="catalog" and row.title==name
                and record and record[1]==36 and record[2]==level and record[3]==16591
                and record[4]==tag and record[5]=="55155555b1354c4d" and record[9]==name
        end
        if headsRow(95562,"Cut Off the Heads",41,1)
            and headsRow(95642,"Abominable Magics",40,0)
            and headsRow(95643,"Indiscriminate Purge",40,0) then
            for _,from in ipairs({95642,95643}) do
                prerequisite(from,95562,"hard_all")
                observedPaid[from..":95562"]=true
            end
        end
    end
    for to,links in pairs(db.QuestSearchRecordedRelations or {}) do
        for _,link in ipairs(links) do
            local from,kind=link[1],link[2]
            if kind=="hard_all" or kind=="hard_any" then
                prerequisite(from,to,kind,link[3])
            elseif (kind=="sequence" or kind=="breadcrumb") and not observedPaid[from..":"..to] then
                edge(from,to,kind,link[3])
            end
        end
    end
    for _,series in ipairs(searchAttunements) do
        for i=2,#series do
            local a,b=series[i-1],series[i]
            local from,to=byID[a[1]],byID[b[1]]
            if from and to and from.source~="internal" and to.source~="internal"
                and from.title==a[2] and to.title==b[2] then
                prerequisite(a[1],b[1],"hard_all")
            end
        end
    end
    for _,e in ipairs(call(AT.GetLevelGuideQuestSearchDungeonEdges) or {}) do
        prerequisite(e.from,e.to,e.kind,e.group)
    end
    for _,e in ipairs(call(AT.GetLevelGuideQuestSearchOutdoorEdges) or {}) do
        prerequisite(e.from,e.to,e.kind,e.group,e.optionSide,e.targetSide)
    end
    if AT.GetLevelGuideCampaignRule then
        for to,d in pairs(base) do
            local rule=AT.GetLevelGuideCampaignRule(to,d)
            if rule and rule[7] then
                for _,from in ipairs(rule[7]) do prerequisite(from,to,"hard_all") end
            end
        end
    end
    -- Exact client nextQuestId is order evidence, not an unlock requirement.
    -- If a more recent record names an alternative, never silently stitch an older link onto it.
    local related={}
    local different=AT.QuestSearchDifferentEligibility or {}
    local heldBack=AT.QuestSearchUnpaired or {}
    local expanded=db.QuestSearchExpandedSequence or {}
    local function rel(a,b)
        if not byID[a] or not byID[b] or byID[a].source=="internal" or byID[b].source=="internal" then return end
        related[a]=related[a] or {};related[b]=related[b] or {}
        related[a][b]=true;related[b][a]=true
    end
    -- The 71542 archived Highland Hides row points backwards to
    -- Young Crocolisk Skins. Current explicit Forever unlock reports
    -- establish 484 -> 98815, and the signed two identities agree.
    -- Suppress only the contradictory advisory sequence, never a hard edge.
    local function reversedHalloran(from,to)
        return from==98815 and to==484 and hard["484:98815"]
            and call(AT.GetLevelGuideAllianceStoryForecast,from,base[from],71619)
            and call(AT.GetLevelGuideAllianceStoryForecast,to,base[to],71619)
    end
    for to,list in pairs(db.GuideChainPredecessors or {}) do
        for _,from in ipairs(list) do
            if not reversedHalloran(from,to) and not hard[from..":"..to] and expanded[from]~=to then
                if heldBack[from]==to then unresolved[from]=true
                elseif different[from]==to or id(nextFor[from]) and nextFor[from]~=to then rel(from,to)
                else edge(from,to,"sequence") end
            end
        end
    end
    for from,to in pairs(nextFor) do
        if not reversedHalloran(from,to) and expanded[from]~=to then
            if heldBack[from]==to then unresolved[from]=true
            elseif different[from]==to then rel(from,to)
            elseif id(to) and not hard[from..":"..to] then edge(from,to,"sequence") end
        end
    end
    cache={ordered=ordered,directory=directory,byZone=byZone,byID=byID,zones=zones,byNode=byNode,alternativesFrom=alternativesFrom,related=related,unresolved=unresolved,missingChoices=missingChoices,joinedTitles=joinedTitles}
    return cache
end

-- Ekkal offers two distinct entries with the same title and item.
-- Exact quest/item records: ForeverDB and Wowhead Forever quest IDs
-- 97327 (initial five-pouch quest) and 96246 (reputation exchange).
-- Labels do not create a prerequisite, live offer, or faction restriction.
function AT.GetQuestCatalogVariantLabel(q,title)
    if not id(q) or not plain(title) or title~="Blackmaw Pouches" or (q~=97327 and q~=96246) then return end
    local info=field(AT.ForeverLevelGuideQuests,q)
    local rows=field(info,9)==title and field(info,10)
    local row=type(rows)=="table" and #rows==1 and rows[1]
    if type(row)=="table" and row[1]==2 and row[2]==273050 and row[3]==5 then
        return q==96246 and "Repeatable exchange" or "Intro quest"
    end
end
-- Current public catalog exact faction identities, including the corresponding
-- authored alternatives. Efficient Games CC BY 4.0, JIVESCORP/eg-link-output-wowf
-- 36695d3301cdd49d4787ae2cca20547ae95e7a7e; 1.60.1.71542 quests.enUS.json.
-- These masks identify faction only; they do not create a pickup or offer.
local currentFactionRows={
    [8484]={"The Brokering of Peace",1},
    [8485]={"The Brokering of Peace",2},
    [8951]={"Anthion's Parting Words",1},
    [8952]={"Anthion's Parting Words",1},
    [8953]={"Anthion's Parting Words",1},
    [8954]={"Anthion's Parting Words",1},
    [8955]={"Anthion's Parting Words",1},
    [8956]={"Anthion's Parting Words",1},
    [8957]={"Anthion's Parting Words",2},
    [8958]={"Anthion's Parting Words",1},
    [8999]={"Saving the Best for Last",1},
    [9000]={"Saving the Best for Last",1},
    [9001]={"Saving the Best for Last",1},
    [9002]={"Saving the Best for Last",1},
    [9003]={"Saving the Best for Last",1},
    [9004]={"Saving the Best for Last",1},
    [9005]={"Saving the Best for Last",1},
    [9006]={"Saving the Best for Last",1},
    [9007]={"Saving the Best for Last",2},
    [9008]={"Saving the Best for Last",2},
    [9009]={"Saving the Best for Last",2},
    [9010]={"Saving the Best for Last",2},
    [9011]={"Saving the Best for Last",2},
    [9012]={"Saving the Best for Last",2},
    [9013]={"Saving the Best for Last",2},
    [9014]={"Saving the Best for Last",2},
    [9016]={"Anthion's Parting Words",2},
    [9017]={"Anthion's Parting Words",2},
    [9018]={"Anthion's Parting Words",2},
    [9019]={"Anthion's Parting Words",2},
    [9020]={"Anthion's Parting Words",2},
    [9021]={"Anthion's Parting Words",2},
    [9022]={"Anthion's Parting Words",2},
    [82081]={"A Broken Ritual",1},
    [82083]={"A Broken Ritual",2},
    [84179]={"Anthion's Parting Words",1},
    [84180]={"Anthion's Parting Words",1},
    [84181]={"Anthion's Parting Words",1},
    [84182]={"Anthion's Parting Words",1},
    [84183]={"Anthion's Parting Words",1},
    [84184]={"Anthion's Parting Words",1},
    [84185]={"Anthion's Parting Words",1},
    [84186]={"Anthion's Parting Words",1},
    [84187]={"Anthion's Parting Words",2},
    [84188]={"Anthion's Parting Words",2},
    [84189]={"Anthion's Parting Words",2},
    [84190]={"Anthion's Parting Words",2},
    [84191]={"Anthion's Parting Words",2},
    [84192]={"Anthion's Parting Words",2},
    [84193]={"Anthion's Parting Words",2},
    [84194]={"Anthion's Parting Words",2},
    [84195]={"Saving the Best for Last",1},
    [84196]={"Saving the Best for Last",1},
    [84197]={"Saving the Best for Last",1},
    [84198]={"Saving the Best for Last",1},
    [84199]={"Saving the Best for Last",1},
    [84200]={"Saving the Best for Last",1},
    [84201]={"Saving the Best for Last",1},
    [84202]={"Saving the Best for Last",1},
    [84203]={"Saving the Best for Last",2},
    [84205]={"Saving the Best for Last",2},
    [84206]={"Saving the Best for Last",2},
    [84207]={"Saving the Best for Last",2},
    [84208]={"Saving the Best for Last",2},
    [84210]={"Saving the Best for Last",2},
    [93733]={"Greaser Greetings",1},
    [94399]={"Ravasaur Provisions",2},
    [97413]={"Anthion's Parting Words",2},
    [97414]={"Saving the Best for Last",2},
    [97449]={"Anthion's Parting Words",1},
    [97450]={"Saving the Best for Last",1},
    [100360]={"You're Hired!",1},
    [100361]={"You're Hired!",2},
    [100362]={"Special Deliveries",1},
    [100363]={"Special Deliveries",2},
}
-- These signed current quest records are ordinary world-object pickups,
-- not item starters. Keep quest side independent of the object's unknown
-- actor faction, and keep all three map points strictly passive/approximate.
-- https://warcrafthub.com/forever/quest/439-rot-hide-clues
-- https://questing.wiki/wow-forever/quests/439/
-- https://warcrafthub.com/forever/quest/478-maps-and-runes
-- https://questing.wiki/wow-forever/quests/478/
-- https://warcrafthub.com/forever/quest/902-samophlange
-- https://questing.wiki/wow-forever/quests/902/
-- https://warcrafthub.com/forever/quest/199-a-dark-threat-looms
-- https://questing.wiki/wow-forever/quests/199/
-- https://warcrafthub.com/forever/quest/230-svens-camp
-- https://questing.wiki/wow-forever/quests/230/
local lowQuestObjectRows={
    [199]={1,2563,{16,18,38,0,"ffffffffffffffff",5,1,0,"A Dark Threat Looms"},
        {1432,.5619,.1323,0,257,"Suspicious Barrel",1},"Loch Modan",1415},
    [230]={1,2161,{20,25,10,0,"ffffffffffffffff",3,1,0,"Sven's Camp"},
        {1431,.4993,.7763,0,59,"Mound of loose dirt",1},"Duskwood",1415},
    [439]={2,3234,{10,16,130,0,"ffffffffffffffff",2,1,0,"Rot Hide Clues"},
        {1421,.5836,.3498,0,1593,"Corpse Laden Boat",1},"Silverpine Forest",1415},
    [478]={2,3353,{10,14,130,0,"ffffffffffffffff",4,1,0,"Maps and Runes"},
        {1421,.4992,.603,0,1627,"Dalaran Crate",1},"Silverpine Forest",1415},
    [902]={0,5054,{10,16,17,0,"ffffffffffffffff",5,1,0,"Samophlange"},
        {1413,.5236,.1166,0,4141,"Control Console",1},"The Barrens",1414},
}
local function lowQuestObjectIdentity(q,row)
    local sign=lowQuestObjectRows[q]
    if not sign or not row or row.source~="catalog" or row.title~=sign[3][9]
        or row.level~=sign[3][2] or call(GetLocale)~="enUS"
        or not plain(GetBuildInfo) or type(GetBuildInfo)~="function" then return end
    local ok,version,reported=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(reported) and version=="1.60.1"
        and (reported==71619 or reported=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    for i,value in ipairs(sign[3]) do if field(d,i)~=value then return end end
    local work=field(d,10)
    local goal=field(work,1)
    if type(work)~="table" or #work~=1 or type(goal)~="table" or #goal~=3
        or field(goal,1)~=2 or field(goal,2)~=sign[2] or field(goal,3)~=1 then return end
    local item=field(AT.LevelGuideItemStarts,q)
    local locations=field(item,2)
    if field(item,1)~=sign[2] or type(locations)~="table" or next(locations)~=nil
        or field(field(AT.ForeverQuestItemOrigins,sign[2]),q)~=2 then return end
    local db=AT.NQTDB
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    if not (absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,sign[2])
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.LevelGuideQuestGivers,q) and absent(field(db,"Starts"),q)
        and absent(field(db,"ClassicStarts"),q) and absent(AT.ForeverObservedOfferContacts,q)
        and absent(AT.ForeverSourceLinkedQuestStarters,q)) then return end
    local recorded=field(AT.LevelGuideMoreOffers,q)
    local v=field(recorded,1)
    if type(recorded)~="table" or #recorded~=1 or type(v)~="table" or #v~=#sign[4] then return end
    for i,value in ipairs(sign[4]) do if field(v,i)~=value then return end end
    return sign
end
local function currentFactionIdentity(row,includeLowObject)
    if not row or row.source~="catalog" or not factionBranchScope() then return end
    local exactObject=includeLowObject==true and lowQuestObjectIdentity(row.id,row)
    if exactObject and (exactObject[1]==1 or exactObject[1]==2) then return exactObject[1],"ffffffffffffffff" end
    local base=field(AT.ForeverLevelGuideQuests,row.id)
    local high=call(AT.GetLevelGuideHighQuestIdentity,row.id,base,71619)
    if high and high[1]>0 and row.title==field(base,9) and row.level==field(base,2) then return high[1],field(base,5) end
    local mid=call(AT.GetLevelGuideMidQuestIdentity,row.id,base,71619)
    if mid and row.title==field(base,9) and row.level==field(base,2) then return mid[1],field(base,5) end
    local dwarf=call(AT.GetLevelGuideDwarfQuestIdentity,row.id,base,71619)
    if dwarf and row.title==field(base,9) and row.level==field(base,2) then return 1,field(base,5) end
    local reagent=call(AT.GetLevelGuideReagentQuestIdentity,row.id,base,71619)
    if reagent and row.title==field(base,9) and row.level==field(base,2) then return reagent[1],field(base,5) end
    local hammertoe=call(AT.GetLevelGuideHammertoeChainIdentity,row.id,base,71619)
    if hammertoe and row.title==field(base,9) and row.level==field(base,2) then return 1,"ffffffffffffffff" end
    local tier=call(AT.GetLevelGuideTierSetQuestIdentity,row.id,base)
    if tier and row.title==tier[7] and row.level==tier[3] then return tier[9],tier[6] end
    if (row.id==720 or row.id==739) and row.title==field(base,9) and row.level==field(base,2) then
        if call(AT.GetLevelGuideAdditionalExactCensusSide,row.id,base)==1 then return 1,"ffffffffffffffff" end
    end
    if (row.id==1220 or row.id==1239) and row.title==field(base,9) and row.level==35 then
        local exact=call(AT.GetLevelGuideAdditionalExactCensusSide,row.id,base)
        if exact==1 or exact==2 then return exact,"ffffffffffffffff" end
    end
    if row.id==2338 and row.title=="Translating the Journal" and row.level==42
        and call(AT.GetLevelGuideAdditionalExactCensusSide,row.id,base)==2 then
        return 2,"ffffffffffffffff"
    end
    local witness=currentFactionRows[row.id]
    if not witness or row.title~=witness[1] then return end
    local mask=witness[2]==1 and "55155555b1354c4d" or "aa2aaaaa4e0ab3b2"
    if base and (field(base,9)~=row.title or field(base,5)~=mask) then return end
    return witness[2],mask
end
local function rowCopy(x)
    local identity=searchAttunementFaction[x.id]
    local currentSide=currentFactionIdentity(x,true)
    return {id=x.id,title=x.title,zoneKey=x.zoneKey,zoneLabel=x.zoneLabel,level=x.level,source=x.source,observedBuild=x.observedBuild,
        recordedAlternateArea=x.searchRecordedAreaLabel,
        factionLabel=identity and identity[1]==x.title and identity[2] or currentSide==1 and "Alliance" or currentSide==2 and "Horde" or nil, variantLabel=x.source=="catalog" and AT.GetQuestCatalogVariantLabel(x.id,x.title) or nil}
end
local searchSnapshotValid,searchListProgress,searchEarnedLedger
function AT.QueryLevelGuideQuestSearch(query,zoneKey,offset,limit,snapshot,wantXP,checkVisible,checkpoint,compactXP)
    if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed(true)) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
    local c=build(checkpoint)
    if not plain(query) or type(query)~="string" then query="" end
    local input=query:sub(1,160):gsub("^%s+",""):gsub("%s+$","")
    local literal=tonumber(input:match("^#?(%d+)$"))
    local normalized=fold(input)
    if not plain(zoneKey) or type(zoneKey)~="string" or zoneKey=="all" then zoneKey=nil end
    if not plain(offset) or type(offset)~="number" or offset~=offset or offset<0 then offset=0 end
    if not plain(limit) or type(limit)~="number" or limit~=limit or limit<1 then limit=40 end
    offset=math.min(100000,math.floor(offset));limit=math.min(100,math.floor(limit))
    local bands={{},{},{},{}}
    local pageEnd=offset+limit
    local total,primaryTotal=0,0
    local terms={}
    for t in normalized:gmatch("%S+") do terms[#terms+1]=t end

    local countProgress=searchSnapshotValid and searchSnapshotValid(snapshot)
    local matched=(countProgress or wantXP) and {} or nil
    local function check(row,joined)
        if zoneKey and zoneKey~=row.zoneKey and zoneKey~=row.searchParentKey and zoneKey~=row.searchRecordedAreaKey
            and not (row.dungeonFilters and row.dungeonFilters[zoneKey]) then return end
        if row.source=="internal" and row.id~=literal then return end
        local score
        if joined then score=4 -- an alternate spelling never sets exactMatchID
        elseif literal then if row.id==literal then score=1 end
        elseif normalized~="" then
            if row.normalized==normalized then score=1
            else
                local at=row.normalized:find(normalized,1,true)
                if at then score=at==1 and 2 or 3
                elseif #terms>1 then
                    -- A one-word query already failed the same literal search.
                    local all=true
                    for _,t in ipairs(terms) do if not row.normalized:find(t,1,true) then all=false;break end end
                    if all then score=4 end
                end
            end
        end
        if score then
            total=total+1
            if not zoneKey or row.zoneKey==zoneKey then primaryTotal=primaryTotal+1 end
            local b=bands[score]
            -- No row past this point in the same score band can reach
            -- the requested page, even if all higher bands are empty.
            -- Keep auditing all matches for counts, progress and XP.
            if #b<pageEnd then b[#b+1]=row end
            if matched then matched[#matched+1]=row.id end
        end
    end
    local group=zoneKey and c.byZone[zoneKey]
    local bucket=group and group.hits or not zoneKey and c.directory or {}
    local found,i={},0
    if literal then local q=c.byID[literal];if q then check(q) end
    elseif input=="" then
        total=#bucket
        primaryTotal=group and group.primaryCount or total
        if matched then for _,row in ipairs(bucket) do matched[#matched+1]=row.id end end
        for j=offset+1,math.min(total,offset+limit) do found[#found+1]=rowCopy(bucket[j]) end
    else
        for _,q in ipairs(zoneKey and bucket or c.ordered) do if checkpoint then checkpoint() end;check(q) end
        if total==0 and normalized~="" then
            -- Keep all ordinary exact/prefix/substring/term results and
            -- their order. A failed name lookup gets one exact alternate
            -- key, with the same zone/source test and original quest IDs.
            local key=input:find("['\226]") and fold(joinedTitle(input)) or normalized
            local match=c.joinedTitles[key]
            if match then
                if match[1] then for _,row in ipairs(match) do check(row,true) end
                else check(match,true) end
            end
        end
    end
    for _,b in ipairs(bands) do
        for _,x in ipairs(b) do
            i=i+1
            if i>offset and #found<limit then found[#found+1]=rowCopy(x) end
            if #found==limit then break end
        end
        if #found==limit then break end
    end
    annotateFactionBranches(found,total,offset,input)
    local zones={}
    for i,z in ipairs(c.zones) do zones[i]={key=z.key,label=z.label,count=z.count} end
    local relevantEdges
    if wantXP and matched then
        relevantEdges={}
        local included={}
        for _,id in ipairs(matched) do
            if checkpoint then checkpoint() end
            -- Reuse the exact outbound alternatives in the same graph
            -- insertion order. Do not traverse unrelated incoming edges or
            -- allocate an empty adjacency list for every catalog-only row.
            local edges=c.alternativesFrom[id]
            if edges then
                for _,e in ipairs(edges) do
                    if not included[e] then included[e]=true;relevantEdges[#relevantEdges+1]=e end
                end
            end
        end
    end
    local complete,checked=0,0
    local evidenceAvailable=countProgress and snapshot.historyAvailable==true
    local indexedRepeat=countProgress and snapshot.singleIndexedRepeatGap
    local repeatMeta=countProgress and (snapshot.collapsedLogGap or indexedRepeat)
        and field(AT,"levelGuideBrowseRepeat")
    local repeatScope=field(repeatMeta,"ids")
    local function currentPaidRepeat(q)
        if field(snapshot.hiddenLogged,q)==true then return end
        -- A signed repeat can be current in a collapsed log or temporarily
        -- have no indexed row. Probe only a matched historical completion.
        local receipt=snapshot.collapsedRepeats
        if not receipt then receipt={};snapshot.collapsedRepeats=receipt end
        if receipt[q]~=nil then return receipt[q] end
        if (receipt.count or 0)>=3 then return end
        receipt.count=(receipt.count or 0)+1
        if indexedRepeat then
            local accepted=field(field(repeatMeta,"accepted"),q)
            local faction=field(accepted,"faction")
            if not (field(accepted,"owner")==snapshot.owner and field(accepted,"guid")==snapshot.guid
                and field(field(snapshot.owner,"levelGuideTurnIns"),q)==true
                and (faction=="Alliance" or faction=="Horde") and call(UnitFactionGroup,"player")==faction) then
                receipt[q]=false
                return false
            end
            local getBuild=GetBuildInfo
            local ok,version,build
            if plain(getBuild) and type(getBuild)=="function" then ok,version,build=pcall(getBuild) end
            if not (ok and plain(version) and version=="1.60.1" and plain(build)
                and (build==71346 or build=="71346")) then
                receipt[q]=false
                return false
            end
        end
        local api=C_QuestLog
        receipt[q]=call(api and api.IsOnQuest,q)==true
            and call(api and api.IsRepeatableQuest,q)==true
            and call(api and api.IsQuestFlaggedCompleted,q)==false
            and (not indexedRepeat or call(api and api.IsFailed,q)==false
                and call(api and api.IsQuestDisabledForSession,q)==false)
        return receipt[q]
    end
    local rewardRows=wantXP and (countProgress and {} or matched) or nil
    local compact=plain(compactXP) and compactXP==true and total>128
    local db=rewardRows and AT.NQTDB
    local measured=db and db.GuideMeasuredQuestXP
    local observed=db and db.GuideSameLevelObservedXP
    -- Current signed XP references do not require a historical payout in
    -- GuideMeasuredQuestXP. Retain identity/provenance from the already
    -- matched catalogue, not an invented row or another native quest scan.
    local referenceLevel
    if rewardRows and countProgress and type(field(snapshot,"current71619Titles"))=="table"
        and type(AT.EstimateLevelGuideQuestRewardForBuild)=="function" and type(GetBuildInfo)=="function" then
        local ok,version,build=pcall(GetBuildInfo)
        local level=call(AT.GetLiveLevelGuideLevel)
        if ok and plain(version) and version=="1.60.1" and plain(build)
            and (build==71619 or build=="71619") and id(level) and level<60 then referenceLevel=level end
    end
    local function currentReference(row)
        if not referenceLevel or row.source~="catalog" or field(snapshot.hiddenLogged,row.id)
            or field(snapshot.logged,row.id) then return false end
        local model=field(AT.ForeverLevelGuideQuests,row.id)
        if not model or field(model,9)~=row.title or not id(field(model,2)) or field(model,2)~=row.level then return false end
        local amount,quality=AT.EstimateLevelGuideQuestRewardForBuild(row.id,referenceLevel,row.title,model[2],71619)
        return quality=="current" and plain(amount) and type(amount)=="number"
            and amount>=0 and amount<2147483648 and amount%1==0
    end
    local recorded=rewardRows and countProgress and searchEarnedLedger(snapshot.owner,snapshot.guid)
    local paidCandidates
    -- Membership and initial unpaid state are already determined by this
    -- deliberate full-filter query. Retain a compact ID/title index, not
    -- another set of native flag calls, for subsequent visible chain steps.
    local unpaidCatalog=wantXP and evidenceAvailable and {} or nil
    if countProgress then
        -- An otherwise readable bulk packet can omit a completed quest.
        -- Check only a whole small visible primary filter, never the catalog
        -- or passive dungeon associations. Keep native bulk evidence intact.
        local focused=evidenceAvailable and snapshot.typedOpenLog==true and input~="" and offset==0
            and total>0 and total<=8 and total==primaryTotal and #found==total and call(checkVisible)==true
        if focused then
            local api=C_QuestLog
            for _,row in ipairs(found) do
                local q=row.id
                if row.source=="catalog" and not (snapshot.logged[q] or snapshot.completed[q] or snapshot.status[q]
                    or field(snapshot.hiddenLogged,q) or field(field(snapshot.owner,"levelGuideTurnIns"),q)) then
                    local flag=call(api and api.IsQuestFlaggedCompleted,q)
                    if flag~=true and call(_G.IsQuestFlaggedCompleted,q)==true then flag=true end
                    local state="unknown"
                    if flag==false then state="not_completed"
                    elseif flag==true and call(api and api.IsOnQuest,q)==false and call(api.IsRepeatableQuest,q)==false
                        and (not api.IsQuestReplayable or call(api.IsQuestReplayable,q)==false) then state="completed" end
                    if rawequal(api,C_QuestLog) and searchSnapshotValid(snapshot) then snapshot.status[q]=state end
                end
            end
        end
        -- Check only the displayed rows (or a small, focused filter) when
        -- the client cannot deliver bulk history. Never flag thousands of
        -- quests just because the search box changed.
        for _,r in ipairs(found) do
            -- Passive associations reuse the owner's existing held/paid/history
            -- evidence; they do not add per-quest native completion probes.
            local paid=searchListProgress(r.id,snapshot,not evidenceAvailable and (not zoneKey or r.zoneKey==zoneKey))=="completed"
            r.currentPaidRepeat=paid and repeatScope and field(repeatScope,r.id)==true and currentPaidRepeat(r.id) or nil
            r.completed=paid and not r.currentPaidRepeat
        end
        for index,id in ipairs(matched) do
            if checkpoint then checkpoint() end
            local row=c.byID[id]
            local state=searchListProgress(id,snapshot,not evidenceAvailable and primaryTotal<=64 and (not zoneKey or row.zoneKey==zoneKey))
            if state=="completed" and not (repeatScope and field(repeatScope,id)==true and currentPaidRepeat(id)) then
                complete=complete+1
            end
            if state~="unknown" then checked=checked+1 end
            if unpaidCatalog and state=="not_completed" and row and row.source=="catalog"
                and not field(snapshot.hiddenLogged,id) and not field(snapshot.logged,id) then
                unpaidCatalog[id]=row.title
            end
            if rewardRows then
                -- Keep only already-held, historically unpaid real matches.
                -- Copy neither the catalogue nor even the entire filter.
                if row and row.source~="internal" and (state=="ready" or state=="in_progress")
                    and snapshot.logged[id]==state and field(snapshot.completed,id)~=true
                    and field(field(snapshot.owner,"levelGuideTurnIns"),id)~=true
                    and field(recorded and recorded.byQuest,id)==nil then
                    paidCandidates=paidCandidates or {};paidCandidates[id]=true
                end
                -- Bare IDs suffice for native payouts. Keep exact title and
                -- provenance only where a recorded reference might apply or
                -- an explicit internal row must be excluded by the reducer.
                if row and (row.source=="internal" or state=="not_completed" and row.source~="archive"
                    and (measured and measured[id] or observed and observed[id] or currentReference(row))) then
                    -- Only the panel opts into column storage. The list slot
                    -- remains the exact quest ID. Store reference evidence only
                    -- after the same unpaid catalogue and provenance checks.
                    if compact and row.source=="catalog" and state=="not_completed" then
                        local columns=rewardRows.notCompletedCatalog
                        if not columns then columns={titles={},levels={}};rewardRows.notCompletedCatalog=columns end
                        rewardRows[index]=id
                        columns.titles[index],columns.levels[index]=row.title,row.level
                    else
                        rewardRows[index]={id=id,title=row.title,level=row.level,source=row.source,status=state}
                    end
                else rewardRows[index]=id end
            end
        end
    end
    return {rows=found,total=total,zones=zones,catalogCount=#c.ordered,
        completedCount=countProgress and complete or nil,
        completionComplete=total==0 or countProgress and checked==total or false,
        matchedIDs=wantXP and matched or nil,unpaidCatalog=checked==total and unpaidCatalog or nil,matchedXPRows=rewardRows,matchedEdges=relevantEdges,paidCandidates=paidCandidates,
        exactMatchID=offset==0 and bands[1][1] and bands[1][1].id or nil}
end

local ownerKey,ownerRef,turnInEvidence
local function player()
    local guid=call(UnitGUID,"player")
    if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") then return guid end
end
-- Reads only exact, typed NPC offer records for the selected quest. An
-- objective, historical Classic relationship, rounded preview lead, or turn-in
-- can never supply coordinates here. "Recorded giver" does not assert that
-- this character can accept the quest today.
do
local function coords(x,y)
    return type(x)=="number" and x>=0 and x<=1 and type(y)=="number" and y>=0 and y<=1 and (x~=0 or y~=0)
end
local function chart(map)
    if not id(map) then return end
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local kind,name=field(info,"mapType"),caption(field(info,"name"))
    local own=field(info,"mapID")
    if not name or own~=nil and own~=map then return end
    if kind==3 or kind==4 or kind==5 or kind==2 and map>=1453 and map<=1458 then
        return name
    end
end
local function raceID()
    if type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    return ok and id(race) and race or nil
end
local function allows(q,side,baseOnly,searchObjectOnly)
    local d=(AT.ForeverLevelGuideQuests or {})[q]
    local mask=caption(field(d,5))
    local tier=call(AT.GetLevelGuideTierSetQuestIdentity,q,d)
    if tier then
        local playerSide=side=="Alliance" and 1 or side=="Horde" and 2 or side
        if playerSide~=1 and playerSide~=2 then return nil end
        if playerSide~=tier[9] then return false end
    end
    local exactSide,exactMask
    if not baseOnly then exactSide,exactMask=currentFactionIdentity(build().byID[q],searchObjectOnly) end
    if exactSide then
        local playerSide=side=="Alliance" and 1 or side=="Horde" and 2 or side
        if playerSide~=1 and playerSide~=2 then return nil end
        if playerSide~=exactSide then return false end
        side,mask=playerSide,exactMask
    end
    if mask and not (mask:match("^0+$") or #mask==16 and mask:match("^[fF]+$")) then
        local race=raceID()
        if not race then return nil end
        if call(AT.QuestCatalogRaceAllows,mask,race,side)~=true then return false end
    end
    local classes=call(AT.GetLevelingGuideClassMask,q,d)
    if type(classes)=="number" and classes>0 and classes<2^53 and classes%1==0 then
        local class=call(AT.ReadLevelGuideClassIdentity)
        if not id(class) or class>53 then return nil end
        if math.floor(classes/2^(class-1))%2~=1 then return false end
    end
    return true
end
-- Tracking uses adequate authored chain evidence for display and retention only.
-- Never turn chronological evidence into a native offer or navigation rule.
function AT.GetTrackingOrderChain(anchor)
    if not id(anchor) then return end
    local c=build()
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local sequence={anchor}
    local function trackingAllows(q)
        local row,witness=c.byID[q],searchAttunementFaction[q]
        if witness and row and row.title==witness[1] and faction~=witness[2] then return false end
        return allows(q,faction)
    end
    if not side or not c.byID[anchor] or c.byID[anchor].source=="internal"
        or trackingAllows(anchor)~=true then return sequence,false end
    local seen,visiting,edges={},{},{}
    local complete=true
    local function walk(q)
        seen[q],visiting[q]=true,true
        if c.unresolved[q] then complete=false end
        local links,conditional={},{}
        for _,e in ipairs(c.byNode[q] or {}) do
            local to=e.to
            local namedReferral=to==4490 and (q==3631 or q==4487 or q==4488 or q==4489)
            if e.from==q and not namedReferral and (e.kind=="sequence" or e.kind=="hard_all" or e.kind=="hard_any")
                and (not e.optionSide or e.optionSide==0 or e.optionSide==side)
                and (not e.targetSide or e.targetSide==0 or e.targetSide==side) then
                local allowed=trackingAllows(to)
                if allowed==true then
                    if e.kind=="hard_any" then conditional[to]=true else links[to]=true end
                elseif allowed==nil then complete=false end
            end
        end
        -- OR-only prerequisites do not prove that the destination belongs
        -- to this pinned line. If another exact edge establishes continuity
        -- keep it; otherwise withhold the ambiguous continuation and closure.
        for to in pairs(conditional) do if not links[to] then complete=false end end
        local nextIDs={}
        for to in pairs(links) do nextIDs[#nextIDs+1]=to end
        table.sort(nextIDs)
        edges[q]=nextIDs
        for _,to in ipairs(nextIDs) do
            if visiting[to] then complete=false
            elseif not seen[to] then
                if #sequence>=32 then complete=false
                else sequence[#sequence+1]=to;walk(to) end
            end
        end
        visiting[q]=nil
    end
    walk(anchor)
    -- Depth-first discovery can put a shared follow-up before another
    -- outstanding branch leading into it. Keep all slot members, but put
    -- reachable predecessors first. This orders display only; it does not
    -- infer that an alternative branch is a mandatory game prerequisite.
    local incoming,ordered,emitted={},{anchor},{[anchor]=true}
    for _,q in ipairs(sequence) do incoming[q]=0 end
    for _,q in ipairs(sequence) do
        for _,to in ipairs(edges[q] or {}) do
            if incoming[to]~=nil then incoming[to]=incoming[to]+1 end
        end
    end
    local function release(q)
        for _,to in ipairs(edges[q] or {}) do
            if incoming[to]~=nil then incoming[to]=incoming[to]-1 end
        end
    end
    if incoming[anchor]>0 then complete=false end
    release(anchor)
    while #ordered<#sequence do
        local nextID
        for _,q in ipairs(sequence) do
            if not emitted[q] and incoming[q]==0 then nextID=q;break end
        end
        if not nextID then
            -- Incomplete catalog evidence cannot clear the user's slot.
            -- Preserve discovered members even if an erroneous cycle exists.
            complete=false
            for _,q in ipairs(sequence) do
                if not emitted[q] then ordered[#ordered+1]=q end
            end
            break
        end
        ordered[#ordered+1]=nextID
        emitted[nextID]=true
        release(nextID)
    end
    return ordered,complete
end

local currentContactWitness
local function nativeContactWitness(q,row,side)
    local w=(AT.ForeverObservedOfferContacts or {})[q]
    if not w or w[3]~=side or w[5]~=row.title then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    local build=plain(b) and tonumber(b)
    local locale=call(GetLocale)
    if not (ok and plain(version) and version=="1.60.1" and build and build>=w[6] and
        (build==71139 or build==71309 or build==71346) and (locale=="enUS" or locale=="enGB")) then return end
    return w
end
local function matchNativeContact(q,w,matches,checkAbsence)
    if not plain(matches) or type(matches)~="table" or #matches>2000 then return end
    local side=w[3]
    local count=#matches
    local here,absent=nil,checkAbsence and count<=128
    for _,r in ipairs(matches) do
        local quest=field(r,"questID")
        if not id(quest) then absent=false end
        if quest==q then
            local x,y=field(r,"x"),field(r,"y")
            local who=field(r,"questGiverName")
            if not (field(r,"isQuestStart")==true and field(r,"inProgress")==false and field(r,"mapID")==w[2]
                and call(AT.LevelGuideMapOfferOwnsChart,r,w[2],w[2])==true and plain(r.questGiverName)
                and (who==nil or who==w[4]) and coords(x,y) and math.abs(x-w[7])+math.abs(y-w[8])<=.004
                and plain(r.isHidden) and plain(r.isAccountCompleted) and plain(r.isOnQuest)
                and not (field(r,"isHidden") or field(r,"isAccountCompleted") or field(r,"isOnQuest"))) then return end
            if here and (math.abs(here[2]-x)+math.abs(here[3]-y)>.0001) then return end
            here={w[2],x,y,side,w[1],w[4],0}
        end
    end
    if absent and not here then
        local seen=0
        for k in pairs(matches) do
            if not id(k) or k>count then return here end
            seen=seen+1
        end
        absent=seen==count
    end
    return here,absent and here==nil or nil
end
local function completeNativeContactPacket(matches)
    if not (plain(matches) and type(matches)=="table" and #matches>0 and #matches<=128) then return end
    local seen=0
    for k,r in pairs(matches) do
        if not (id(k) and k<=#matches and id(field(r,"questID"))) then return end
        seen=seen+1
    end
    return seen==#matches
end
function AT.IsLevelGuideCapturedQuestSearchGiverMissing(q,w,chartID,matches)
    if not (id(q) and type(w)=="table" and plain(w)
        and (rawequal(w,field(AT.ForeverObservedOfferContacts,q)) or currentContactWitness and rawequal(w,currentContactWitness(q))) and w[2]==chartID
        and completeNativeContactPacket(matches)) then return end
    local seen,ownedOffer={},false
    for _,r in ipairs(matches) do
        local other=field(r,"questID")
        -- A same-ID conflict, projected chart, malformed row or duplicate is
        -- not evidence that the previous marker is absent from this sample.
        if other==q or seen[other] or field(r,"mapID")~=chartID or not coords(field(r,"x"),field(r,"y"))
            or call(AT.LevelGuideMapOfferOwnsChart,r,chartID,chartID)~=true then return end
        seen[other]=true
        if not ownedOffer then ownedOffer=call(AT.LevelingCompareOwnedStart,r,chartID,chartID)==true end
    end
    return ownedOffer
end
function AT.GetLevelGuideCapturedQuestSearchGiver(q,w,chartID,matches)
    if not (id(q) and type(w)=="table" and plain(w)
        and (rawequal(w,field(AT.ForeverObservedOfferContacts,q)) or currentContactWitness and rawequal(w,currentContactWitness(q))) and w[2]==chartID
        and completeNativeContactPacket(matches)) then return end
    local native=matchNativeContact(q,w,matches,false)
    if not native then return end
    return {map=chartID,x=native[2],y=native[3],npc=native[5],name=native[6],source="current",capturedWitness=w}
end
-- Data from Efficient Games (https://efficient.games), licensed CC BY 4.0
-- (https://creativecommons.org/licenses/by/4.0/). Adapted: only checked
-- identity and pickup-area corroboration from captured offer windows in
-- supported builds 71139/71309/71346 at the pinned source below. Coordinates
-- and names are reused from LevelGuideGivers, not imported positions.
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf
-- Observers stood near the object; this is not an exact spawn, current
-- offer, NPC, destination for Pin or route, nor evidence for availability.
local reviewedObjectStarts={
 [398]={711,1420,6071,5155,0,2509087745,1659426989},
 [585]={2076,1434,3220,2778,0,634127208,302724895},
 [586]={2076,1434,3220,2778,0,634127208,2020998673},
 [588]={2076,1434,3223,2771,0,634127208,1331454614},
 [597]={2083,1434,2722,6944,0,1165555335,1655171350},
 [642]={138492,1417,6241,3396,0,1137648483,283330517},
 [895]={3972,1413,6260,3752,0,3055184378,2763306987},
 [900]={4141,1413,5236,1166,0,89387356,1166238850},
 [901]={4141,1413,5236,1166,0,89387356,1166238850},
 [1003]={17184,1439,5128,2458,1,507217864,507252188},
 [1261]={2076,1434,3223,2768,0,634127208,175260207},
 [3844]={161505,1449,6290,6883,0,654695350,562544721},
 [4081]={164867,1418,384,4747,0,3055184378,105652869},
 [4501]={174682,1449,4359,833,0,183156948,183156948},
 [4740]={175320,1439,3721,4434,0,2044174612,2044174612},
 [5147]={176115,1441,4593,5081,0,2592464352,685056517},
 [7861]={179913,1425,7891,7900,0,1612446210,441341200},
 [7862]={179913,1425,7891,7900,0,1612446210,701696500},
 [79007]={415106,1413,4635,7386,0,917747371,1916580081},
 [92914]={577959,2652,4368,3453,0,2423689864,122710122},
 [95120]={628948,2548,7847,5397,0,549698181,804415137},
 [95254]={628948,2548,7847,5397,0,549698181,2948196041},
 [95260]={629761,2548,7227,6180,0,1825438049,1780143924},
 [95912]={707245,2548,6593,8114,0,253844742,1584390948},
 [95991]={645166,2548,6557,8070,0,549698181,1813358553},
 [96255]={652449,2482,4067,8028,0,814034534,1308571309},
 [97328]={661516,1434,3156,1290,0,959430210,154990664},
}
local function objectLabelKey(v)
    if not caption(v) then return end
    local n=0
    for i=1,#v do n=(n*131+v:byte(i))%3074457349 end
    return n
end
-- Fast membership check for an existing recorded Guide prospect. This
-- does not build the Search index, read client state, or grant map authority.
function AT.MatchLevelGuideRecordedObject(q,title,giver,side)
    local w=id(q) and reviewedObjectStarts[q]
    if w and (side==1 or side==2) and (w[5]==0 or w[5]==side)
        and objectLabelKey(title)==w[7] and field(giver,"entity")==w[1]
        and field(giver,"map")==w[2] and field(giver,"npc")==nil
        and field(giver,"x")==w[3]/10000 and field(giver,"y")==w[4]/10000
        and objectLabelKey(field(giver,"name"))==w[6] then return w[1] end
end
local function recordedObjectStart(q,row,side,owner,items,extra,authored)
    -- Current 71619 Badlands and Shady Rest object contacts. The two
    -- faction variants sharing a physical object retain their exact side;
    -- both observed Alliance hoofprint objects are checked as one site.
    if q==720 or q==739 or q==1251 or q==1252 or q==1253 or q==1268 or q==1284 then
        local specs={
            [720]={1,1418,35,{{1418,.5309,.3382,0,2868,"Crumpled Map",1}}},
            [739]={1,1418,42,{{1418,.5095,.6234,0,2875,"Battered Dwarven Skeleton",1}}},
            [1251]={2,1445,35,{{1445,.2964,.485,0,20992,"Black Shield",1}}},
            [1252]={1,1445,40,{{1445,.2979,.4817,0,21042,"Theramore Guard Badge",1}}},
            [1253]={1,1445,35,{{1445,.2964,.485,0,20992,"Black Shield",1}}},
            [1268]={2,1445,35,{{1445,.2971,.4753,0,21016,"Hoofprints",1}}},
            [1284]={1,1445,35,{{1445,.2971,.4768,0,21015,"Hoofprints",1},{1445,.2966,.4767,0,21016,"Hoofprints",1}}},
        }
        local spec=specs[q]
        local ok,version,build=pcall(GetBuildInfo)
        if not ok or not plain(version) or not plain(build) or version~="1.60.1"
            or (build~=71619 and build~="71619") or spec[1]~=side or not owner or type(AT.char)~="table" then return end
        local base=field(AT.ForeverLevelGuideQuests,q)
        if field(row,"title")~=field(base,9) or field(row,"level")~=spec[3] then return end
        if q==720 or q==739 then
            if call(AT.GetLevelGuideAdditionalExactCensusSide,q,base)~=1 then return end
        else
            local rule=call(AT.GetLevelGuideDustwallowForecast,q,base,71619)
            if not rule or rule[12]~=side then return end
        end
        local info=call(C_Map and C_Map.GetMapInfo,spec[2])
        local area=caption(field(info,"name"))
        if not area or field(info,"mapID")~=spec[2] or field(info,"mapType")~=3 then return end
        local seen={}
        for _,set in ipairs({items,extra,authored}) do
            for _,v in ipairs(set) do
                local match
                for i,expected in ipairs(spec[4]) do
                    local same=true
                    for k=1,7 do if field(v,k)~=expected[k] then same=false;break end end
                    if same then match=i;break end
                end
                if not match then return end
                seen[match]=true
            end
        end
        for i in ipairs(spec[4]) do if not seen[i] then return end end
        -- Two current samples for #1284 are at the same hoofprint site.
        -- Render one representative recorded point; retain both typed
        -- contacts above. This does not grant pin or offer authority.
        local v=spec[4][#spec[4]]
        return {quest=q,map=v[1],x=v[2],y=v[3],name=v[6],area=area,object=v[5],owner=owner,character=AT.char,side=side}
    end
    -- Same current recorded object, Loose Dirt #20985. Its location is
    -- a passive preview, never an offer available now or a route pin.
    -- 1219 current native offer was recorded at this site; the two Horde
    -- quests reuse their existing typed contacts and current role evidence.
    if q==1219 or q==1238 or q==1239 then
        local ok,version,build=pcall(GetBuildInfo)
        if not ok or not plain(version) or not plain(build) then return end
        local base=field(AT.ForeverLevelGuideQuests,q)
        local rule=call(AT.GetLevelGuideDustwallowForecast,q,base,71619)
        if version~="1.60.1" or (build~=71619 and build~="71619") or not rule or rule[12]~=side
            or not owner or type(AT.char)~="table" or field(row,"title")~=field(base,9)
            or field(row,"level")~=35 then return end
        local info=call(C_Map and C_Map.GetMapInfo,1445)
        local area=caption(field(info,"name"))
        if not area or field(info,"mapID")~=1445 or field(info,"mapType")~=3 then return end
        local found
        for _,set in ipairs({items,extra,authored}) do
            for _,v in ipairs(set) do
                if field(v,1)~=1445 or field(v,2)~=0.5543 or field(v,3)~=0.2607 or field(v,4)~=0
                    or field(v,5)~=20985 or field(v,6)~="Loose Dirt" or field(v,7)~=1 then return end
                found=true
            end
        end
        if found then return {quest=q,map=1445,x=0.5543,y=0.2607,name="Loose Dirt",area=area,object=20985,owner=owner,character=AT.char,side=side} end
        return
    end
    local w=reviewedObjectStarts[q]
    if not (w and owner and type(AT.char)=="table" and (w[5]==0 or w[5]==side)
        and objectLabelKey(field(row,"title"))==w[7]) then return end
    if call(GetLocale)~="enUS" or type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    b=plain(b) and tonumber(b)
    if not (ok and plain(version) and version=="1.60.1"
        and (b==71139 or b==71309 or b==71346)) then return end
    local map=w[2]
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local area=caption(field(info,"name"))
    if not (area and field(info,"mapID")==map and field(info,"mapType")==3) then return end
    local found
    for _,src in ipairs({items,extra,authored}) do
        for _,r in ipairs(src) do
            local kind,id,mapID,x,y,mask,name=field(r,7),field(r,5),field(r,1),field(r,2),field(r,3),field(r,4),field(r,6)
            -- An alternate or changed tuple needs new review, not a
            -- computed point or arbitrarily chosen historical location.
            if kind~=1 or id~=w[1] or mapID~=map or mask~=w[5] or not coords(x,y)
                or x~=w[3]/10000 or y~=w[4]/10000 or objectLabelKey(name)~=w[6] then return end
            found={quest=q,map=map,x=x,y=y,name=name,area=area,object=id,owner=owner,character=AT.char,side=side}
        end
    end
    return found
end
-- Data from Efficient Games (https://efficient.games), licensed CC BY 4.0
-- (https://creativecommons.org/licenses/by/4.0/). Adapted: exact IDs,
-- matching observed offers and native Accept-window speakers corroborate
-- the existing typed NQT location; no raw point or game text is imported.
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf
-- A historical NPC offer does not prove this character's current
-- eligibility, how an item is used, an exact spawn, or a pin destination.
local reviewedNpcItemConflicts={
 [8]={7628,6784,1420,3822,5678,2,2,2250673776,3041461800},
 [32]={8594,7724,1446,5025,2746,0,0,973561360,916993969},
 [36]={2832,238,1436,5991,1943,1,1,2614876873,2140714381},
 [54]={745,197,1429,4886,4169,1,1,845913316,2125169736},
 [61]={957,253,1429,4329,6590,1,1,1182601274,1060488103},
 [81]={8685,7801,1425,2667,4847,0,0,168585573,1113796753},
 [106]={1208,251,1429,4311,8959,1,1,1685152493,441447565},
 [107]={1252,248,1429,3491,8395,1,1,2084018255,1753957937},
 [113]={8594,5594,1446,5096,2699,0,0,2083622163,1892883477},
 [144]={1408,234,1436,5626,4762,1,1,767933192,2767647479},
 [149]={1453,265,1431,7575,4543,1,1,1893449367,705145584},
 [154]={1518,302,1431,8188,5937,1,1,2720442215,1031440731},
 [157]={1596,265,1431,7575,4543,1,1,1893449367,2240467589},
 [160]={1637,289,1431,2810,3149,1,1,679570614,2677003876},
 [161]={2563,1093,1432,4601,1360,1,1,786571232,834508603},
 [164]={1922,633,1431,7532,4860,1,1,703864864,134416535},
 [240]={2250,272,1431,7382,4359,1,1,1024478061,2241355954},
 [251]={1637,263,1431,7187,4653,1,1,2054963556,2786520219},
 [252]={1656,268,1431,7256,4764,1,1,2970512246,862389776},
 [262]={2161,311,1431,775,3425,1,1,750443899,1363305358},
 [265]={2161,265,1431,7575,4543,1,1,1893449367,593012992},
 [266]={2161,267,1431,7258,4690,1,1,2993286075,2669175511},
 [268]={2560,288,1431,1817,5652,1,1,2674486623,617065614},
 [269]={2560,311,1431,775,3425,1,1,750443899,1843883689},
 [393]={8687,1646,1453,5761,4782,1,1,712670623,2077228919},
 [405]={3017,1499,1420,6117,5087,2,2,897510854,203404017},
 [407]={3035,1518,1420,5952,5233,2,2,3039330484,408206381},
 [430]={3165,1937,1421,4290,4093,2,2,1412909126,308525181},
 [445]={3238,1518,1420,5952,5233,2,2,3039330484,2124756994},
 [449]={3252,1950,1421,5355,1346,2,2,1305561471,2439568145},
 [481]={3353,2121,1421,4398,4101,2,2,2517418425,3072986841},
 [492]={3460,1518,1420,5952,5226,2,2,3039330484,480824459},
 [607]={3922,2502,1434,2690,7365,0,0,2888989401,1527450731},
 [674]={4526,2706,1417,7469,3647,2,2,932135194,238908124},
 [763]={4783,2981,1412,4397,7676,2,2,1204554749,2101704643},
 [831]={4883,3139,1411,5203,4345,2,2,2839341,1142045440},
 [840]={4992,3336,1411,5079,4365,2,2,597543406,109156024},
 [853]={5027,3390,1413,5147,3015,2,2,2229581414,2920157624},
 [974]={12472,10302,1449,3088,5060,0,0,371233874,1216388689},
 [1188]={5862,4706,1441,8032,7620,0,0,1436648156,2258817912},
 [1189]={5865,4708,1446,5101,2722,0,0,1728988002,2258817912},
 [1321]={5919,4926,1445,3636,3180,2,2,170577823,1332975225},
 [1359]={10283,1937,1421,4292,4088,2,2,1412909126,1537639606},
 [1429]={6193,1443,1435,4787,5501,2,2,2851903053,1129815300},
 [1656]={7626,6775,1412,3921,8130,2,2,2903521969,1532688931},
 [2159]={7627,6780,1438,6116,4754,1,1,680180225,2401475833},
 [2161]={7629,6786,1411,5201,6826,2,2,192938617,2057072634},
 [2606]={8603,7564,1446,5177,2863,0,0,979501970,1563630650},
 [2661]={8528,7583,1446,5110,2694,0,0,2964300002,615713052},
 [2874]={9245,7881,1446,6704,2398,0,0,2181905562,2240422744},
 [2932]={15002,2497,1434,3213,2778,2,2,1668201496,386231333},
 [2950]={9362,3412,1454,7583,2527,2,2,177269565,1287907494},
 [3097]={9569,1569,1420,3090,6623,2,2,1833937916,1334880173},
 [3123]={9618,8115,1444,7442,4346,2,2,195509254,252700471},
 [3124]={9619,8115,1444,7448,4338,2,2,195509254,802060342},
 [3161]={9978,7771,1446,5274,4589,0,0,2197797323,2750470073},
 [3369]={10649,8418,1413,4818,3285,0,0,1643662042,3059137647},
 [3446]={10466,7771,1446,5275,4595,0,0,2197797323,1010584804},
 [3528]={10465,8579,1446,6695,2240,0,0,518562027,34608657},
 [3568]={10695,8390,1458,4855,7126,2,2,1612114592,2847094353},
 [3883]={11132,9271,1449,4391,737,0,0,340396707,2135678205},
 [3905]={11125,9296,1429,5073,3944,1,1,1669765806,2700406126},
 [3908]={11133,8737,1449,4467,829,0,0,2510417672,562544721},
 [4024]={11231,9459,1428,9506,3166,0,0,2452808084,1537508441},
 [4146]={11319,8496,1413,6246,3871,0,0,108973719,2905893169},
 [4292]={11568,9619,1449,7156,7609,0,0,1627869777,2105227392},
 [4491]={11804,9999,1449,5189,4994,0,0,2865742948,2547498900},
 [4492]={15722,9997,1449,4367,834,0,0,2601859063,1112319398},
 [4505]={12566,9996,1448,3424,5228,2,2,601385241,180579527},
 [4506]={12565,9996,1448,3424,5242,2,2,601385241,56974847},
 [4507]={11833,5594,1446,5096,2699,0,0,2083622163,112886049},
 [4581]={12060,3845,1440,3470,4893,1,1,1007771341,1236492206},
 [5151]={12942,10941,1441,2141,3256,2,2,1593183939,1299627446},
 [5158]={12907,10922,1448,5124,8229,0,0,2259973691,931680737},
 [5159]={12906,5901,1413,6579,4378,0,0,2073972500,2556448615},
 [5361]={13507,10537,1441,4569,5091,2,2,953442838,575911101},
 [5441]={16114,11378,1411,4463,6866,2,2,86593442,1632072709},
 [6029]={15788,10431,1452,6131,3893,0,0,1391104120,1464258568},
 [6030]={15790,10431,1452,6131,3893,0,0,1391104120,378792499},
 [6062]={15917,3171,1411,5192,4351,2,2,334044730,1288330847},
 [6082]={15920,3171,1411,5192,4351,2,2,334044730,1288330847},
 [6083]={15919,3171,1411,5192,4351,2,2,334044730,1288330847},
 [6323]={16209,2226,1421,4560,4260,2,2,2619456102,1755003816},
 [7003]={18904,14637,1444,4485,4338,0,0,3015524030,1935600653},
 [7029]={17693,11823,1443,2322,7019,2,2,1201738713,508874728},
 [7843]={19036,14738,1425,7929,7915,2,2,927890316,1046656466},
 [91772]={247970,248415,1429,5120,4092,1,1,1624537983,2363592564},
 [91775]={279935,240,1429,4216,6602,1,1,1904081237,1504081795},
 [92009]={250725,228216,1452,6131,3696,0,0,177030099,795404310},
 [92020]={275903,9271,1449,4391,737,0,0,340396707,2231558261},
 [92434]={279469,2410,1424,6151,2088,2,2,2816427384,1673412027},
 [92742]={254545,253092,1436,5247,5304,1,1,917381109,2549345348},
 [92752]={254553,11026,1453,6190,3084,1,1,118975843,2898334289},
 [92753]={254553,253092,1436,5251,5311,1,1,917381109,1384107937},
 [92959]={248975,248366,2482,5366,8431,0,0,2451376308,2156915985},
 [93747]={269944,256222,2482,7331,8185,0,0,1133018521,2799087678},
 [94618]={267178,258317,2548,5487,7312,1,1,1799500833,759917432},
 [94843]={266161,256438,2548,4113,6294,1,1,1906502684,1795988423},
 [94887]={267256,257558,2548,6658,8100,1,1,150823978,965579039},
 [94907]={268646,257591,2548,6672,8108,1,1,1871985124,623750059},
 [94928]={267263,259352,2548,5956,6397,1,1,2540618631,777328758},
 [94999]={267244,259050,2548,4343,8241,1,1,1333648884,2962412281},
 [95066]={274981,259352,2548,5956,6397,1,1,2540618631,1923321040},
 [95147]={263931,260026,2548,2361,6778,1,1,46663201,1073858429},
 [95148]={268421,259353,2548,3956,7471,1,1,88543847,613935301},
 [95165]={268505,259961,2548,7943,5276,0,0,2900631906,2269058210},
 [95267]={268647,260231,2548,7990,5251,0,0,2310946449,2926842196},
 [95293]={268824,255897,2548,7707,5297,0,0,425061173,825968394},
 [95379]={274414,263757,2482,4927,7727,0,0,613435657,2710060102},
 [95805]={277199,2982,1412,4251,9009,2,2,2802567777,149514330},
 [95983]={271777,263316,2548,6160,5874,0,0,1022455896,195333792},
 [95986]={271779,259352,2548,5956,6397,1,1,2540618631,2327252541},
 [95988]={276101,255894,2548,7877,5411,0,0,2531872104,2150029407},
 [96018]={271882,253471,2652,3496,4657,0,0,922364507,2183453158},
 [96084]={281229,262031,2548,6178,8318,1,1,956883103,1149286739},
 [96241]={273015,264074,1412,3254,2072,0,0,1059672059,671245969},
 [96435]={273296,263757,2482,4927,7727,0,0,613435657,1650263062},
 [96659]={275019,2981,1412,4397,7676,2,2,1204554749,885150178},
 [96796]={272977,256222,2482,7331,8185,0,0,1133018521,730702676},
 [96984]={277507,269127,1421,6864,4516,0,0,108326646,2752163058},
 [97891]={279020,7683,1458,5815,5504,2,2,1478405857,2897163087},
 [98209]={279924,270844,1437,796,5590,1,1,716015222,148770619},
 [98477]={281371,272633,1412,3343,2256,0,0,344510644,1620367146},
 [98545]={282065,267008,1420,2203,4480,0,0,1996739149,2117065316},
 [98575]={282346,3143,1411,4208,6838,2,2,2005368425,780499125},
 [99134]={286176,1515,1420,6063,5183,2,2,653491027,1200462842},
}
-- Read-only NPC offers and approximate interaction areas. Adapted from
-- Efficient Games EG Live Link, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/36695d3301cdd49d4787ae2cca20547ae95e7a7e/data/wowf/1.60.1.71542
-- quests.enUS.json joined by ID and title to npcs.json offers, never takes.
-- An associated startItemId alone does not establish how to start the quest.
local dungeonOffers={
 -- title, minimum, area, dungeon, associated item, actor, name, chart, sample X/Y
 [4771]={"Dawn's Gambit",57,2057,"Scholomance",12368,11035,"Betina Bigglezink",1423,7164,5011},
 [5466]={"The Lich, Ras Frostwhisper",57,2057,"Scholomance",13752,11286,"Magistrate Marduke",1422,7045,7409},
 [5263]={"Above and Beyond",55,2017,"Stratholme",nil,11039,"Duke Nicholas Zverenhoff",1423,7161,5015},
 [5282]={"The Restless Souls",55,2017,"Stratholme",13289,11140,"Egan",1423,1141,2657},
 [5463]={"Menethil's Gift",57,2017,"Stratholme",13585,11036,"Leonid Barthalomew the Revered",1423,7186,4834},
}
local function dungeonRecordedOffer(q,priorPreview)
    local w=id(q) and dungeonOffers[q]
    if not w or call(GetLocale)~="enUS" or type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    local build=plain(b) and tonumber(b)
    if not (ok and plain(version) and version=="1.60.1"
        and ((not priorPreview and build==71542) or priorPreview and build==71619)) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local links=call(AT.ForeverDungeonsForQuest,q)
    local f=call(UnitFactionGroup,"player")
    local side=f=="Alliance" and 1 or f=="Horde" and 2
    local owner=player()
    if not (owner and type(AT.char)=="table" and side and field(d,9)==w[1] and field(d,1)==w[2]
        and field(d,2)==60 and field(d,3)==w[3] and field(d,4)==81 and field(d,5)=="ffffffffffffffff"
        and field(links,1)==w[4] and #links==1 and allows(q,side)==true) then return end
    local function absent(set,key)
        return plain(set) and type(set)=="table" and plain(set[key]) and set[key]==nil
    end
    local db=AT.NQTDB
    if not (absent(AT.LevelGuideQuestGivers,q) and absent(AT.LevelGuideMoreOffers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q) and absent(AT.LevelGuideWorldStartAreas,q)) then return end
    if w[5] then
        local item=field(AT.LevelGuideItemStarts,q)
        local places=field(item,2)
        if not (field(item,1)==w[5] and absent(item,3) and type(places)=="table" and next(places)==nil
            and absent(AT.LiveOnlyItemStarterWitnesses,w[5])) then return end
    elseif not absent(AT.LevelGuideItemStarts,q) then return end
    local offer={quest=q,title=w[1],actor=w[6],name=w[7],item=w[5],owner=owner,character=AT.char,side=side,
        recordedDungeon=true,sourceBuild=71542,priorPreview=priorPreview==true or nil}
    local map=w[8]
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local area=caption(field(info,"name"))
    if area and field(info,"mapID")==map and field(info,"parentMapID")==1415 and field(info,"mapType")==3 then
        offer.area,offer.map,offer.x,offer.y=area,map,w[9]/10000,w[10]/10000
    end
    return offer
end
function AT.GetDungeonRecordedOffer(q)
    return dungeonRecordedOffer(q,false)
end
-- Prior-build known dossier location, only for the explicit read-only
-- Dungeon Browse map on 71619. The original planner/search gates above
-- cannot consume it. It is not current offer or route evidence.
function AT.GetDungeonDossierPriorRecordedOffer(q)
    return dungeonRecordedOffer(q,true)
end
local function previewDungeonOffer(q,row,data)
    local offer=AT.GetDungeonRecordedOffer(q)
    if offer and offer.owner==data.owner and offer.title==field(row,"title") then
        if offer.item then data.itemRoleUnknown=true end
        if offer.map then data.npcOfferPreview=offer end
    end
end
local function recordedNpcDespiteItem(q,row,side,owner,db,camp,item)
    local w=reviewedNpcItemConflicts[q]
    local locations=field(item,2)
    if not (w and owner and type(AT.char)=="table" and (w[7]==0 or w[7]==side)
        and field(item,1)==w[1] and plain(item[3]) and item[3]==nil
        and type(locations)=="table" and next(locations)==nil
        and objectLabelKey(field(row,"title"))==w[9]) then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local c=field(db,"QuestSearchTradeCampEvidence")
    if not (absent(field(db,"ItemStarterWitnesses"),q) and absent(AT.LiveOnlyItemStarterWitnesses,w[1])
        and absent(AT.LevelGuideWorldStartAreas,q)
        and (absent(c,q) or type(camp)=="table" and absent(camp,2))) then return end
    if call(GetLocale)~="enUS" or type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    b=plain(b) and tonumber(b)
    if not (ok and plain(version) and version=="1.60.1"
        and (b==71139 or b==71309 or b==71346)) then return end
    local map=w[3]
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local area,kind=caption(field(info,"name")),field(info,"mapType")
    if not (area and field(info,"mapID")==map and (kind==3 or kind==2 and map>=1453 and map<=1458)) then return end
    local found
    for _,set in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false,db.Starts or false}) do
        if not plain(set) or type(set)~="table" then return end
        local src=set[q]
        if not plain(src) or src~=nil and type(src)~="table" then return end
        for _,r in ipairs(src or {}) do
            local kind,id,chartID,x,y,mask,name=field(r,7),field(r,5),field(r,1),field(r,2),field(r,3),field(r,4),field(r,6)
            if type(r)~="table" or not plain(r[7]) or kind~=0 and kind~=nil or id~=w[2] or chartID~=map or mask~=w[6]
                or not coords(x,y) or x~=w[4]/10000 or y~=w[5]/10000 or objectLabelKey(name)~=w[8] then return end
            found={quest=q,map=map,x=x,y=y,name=name,area=area,actor=id,item=w[1],owner=owner,character=AT.char,side=side}
        end
    end
    return found
end
-- Passive historical search contacts only. Adapted from the Efficient Games
-- EG Live Link NPC offers + interaction locations, CC BY 4.0:
-- https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/4b50025901f5978b3316423de0987830645e38ad/data/wowf
-- Separate build captures identify the exact quest, actor, faction and chart.
-- The displayed sample is within a tight recorded cluster. It is neither
-- the NPC's exact location nor evidence of a current offer.
local recordedMissingSearchContacts={
 [219]={1,349,1433,2322,1277,"Corporal Keeshan","Missing In Action",71309,19,25,44,0},
 [275]={1,1244,1437,5620,4049,"Rethiel the Greenwarden","Blisters on the Land",71309,20,26,11,0},
 [276]={1,1244,1437,5625,4037,"Rethiel the Greenwarden","Tramping Paws",71139,20,21,11,0},
 [277]={1,1244,1437,5620,4049,"Rethiel the Greenwarden","Fire Taboo",71309,20,23,11,0},
 [281]={1,1242,1437,836,5853,"Karl Boran","Reclaiming Goods",71309,20,25,11,0},
 [299]={1,1077,1437,3878,5239,"Prospector Whelgar","Uncovering the Past",71309,22,27,11,0},
 [471]={1,2094,1437,852,5581,"James Halloran","Apprentice's Duties",71139,18,26,11,0},
 [948]={1,3583,1439,3737,4368,"Barithras Moonshade","Onu",71139,12,17,148,0},
 [98072]={1,2094,1437,855,5574,"James Halloran","Crocs of the Sky",71309,19,27,11,0},
 [98245]={1,270637,1437,4933,4205,"Howin Kindfeather","Razormaw Needling",71309,21,29,11,0},
 [98246]={1,270637,1437,4933,4205,"Howin Kindfeather","Trying Times",71309,21,29,11,0},
 [98283]={1,1244,1437,5620,4049,"Rethiel the Greenwarden","Carnage",71309,22,30,11,1},
}
local function recordedMissingSearchContact(q,row,side,owner,db,noCurrentOffer)
    local r=recordedMissingSearchContacts[q]
    if not (noCurrentOffer and r and r[1]==side and r[7]==row.title and owner and type(AT.char)=="table"
        and call(GetLocale)=="enUS" and type(GetBuildInfo)=="function") then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    if not (field(d,1)==r[9] and field(d,2)==r[10] and field(d,3)==r[11] and field(d,4)==r[12]
        and field(d,9)==r[7]) then return end
    local ok,version,b=pcall(GetBuildInfo)
    b=plain(b) and tonumber(b)
    if not (ok and plain(version) and version=="1.60.1" and (b==71139 or b==71309 or b==71346) and b>=r[8]) then return end
    for _,set in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false,db.Starts or false}) do
        if not plain(set) or type(set)~="table" or not plain(set[q]) or set[q]~=nil then return end
    end
    local w=field(AT.ForeverObservedOfferContacts,q)
    if not (field(w,1)==r[2] and field(w,2)==r[3] and field(w,3)==side and field(w,4)==r[6]
        and field(w,5)==r[7] and id(field(w,6)) and b>=w[6] and coords(field(w,7),field(w,8))
        and math.abs(w[7]-r[4]/10000)+math.abs(w[8]-r[5]/10000)<=.004) then return end
    local info=call(C_Map and C_Map.GetMapInfo,r[3])
    local area,kind=caption(field(info,"name")),field(info,"mapType")
    if not (area and field(info,"mapID")==r[3] and (kind==3 or kind==2 and r[3]>=1453 and r[3]<=1458)) then return end
    return {quest=q,side=side,actor=r[2],map=r[3],x=r[4]/10000,y=r[5]/10000,name=r[6],area=area,owner=owner,character=AT.char}
end
-- Exact Forever object interactions, not a claim about a character's
-- current offer. The listed item is supplied by the object at acceptance.
-- Data from Efficient Games (CC BY 4.0), two captured 1.60.1.71037 offers:
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/1339ce5600bbc2b12e8f1081e584f548f62fa57f/data/wowf/1.60.1.71037/npcs.json
local suppliedShoreObjects={
    [4723]={"Beached Sea Creature",12242,175233,4183,3173,1238593897},
    [4727]={"Beached Sea Turtle",12289,176196,5314,1818,2232930270},
}
local function isSuppliedShoreObject(q,row,data,side,db,item)
    local w=suppliedShoreObjects[q]
    if not (w and data.owner and type(AT.char)=="table" and side==1
        and data.previewMap==1439 and field(row,"title")==w[1] and field(item,1)==w[2]) then return end
    local function absent(t,k,allowEmpty)
        if not plain(t) or type(t)~="table" then return end
        local v=rawget(t,k)
        return plain(v) and (v==nil or allowEmpty and type(v)=="table" and next(v)==nil)
    end
    local sources=field(item,2)
    if not (type(sources)=="table" and next(sources)==nil and absent(item,3)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(field(db,"ItemStarterWitnesses"),q) and absent(AT.LiveOnlyItemStarterWitnesses,w[2])
        and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(AT.LevelGuideQuestGivers,q,true) and absent(field(db,"Starts"),q,true)) then return end
    local offers=field(AT.LevelGuideMoreOffers,q)
    if not (type(offers)=="table" and next(offers)==1 and next(offers,1)==nil) then return end
    local r=field(offers,1)
    return field(r,1)==1439 and field(r,2)==w[4]/10000 and field(r,3)==w[5]/10000
        and field(r,4)==0 and field(r,5)==w[3] and objectLabelKey(field(r,6))==w[6] and field(r,7)==1
end

-- Current exact historical NPC contacts from Efficient Games (CC BY 4.0).
-- 36695d3301cdd49d4787ae2cca20547ae95e7a7e, 1.60.1.71542 npcs.json
-- blob d8a0472c28a469b7e4714540a59c8bb4e968f1a6 and matching quests.enUS.json
-- blob a71a35bfdab00ee924c8b78cd7f382c7c4e01723. Each currently observed
-- actor offered this exact quest; positions are approximate interaction
-- samples. No unlock, offer now, route or exact NPC coordinate is implied.
-- Latest verified current offer addition (NPC source f23f32e01ab78e68d8743bde7eab28bfe0e661de).
local currentRecordedOffers={
    [7165]={"Earned Reverence",13840,"Warmaster Laggrond",2,1416,6228,5907,0,51,60,2597,"ffffffffffffffff",0},
    [54]={"Report to Goldshire",197,"Marshal McBride",1,1429,4882,4166,0,1,5,9,"ffffffffffffffff",745},
    [91775]={"Book Return",240,"Marshal Dughan",1,1429,4217,6589,0,1,6,12,"ffffffffffffffff",279935},
    [157]={"Deliver the Thread",265,"Madame Eva",1,1431,7570,4533,0,20,24,10,"ffffffffffffffff",1596},
    [154]={"Return the Comb",302,"Blind Mary",1,1431,8192,5906,0,20,24,10,"ffffffffffffffff",1518},
    [1052]={"Down the Scarlet Path",1182,"Brother Anton",1,1443,6647,779,1,34,40,405,"ffffffffffffffff",5539},
    [97171]={"Your First Horse",1460,"Unger Statforth",1,1437,861,5443,0,40,40,11,"0000000000000001",0},
    [499]={"Elixir of Suffering",2216,"Apothecary Lydon",2,1424,6148,1918,0,19,22,267,"ffffffffffffffff",3495},
    [95315]={"The Riverglades Report",2700,"Captain Nials",1,1417,4589,4759,0,36,38,45,"55155555b1354c4d",275994},
    [97170]={"Learning to Ride",4732,"Randal Hunter",1,1429,8430,6489,0,40,40,12,"0000000000000001",0},
    [3790]={"Assisting Arch Druid Staghelm",5111,"Innkeeper Firebrew",1,1455,1878,5155,0,47,50,1537,"ffffffffffffffff",0},
    [93226]={"Buying Friendship: Magram",5396,"Captain Pentigast",1,1443,6666,1106,1,30,45,405,"ffffffffffffffff",257685},
    [93227]={"Buying Friendship: Gelkis",5396,"Captain Pentigast",1,1443,6666,1106,1,30,45,405,"ffffffffffffffff",257685},
    [1456]={"The Karnitol Shipwreck",5638,"Kreldig Ungor",1,1443,6622,979,1,30,39,405,"ffffffffffffffff",0},
    [1459]={"Reagents for Reclaimers Inc.",5638,"Kreldig Ungor",1,1443,6622,979,1,30,35,405,"ffffffffffffffff",0},
    [3568]={"Seeping Corruption",8390,"Chemist Cuely",2,1458,4834,7136,0,45,52,1497,"ffffffffffffffff",10695},
    [3905]={"Grape Manifest",9296,"Milly Osworth",1,1429,5071,3944,0,2,4,9,"ffffffffffffffff",11125},
    [4883]={"Guarding Secrets",10306,"Trull Failbane",2,1448,3472,5282,1,52,59,618,"ffffffffffffffff",12558},
    [5342]={"The Last Barov",11022,"Alexi Barov",2,1420,8298,7157,0,52,60,28,"ffffffffffffffff",0},
    [5235]={"Target: Gahrron's Withering",11055,"Shadow Priestess Vandis",2,1420,8299,7184,0,50,58,28,"ffffffffffffffff",13189},
    [5901]={"A Plague Upon Thee",11615,"Mickey Levine",2,1420,8320,7235,0,48,55,85,"ffffffffffffffff",15042},
    [6622]={"Triage",12920,"Doctor Gregory Victor",2,1417,7337,3696,0,35,45,0,"ffffffffffffffff",16991},
    [7164]={"Honored Amongst the Clan",13840,"Warmaster Laggrond",2,1416,6232,5899,0,51,60,2597,"ffffffffffffffff",0},
    [7813]={"A Donation of Wool",14729,"Ralston Farnsley",2,1458,7168,2905,0,12,60,1497,"ffffffffffffffff",0},
    [7814]={"A Donation of Silk",14729,"Ralston Farnsley",2,1458,7168,2905,0,26,60,1497,"ffffffffffffffff",0},
    [8430]={"Battle of Warsong Gulch",15350,"Horde Warbringer",2,1454,8051,3063,1,60,60,3277,"ffffffffffffffff",0},
    [8439]={"Conquering Arathi Basin",15350,"Horde Warbringer",2,1454,8051,3063,1,60,60,3358,"ffffffffffffffff",0},
    [98893]={"Conflict at Darkspear Islands",15350,"Horde Warbringer",2,1454,8051,3063,1,60,60,16606,"ffffffffffffffff",0},
    [8960]={"Bodley's Unfortunate Fate",230317,"Mokvar",2,1454,3502,3811,1,58,60,25,"ffffffffffffffff",0},
    [8929]={"In Search of Anthion",230319,"Deliana",1,1455,4343,5265,0,58,60,139,"55155555b1354c4d",22115},
    [84163]={"Just Compensation",230319,"Deliana",1,1455,4343,5265,0,58,60,1537,"55155555b1354c4d",0},
    [91568]={"Long Walks on the Beach",247473,"Izvi Gildfizz",2,1447,2246,5183,1,45,51,16,"aa2aaaaa4e0ab3b2",246683},
    [91772]={"Shhh! We're Hunting Kobolds",248415,"Tordrin Sternblade",1,1429,5122,4075,0,1,4,9,"ffffffffffffffff",247970},
    [91902]={"A Sealed Crate",256390,"Marcy Baker",1,1433,980,7112,0,0,60,0,"ffffffffffffffff",0},
    [91907]={"A Sealed Crate",256390,"Marcy Baker",1,1433,980,7112,0,0,60,0,"ffffffffffffffff",0},
}
-- Current 71619 offer observations, Efficient Games CC BY 4.0.
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/ae3e0bd6a490924fc550dc2e6e4ec3224945d630/data/wowf/1.60.1.71619
-- npcs.json blob ea5660e70470adca33decb1d10edf44bff0d00d0,
-- SHA256 f9cded4ce52c9f3ea063eb9fb97635bd1f3e0d73414054b60086f6cc87c8f26a.
-- Exact quest metadata from quests.enUS.json b568b4e5dc087055aeacd01fd5c19446f303ce61;
-- all listed quest identities also exist in current native QuestV2.
-- Approximate interaction positions, not spawn coordinates or proof of current availability.
local currentRecordedOffers71619={
    [84203]={"Saving the Best for Last",230317,"Mokvar",2,1454,3506,3805,1,58,60,1637,"aa2aaaaa4e0ab3b2",0,81,2,1.0,true},
    -- Current 71619 NPC interaction previews only. Separate from native offer witnesses.
    [3636]={"Bring the Light",1284,"Archbishop Benedictus",1,1453,5024,4557,0,39,42,722,"ffffffffffffffff",0,81,6,2.375,true},
    [298]={"Excavation Progress Report",1344,"Prospector Ironband",1,1432,6579,6553,0,10,15,38,"ffffffffffffffff",0,0,2,1.0,true},
    [704]={"Agmond's Fate",1344,"Prospector Ironband",1,1432,6579,6553,0,30,38,1517,"ffffffffffffffff",0,81,5,1.75,true},
    [738]={"Find Agmond",1344,"Prospector Ironband",1,1432,6579,6553,0,30,38,3,"ffffffffffffffff",0,0,3,1.0,true},
    [2398]={"The Lost Dwarves",1356,"Prospector Stormpike",1,1455,7449,1159,0,35,40,1517,"ffffffffffffffff",0,81,1,1.75,true},
    [17]={"Uldaman Reagent Run",1470,"Ghak Healtouch",1,1432,3707,4925,0,38,42,1517,"ffffffffffffffff",0,81,5,1.75,true},
    [2500]={"Badlands Reagent Run",1470,"Ghak Healtouch",1,1432,3707,4925,0,36,39,38,"ffffffffffffffff",0,0,5,1.0,true},
    [706]={"Fiery Blaze Enchantments",2860,"Sigrun Ironhew",1,1418,5376,4346,0,40,45,3,"ffffffffffffffff",0,1,5,1.0,true},
    [718]={"Mirages",2860,"Sigrun Ironhew",1,1418,5376,4346,0,35,38,3,"ffffffffffffffff",0,0,4,1.0,true},
    [733]={"Scrounging",2860,"Sigrun Ironhew",1,1418,5376,4346,0,35,40,3,"ffffffffffffffff",0,0,5,1.0,true},
    [722]={"Amulet of Secrets",2909,"Hammertoe Grez",1,1418,3794,1072,0,35,40,1517,"ffffffffffffffff",0,81,5,1.75,true},
    [719]={"A Dwarf and His Tools",2910,"Prospector Ryedol",1,1418,5342,4353,0,35,35,3,"ffffffffffffffff",0,0,5,1.0,true},
    [721]={"A Sign of Hope",2910,"Prospector Ryedol",1,1418,5342,4353,0,35,35,1517,"ffffffffffffffff",0,81,5,1.75,true},
    [2861]={"Tabetha's Task",5497,"Jennea Cannon",1,1453,4963,8612,0,40,46,1176,"ffffffffffffffff",0,81,1,1.0,true},
    [2338]={"Translating the Journal",6868,"Jarkal Mossmeld",2,1418,258,4614,0,37,42,1517,"ffffffffffffffff",0,81,1,1.0,true},
    [97617]={"Safety Checks",269577,"Dorgaron",1,1418,5454,1280,0,35,40,3,"55155555b1354c4d",0,0,5,1.0,true},
    [1053]={"In the Name of the Light",3980,"Raleigh the Devout",1,1424,5144,5845,0,34,40,796,"ffffffffffffffff",0,81,7,3.25},
    [1204]={"Mudrock Soup and Bugs",4794,"Morgan Stern",1,1445,6634,4544,1,33,38,15,"ffffffffffffffff",0,0,5,1.0},
    [1220]={"Captain Vimes",4947,"Theramore Lieutenant",1,1445,6505,4707,1,30,35,15,"ffffffffffffffff",0,0,5,1.0,true},
    [1258]={"... and Bugs",4794,"Morgan Stern",1,1445,6634,4544,1,33,40,15,"ffffffffffffffff",0,0,5,1.0},
    [1259]={"Lieutenant Paval Reethe",4944,"Captain Garran Vimes",1,1445,6821,4857,1,30,40,15,"ffffffffffffffff",0,0,1,1.0},
    [1285]={"Daelin's Men",4948,"Adjutant Tesoran",1,1445,6804,4816,1,30,38,15,"ffffffffffffffff",0,0,1,1.0},
    [1286]={"The Deserters",4944,"Captain Garran Vimes",1,1445,6821,4857,1,30,38,15,"ffffffffffffffff",0,0,5,1.0},
    [1287]={"The Deserters",5089,"Balos Jacken",1,1445,3612,5429,1,30,38,15,"ffffffffffffffff",0,0,5,1.0},
    [1319]={"The Black Shield",4944,"Captain Garran Vimes",1,1445,6821,4857,1,30,35,15,"ffffffffffffffff",0,0,1,1.0,true},
    [1320]={"The Black Shield",4941,"Caz Twosprocket",1,1445,6476,5038,1,30,35,15,"ffffffffffffffff",0,0,3,1.0},
    [7070]={"Shadowshard Fragments",4967,"Archmage Tervosh",1,1445,6639,4928,1,39,42,2100,"ffffffffffffffff",0,81,5,1.95},
    [96126]={"An Ogre's Captive",259057,"Dunston Willis",1,2548,6872,1254,0,38,44,16591,"55155555b1354c4d",0,0,5,1.0},
    [96770]={"The Witch Doctor's Head",20735,"Archmage Lan'dalock",1,1416,1538,7391,0,39,46,1176,"55155555b1354c4d",0,81,6,2.0},
    [96773]={"The Coldbringer's Eye",20735,"Archmage Lan'dalock",1,1416,1538,7391,0,34,41,722,"55155555b1354c4d",0,81,6,2.1},
    [98233]={"Sword in the Slime",271167,"Guard Jameson",1,1445,6555,4556,1,36,42,15,"55155555b1354c4d",0,0,5,1.0},
}
local function currentRecordedContact(q,opposing,nativeOnly)
    if not id(q) or call(GetLocale)~="enUS" or type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and version=="1.60.1" and plain(b)) then return end
    local epoch=b==71542 or b=="71542"
    epoch=epoch and 71542 or (b==71619 or b=="71619") and 71619 or nil
    local r=epoch==71542 and currentRecordedOffers[q] or epoch==71619 and currentRecordedOffers71619[q]
    if not r or nativeOnly and (r[13]>0 or r[17]==true) then return end
    local f=call(UnitFactionGroup,"player")
    local side=f=="Alliance" and 1 or f=="Horde" and 2
    local owner,character=player(),AT.char
    local row=not nativeOnly and build().byID[q]
    local d=field(AT.ForeverLevelGuideQuests,q)
    if not (owner and type(character)=="table" and side and r[4]==(opposing and 3-side or side)
        and (nativeOnly or field(row,"source")=="catalog" and field(row,"title")==r[1] and field(row,"level")==r[10])
        and field(d,9)==r[1] and field(d,1)==r[9] and field(d,2)==r[10]
        and field(d,3)==r[11] and field(d,5)==r[12] and allows(q,side,nativeOnly)==true
        and (epoch==71542 or field(d,4)==r[14] and field(d,6)==r[15] and field(d,7)==r[16] and field(d,8)==0)) then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local db=AT.NQTDB
    if not (absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(field(db,"ItemStarterWitnesses"),q) and absent(AT.LevelGuideWorldStartAreas,q)) then return end
    local item
    if r[13]>0 then
        local raw=field(AT.LevelGuideItemStarts,q)
        local places=field(raw,2)
        if not (field(raw,1)==r[13] and type(places)=="table" and next(places)==nil
            and absent(raw,3) and absent(AT.LiveOnlyItemStarterWitnesses,r[13])) then return end
        item=r[13]
    elseif not absent(AT.LevelGuideItemStarts,q) then return end
    local map=r[5]
    local x,y=r[6]/10000,r[7]/10000
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local area,kind=caption(field(info,"name")),field(info,"mapType")
    local continent=r[8]==0 and 1415 or r[8]==1 and 1414
    if not (area and field(info,"mapID")==map and field(info,"parentMapID")==continent
        and (kind==3 or kind==2 and map>=1453 and map<=1458)
        and coords(x,y) and x>0 and x<1 and y>0 and y<1) then return end
    for _,set in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false,field(db,"Starts") or false,
        epoch==71619 and (field(db,"ClassicStarts") or false) or nil}) do
        if not plain(set) or type(set)~="table" then return end
        local src=set[q]
        if not plain(src) or src~=nil and type(src)~="table" then return end
        for _,v in ipairs(src or {}) do
            -- Existing direct NPC evidence may corroborate an item-contact
            -- preview, never conflict with the actor or current observed area.
            local tabethaOpposite=epoch==71619 and q==2861 and r[17]==true and r[4]==1
                and type(v)=="table" and plain(v[7]) and (v[7]==nil or v[7]==0)
                and field(v,4)==2 and ((field(v,1)==1454 and field(v,5)==5885 and field(v,6)=="Deino")
                    or (field(v,1)==1458 and field(v,5)==4568 and field(v,6)=="Anastasia Hartwell"))
                and coords(field(v,2),field(v,3))
            if not tabethaOpposite and not ((item or nativeOnly and epoch==71619 or epoch==71619 and r[17]==true) and type(v)=="table" and plain(v[7]) and (v[7]==nil or v[7]==0)
                and field(v,1)==map and field(v,4)==r[4] and field(v,5)==r[2] and field(v,6)==r[3]
                and coords(field(v,2),field(v,3))
                and math.abs(v[2]-x)+math.abs(v[3]-y)<=.004) then return end
        end
    end
    if player()~=owner or not rawequal(AT.char,character) or call(UnitFactionGroup,"player")~=f then return end
    return {quest=q,title=r[1],actor=r[2],name=r[3],map=map,x=x,y=y,area=area,item=item,
        owner=owner,character=character,side=r[4],currentRecordedOffer=true,sourceBuild=epoch,previewOnly=r[17]==true or nil}
end
function AT.GetCurrentQuestSearchOfferPreview(q)
    return currentRecordedContact(q,false,false)
end
-- Current exact offer identities only. Efficient Games CC BY 4.0.
-- npcs.json git blob f23f32e01ab78e68d8743bde7eab28bfe0e661de,
-- SHA256 bb00a3e0fcfd72834f4c0805615c2919c380263093165405fca713ddf48c612a
-- Matching quests.enUS.json SHA256 b0e0d39c26ef8f881fcf9f5e44e9c7a545f2c8b42d620de6ca138d38f2df2979.
-- Only explicit offer rows (never takes), a unique observed actor and
-- same-chart interaction samples. Source does not identify actor faction;
-- these are passive approximate map contacts, never a current native
-- giver, available quest, pin, route, exact spawn or prerequisite.
local currentUnknownFactionOffers={
    [601]={"Water Elementals",2496,"Baron Revilgaz",1434,2720,7693,0,32,37,33,"55155555b1354c4d"},
    [3512]={"In Eranikus' Own Words",5353,"Itharius",1435,1369,7164,0,48,55,8,"ffffffffffffffff"},
    [4809]={"Chillwind Horns",10468,"Felnok Steelspring",1452,6159,3857,1,50,54,618,"ffffffffffffffff"},
    [5142]={"Little Pamela",10927,"Marlene Redpath",1422,4913,7893,0,50,55,139,"ffffffffffffffff"},
    [5264]={"Lord Maxwell Tyrosus",11039,"Duke Nicholas Zverenhoff",1423,7161,5015,0,55,60,139,"ffffffffffffffff"},
    [5265]={"The Argent Hold",11034,"Lord Maxwell Tyrosus",1423,7184,4847,0,55,60,139,"ffffffffffffffff"},
    [5513]={"Mantles of the Dawn",11536,"Quartermaster Miranda Breechlock",1423,7173,5028,0,55,60,139,"ffffffffffffffff"},
    [6164]={"Augustus' Receipt Book",12384,"Augustus the Touched",1423,1137,2652,0,50,55,139,"ffffffffffffffff"},
    [7021]={"Great-father Winter is Here!",13431,"Whulwert Copperpinch",1456,4376,5932,1,10,60,0,"aa2aaaaa4e0ab3b2"},
    [7790]={"River Ends",270191,"Fallen Skyborne",1422,7003,4414,0,53,57,139,"ffffffffffffffff"},
    [8925]={"A Portable Power Source",16014,"Mux Manascrambler",1446,5245,2728,1,58,60,440,"ffffffffffffffff"},
    [8928]={"A Shifty Merchant",16014,"Mux Manascrambler",1446,5245,2728,1,58,60,440,"ffffffffffffffff"},
    [8945]={"Dead Man's Plea",16016,"Anthion Harmon",1423,2612,1168,0,58,60,2017,"ffffffffffffffff"},
    [8947]={"Anthion's Strange Request",16016,"Anthion Harmon",1423,2612,1168,0,58,60,139,"ffffffffffffffff"},
    [8961]={"Three Kings of Flame",16033,"Bodley",1428,3228,2593,0,58,60,25,"ffffffffffffffff"},
    [8963]={"Components of Importance",16033,"Bodley",1428,3228,2593,0,58,60,25,"ffffffffffffffff"},
    [8986]={"More Components of Importance",16033,"Bodley",1428,3228,2593,0,58,60,25,"ffffffffffffffff"},
    [92069]={"Claws That Rend, Tusks that Gore",8405,"Ogtinc",1447,4238,4270,1,45,58,16554,"ffffffffffffffff"},
    [97327]={"Blackmaw Pouches",235903,"Ekkal",1447,4199,3895,1,55,60,16554,"ffffffffffffffff"},
    [98462]={"Shroud of the Winter Wilds",11188,"Evie Whirlbrew",1452,6077,3780,1,55,60,618,"ffffffffffffffff"},
}
local currentUnknownFactionObjects={
    [5063]={"Cap of the Scarlet Savant",175927,"Malyfous's Catalogue",1452,6102,3876,1,57,60,618,"ffffffffffffffff"},
    [5067]={"Leggings of Arcana",175927,"Malyfous's Catalogue",1452,6102,3876,1,57,60,618,"ffffffffffffffff"},
    [5068]={"Breastplate of Bloodthirst",175927,"Malyfous's Catalogue",1452,6102,3876,1,57,60,618,"ffffffffffffffff"},
}
local currentUnknownFactionOffers71619={
    -- Exact current 71619 offer identities (not takes); NPC faction
    -- not reported by the current Efficient Games source. CC BY 4.0.
    -- SHA256 eab8a112a3899a29f2f5ec07f5aa9db5a8e2fbded64b7ca4dcf78d178d82849c.
    -- Existing exact Alliance quest restrictions for Garek, both sides
    -- for the signed Argent Dawn quests; no new faction/offer authority.
    [717]={"Tremors of the Earth",2888,"Garek",1418,6188,5416,0,40,50,3,"ffffffffffffffff",1,6,1.0,{{2,4615,1},{2,4645,1},{2,4640,1}},1},
    [732]={"Tremors of the Earth",2888,"Garek",1418,6188,5416,0,40,43,3,"ffffffffffffffff",0,5,1.0,{{2,4640,1}},1},
    [5264]={"Lord Maxwell Tyrosus",11039,"Duke Nicholas Zverenhoff",1423,7155,4997,0,55,60,139,"ffffffffffffffff",1,5,1.0,{},0},
    [5265]={"The Argent Hold",11034,"Lord Maxwell Tyrosus",1423,7186,4847,0,55,60,139,"ffffffffffffffff",1,7,1.0,{},0},
    [5211]={"Defenders of Darrowshire",11063,"Carlin Redpath",1423,7170,5014,0,50,55,139,"ffffffffffffffff",0,5,1.0,{{3,0,15}},0},
    -- Exact 71619 contact observation; the existing Argent Dawn standing
    -- and choice restrictions remain independent of this map preview.
    -- https://questnavigator.io/quests/5513-mantles-of-the-dawn
    [5513]={"Mantles of the Dawn",11536,"Quartermaster Miranda Breechlock",1423,7170,5020,0,55,60,139,"ffffffffffffffff",0,5,1.0,{{2,12844,10}},0},
    -- Exact final Brooch handoff only, never the same-title reagent or
    -- gemstone stages. Requires a freshly verified native held identity.
    -- https://www.wowhead.com/forever/quest=97252/secret-of-the-barrow-deeps
    -- https://warcrafthub.com/forever/quest/97252-secret-of-the-barrow-deeps
    [97252]={"Secret of the Barrow Deeps",268606,"Thera Duskwhisper",1452,5293,4045,1,60,60,618,"ffffffffffffffff",0,5,1.0,{},0},
    [1222]={"Stinky's Escape",4880,"\"Stinky\" Ignatz",1445,4686,1765,1,30,37,15,"55155555b1354c4d",0,5,1.0},
}
function AT.GetCurrentQuestSearchPassiveOffer(q,object)
    if not id(q) or call(GetLocale)~="enUS" or type(GetBuildInfo)~="function" then return end
    local ok,v,b=pcall(GetBuildInfo)
    if not (ok and plain(v) and v=="1.60.1" and plain(b)) then return end
    local epoch=b==71542 or b=="71542"
    epoch=epoch and 71542 or (b==71619 or b=="71619") and 71619 or nil
    local source=epoch==71542 and (object==true and currentUnknownFactionObjects or currentUnknownFactionOffers)
        or epoch==71619 and object~=true and currentUnknownFactionOffers71619
    local w=source and source[q]
    if not w then return end
    local owner,character=player(),AT.char
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local row=build().byID[q]
    local d=object==true and field(AT.ForeverCurrentHeldQuestDetails,q) or field(AT.ForeverLevelGuideQuests,q)
    local heldFinal=q==97252 and epoch==71619 and object~=true
    local function currentFinal()
        local native=C_QuestLog
        local d=call(AT.GetCurrentHeldLevelGuideQuestDetail,q)
        local i=call(native and native.GetLogIndexForQuestID,q)
        local log=id(i) and i<=128 and call(native and native.GetInfo,i)
        if not (d and d==field(AT.ForeverCurrentHeldQuestDetails71619,q)
            and type(AT.ForeverLevelGuideQuests)=="table" and plain(AT.ForeverLevelGuideQuests)
            and plain(AT.ForeverLevelGuideQuests[q]) and AT.ForeverLevelGuideQuests[q]==nil
            and field(log,"questID")==q and field(log,"title")==w[1] and field(log,"level")==w[9]
            and field(log,"isHeader")==false and field(log,"isHidden")==false and field(log,"isTask")==false
            and call(native and native.IsOnQuest,q)==true
            and call(native and native.IsQuestFlaggedCompleted,q)==false
            and call(native and native.IsQuestDisabledForSession,q)==false
            and call(native and native.IsFailed,q)==false
            and native==C_QuestLog and player()==owner and rawequal(AT.char,character)) then return end
        return d
    end
    if heldFinal then d=currentFinal();if not d then return end end
    if not (owner and type(character)=="table" and side
        and field(row,"source")=="catalog" and field(row,"title")==w[1] and field(row,"level")==w[9]
        and field(d,9)==w[1] and field(d,1)==w[8] and field(d,2)==w[9]
        and field(d,3)==w[10] and field(d,5)==w[11] and allows(q,side)==true
        and call(AT.QuestCatalogRaceAllows,w[11],nil,side)==true
        and (epoch==71542 or field(d,4)==w[12] and field(d,6)==w[13] and field(d,7)==w[14] and field(d,8)==0)) then return end
    if epoch==71619 and w[15] then
        if w[16]~=0 and w[16]~=side then return end
        local work=field(d,10)
        if type(work)~="table" or #work~=#w[15] then return end
        local count=0
        for k in pairs(work) do if not id(k) or k>#w[15] then return end;count=count+1 end
        if count~=#w[15] then return end
        for i,o in ipairs(w[15]) do
            local row=field(work,i)
            if type(row)~="table" or #row~=3 then return end
            for j=1,3 do if field(row,j)~=o[j] then return end end
        end
    end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local db=AT.NQTDB
    if not (absent(AT.LevelGuideQuestGivers,q) and absent(AT.LevelGuideMoreOffers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q) and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(AT.LevelGuideItemStarts,q) and absent(AT.ForeverObservedOfferContacts,q)
        and not (epoch==71542 and currentRecordedOffers[q] or epoch==71619 and currentRecordedOffers71619[q])) then return end
    local map,x,y=w[4],w[5]/10000,w[6]/10000
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local name,kind=caption(field(info,"name")),field(info,"mapType")
    local continent=w[7]==0 and 1415 or w[7]==1 and 1414
    if not (name and field(info,"mapID")==map and field(info,"parentMapID")==continent
        and (kind==3 or kind==2 and map>=1453 and map<=1458)
        and coords(x,y) and x>0 and x<1 and y>0 and y<1
        and player()==owner and rawequal(AT.char,character) and call(UnitFactionGroup,"player")==faction) then return end
    if heldFinal and currentFinal()~=d then return end
    -- side identifies the viewing character, NOT the actor's faction.
    return {quest=q,title=w[1],actor=w[2],name=w[3],map=map,x=x,y=y,area=name,side=side,owner=owner,character=character,
        recordedPassiveOffer=true,unknownActorFaction=true,knownQuestFaction=epoch==71619 and w[15]~=nil or nil,object=object==true and w[2] or nil}
end
local currentContactWitnesses={}
currentContactWitness=function(q)
    local contact=currentRecordedContact(q,false,true)
    if not contact then return end
    if contact.sourceBuild==71619 then
        local native=C_QuestLog
        local level=call(UnitLevel,"player")
        if not (native and id(level) and level>=currentRecordedOffers71619[q][9]
            and id(raceID()) and id(call(AT.ReadLevelGuideClassIdentity))
            and call(native.IsOnQuest,q)==false and call(native.IsQuestFlaggedCompleted,q)==false
            and call(native.IsQuestDisabledForSession,q)==false and call(native.IsFailed,q)==false) then return end
    end
    local w=currentContactWitnesses[q]
    if not w or w[6]~=contact.sourceBuild then
        w={contact.actor,contact.map,contact.side,contact.name,contact.title,contact.sourceBuild,contact.x,contact.y}
        currentContactWitnesses[q]=w
    end
    return w,contact
end
-- Only corroborate an independently validated stock native offer point.
-- No item or uncertain starter enters this path; no historical position
-- is returned as a route. No Quest Search catalog build on the planner path.
function AT.HasCurrent71619OfferContact(q)
    local r=id(q) and currentRecordedOffers71619[q]
    return r and r[13]==0 and r[17]~=true or false
end
function AT.MatchCurrentNativeOfferContact(q,map,x,y,side,opposing,actor,requiredBuild,packetCheck)
    if not (id(q) and id(map) and coords(x,y) and x>0 and x<1 and y>0 and y<1
        and (side==1 or side==2) and (opposing==true or opposing==false)) then return end
    local contact=currentRecordedContact(q,opposing,true)
    if not (contact and (requiredBuild==nil or contact.sourceBuild==requiredBuild)
        and contact.map==map and contact.side==(opposing and 3-side or side)) then return end
    if contact.sourceBuild==71619 and (type(packetCheck)~="function" or call(packetCheck,q,not opposing)~=true) then return end
    local distance=math.abs(x-contact.x)+math.abs(y-contact.y)
    if actor~=nil then
        if not (caption(actor)==contact.name and distance<=.006) then return end
    elseif distance>(opposing and .0015 or .004) then return end
    return contact.name,contact.actor
end

-- The exact current raw associated item is carried, not used to start the
-- quest. The existing typed contact is separately corroborated by the
-- published Forever quest records. Retain a passive recorded location only:
-- no ordinary giver choice, offer availability or route/pin authority.
-- https://foreverquestlog.com/quests/59/
-- https://foreverquestlog.com/quests/71/
local suppliedElwynnContacts71619={
    [59]={748,240,"Marshal Dughan",4216,6602,1,0,"Cloth and Leather Armor"},
    [71]={735,56,"Rolf's corpse",7990,5565,0,1,"Report to Thomas"},
}
local function suppliedElwynnContact(q,row,data,side,db,item,preview)
    local w=suppliedElwynnContacts71619[q]
    if not (w and data.owner and type(AT.char)=="table" and call(GetLocale)=="enUS"
        and type(GetBuildInfo)=="function") then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(b) and version=="1.60.1" and (b==71619 or b=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local signature={7,10,12,0,"ffffffffffffffff",2,1,0,w[8]}
    for i=1,9 do if field(d,i)~=signature[i] then return end end
    local work=field(d,10)
    local objective=field(work,1)
    if not (type(work)=="table" and #work==1 and type(objective)=="table" and #objective==3
        and field(objective,1)==2 and field(objective,2)==w[1] and field(objective,3)==1
        and field(row,"title")==w[8] and field(row,"level")==10 and data.previewMap==1429) then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local sources=field(item,2)
    if not (field(item,1)==w[1] and type(sources)=="table" and next(sources)==nil
        and absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,w[1]) and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(field(db,"Starts"),q)
        and absent(field(db,"ClassicStarts"),q)) then return end
    local count=0
    for _,set in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false}) do
        if not plain(set) or type(set)~="table"then return end
        local src=field(set,q)
        if not plain(set[q]) or src~=nil and type(src)~="table" then return end
        for _,v in ipairs(src or {}) do
            if not plain(v) or type(v)~="table" then return end
            local kind=field(v,7)
            if not plain(v[7]) or (w[7]==1 and kind~=1 or w[7]==0 and kind~=0 and kind~=nil)
                or field(v,1)~=1429 or field(v,2)~=w[4]/10000 or field(v,3)~=w[5]/10000
                or field(v,4)~=w[6] or field(v,5)~=w[2] or field(v,6)~=w[3] then return end
            count=count+1
        end
    end
    if count~=(q==59 and 2 or 1) then return end
    if side~=1 then data.reason="restricted";return true end
    data.reason=w[7]==1 and "object" or "missing"
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,1429)
        local area=caption(field(info,"name"))
        if area and field(info,"mapID")==1429 and field(info,"parentMapID")==1415 and field(info,"mapType")==3 then
            local contact={quest=q,map=1429,x=w[4]/10000,y=w[5]/10000,name=w[3],area=area,
                owner=data.owner,character=AT.char,side=side,suppliedContact=true}
            if w[7]==1 then contact.object=w[2];data.objectPreview=contact
            else contact.actor=w[2];data.npcOfferPreview=contact end
        end
    end
    return true
end

-- Current observed offer contact: Theldurin offered this exact quest.
-- Efficient Games EG Live Link CC BY 4.0, 1.60.1.71619 NPC observations,
-- SHA256 eab8a112a3899a29f2f5ec07f5aa9db5a8e2fbded64b7ca4dcf78d178d82849c.
-- Quest #727 gives Sigil of the Hammer on acceptance; it is not a starter.
-- https://foreverquestlog.com/quests/727/
-- https://warcrafthub.com/forever/quest/727-to-ironforge-for-yagyins-digest
-- The sample is an approximate recorded interaction area, not a live
-- offer, exact active NPC position or map-pin/route authorization.
local function suppliedBadlandsContact(q,row,data,side,db,item,preview)
    if q~=727 or not data.owner or type(AT.char)~="table" or call(GetLocale)~="enUS"
        or type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(b) and version=="1.60.1" and (b==71619 or b=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local signature={30,40,3,0,"55155555b1354c4d",2,1,0,"To Ironforge for Yagyin's Digest"}
    for i=1,9 do if field(d,i)~=signature[i] then return end end
    local work=field(d,10)
    local objective=field(work,1)
    if not (type(work)=="table" and #work==1 and type(objective)=="table" and #objective==3
        and field(objective,1)==2 and field(objective,2)==4648 and field(objective,3)==1
        and field(row,"title")==signature[9] and field(row,"level")==40 and data.previewMap==1418) then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local sources=field(item,2)
    if not (field(item,1)==4648 and type(sources)=="table" and next(sources)==nil
        and absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,4648) and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(field(db,"Starts"),q)
        and absent(field(db,"ClassicStarts"),q) and absent(AT.LevelGuideQuestGivers,q)
        and absent(AT.LevelGuideMoreOffers,q)) then return end
    if side~=1 then data.reason="restricted";return true end
    data.reason="missing"
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,1418)
        local area=caption(field(info,"name"))
        if area and field(info,"mapID")==1418 and field(info,"parentMapID")==1415 and field(info,"mapType")==3 then
            data.npcOfferPreview={quest=q,map=1418,x=.5123,y=.7662,name="Theldurin the Lost",area=area,
                actor=2785,owner=data.owner,character=AT.char,side=side,suppliedContact=true}
        end
    end
    return true
end

-- Exact 71619 observed NPC offers and provided-item roles: the quest
-- source item is handed out on acceptance, not a pickup item. Preserve
-- passive recorded contact only, no current offer, route or pin.
-- Efficient Games EG Link CC BY 4.0 current NPC SHA eab8a112a3899a29f2f5ec07f5aa9db5a8e2fbded64b7ca4dcf78d178d82849c;
-- raw quest SHA 9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b.
-- #78830 is the NPC follow-up, distinct from the actual item-start #78823.
-- https://questing.wiki/wow-forever/quests/78830/
-- https://efficient.games/wowf/quests/id8995
-- https://foreverquestlog.com/quests/95219/
local suppliedCurrentNPC71619={
    [78830]={211272,715,1434,"Hemet Nesingwary","Stranglethorn Vale",0,1418,2,false,{26,40,3,0,"ffffffffffffffff",6,1.0,0,"Terror of the Desert Skies"},{{2,211293,1}},3568,1079},
    [8995]={22056,16033,1428,"Bodley","Burning Steppes",0,nil,0,true,{58,60,1583,81,"ffffffffffffffff",7,1.0,0,"Mea Culpa, Lord Valthalak"},{{1,16042,1},{2,22048,1}},3227,2592},
    [95219]={276068,255897,2548,"Friz Frazzlespark","Riverglades",1,2548,0,false,{40,41,16591,0,"55155555b1354c4d",1,1.0,0,"From Port to Port"},{},7715,5287},
}
local function suppliedCurrentNPCContact(q,row,data,side,db,item,preview)
    local w=suppliedCurrentNPC71619[q]
    if not (w and data.owner and plain(AT.char) and type(AT.char)=="table"
        and call(GetLocale)=="enUS" and type(GetBuildInfo)=="function") then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(b) and version=="1.60.1" and (b==71619 or b=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    for i=1,9 do if field(d,i)~=w[10][i] then return end end
    local work=field(d,10)
    if not (type(work)=="table" and #work==#w[11] and field(row,"title")==w[10][9]
        and field(row,"level")==w[10][2] and data.previewMap==w[7]) then return end
    for i,o in ipairs(w[11]) do
        local v=field(work,i)
        if type(v)~="table" or #v~=3 then return end
        for j=1,3 do if field(v,j)~=o[j] then return end end
    end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local sources=field(item,2)
    local origin=field(field(AT.ForeverQuestItemOrigins,w[1]),q)
    if not (origin==2 and field(item,1)==w[1] and type(sources)=="table" and next(sources)==nil
        and absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,w[1]) and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)) then return end
    if w[9] then
        local uses=field(AT.ForeverProvidedQuestUses,q)
        local use=field(uses,1)
        if not (type(uses)=="table" and #uses==1 and type(use)=="table" and #use==2
            and field(use,1)==w[1] and field(use,2)==27202) then return end
    elseif not absent(AT.ForeverProvidedQuestUses,q) then return end
    local count=0
    for _,set in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false}) do
        if not plain(set) or type(set)~="table" then return end
        local old=field(set,q)
        if not plain(set[q]) or old~=nil and type(old)~="table" then return end
        for _,v in ipairs(old or {}) do
            if q~=78830 or not plain(v) or type(v)~="table" or not plain(v[7]) or (v[7]~=nil and v[7]~=0)
                or field(v,1)~=1434 or field(v,2)~=.3571 or field(v,3)~=.1081
                or field(v,4)~=0 or field(v,5)~=715 or field(v,6)~="Hemet Nesingwary" then return end
            count=count+1
        end
    end
    if count~=w[8] then return end
    if w[6]~=0 and side~=w[6] then data.reason="restricted";return true end
    data.reason="missing"
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,w[3])
        local area=caption(field(info,"name"))
        if area==w[5] and field(info,"mapID")==w[3] and field(info,"parentMapID")==1415 and field(info,"mapType")==3 then
            data.npcOfferPreview={quest=q,map=w[3],x=w[12]/10000,y=w[13]/10000,name=w[4],area=area,
                actor=w[2],owner=data.owner,character=AT.char,side=side,suppliedContact=true,
                unknownActorFaction=true,knownQuestFaction=true}
        end
    end
    return true
end

-- Source-checked older authored contacts, not fresh native NPC observations.
-- Current raw quest identities from Efficient Games EG Link CC BY 4.0 71619,
-- SHA 9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b.
-- NPC and provided-on-acceptance facts independently cross-checked against
-- foreverquestlog.com/quests/<questID>/ and /npcs/<actorID>/ (70938).
-- Retain original approximate map coordinates only; never offer, pin or route.
local suppliedRecordedNPC71619={
    [5361]={13507,10537,1441,4569,5091,2,"Cliffwatcher Longhorn","Thousand Needles","Cliffwatcher Longhorn",false,false,1414,{32,35,400,0,"ffffffffffffffff",4,1.0,0,"Family Tree"},{{2,13507,1}}},
    [94737]={265810,257058,2548,6697,1731,2,"Gobam","Riverglades","Gobam",false,false,1415,{36,41,16591,0,"aa2aaaaa4e0ab3b2",1,1.0,0,"A Treat for a Friend"},{}},
    [553]={3710,2429,1424,6381,1978,2,"Novice Thaivand","Hillsbrad Foothills","Novice Thaivand",false,false,1415,{29,33,267,0,"ffffffffffffffff",6,1.0,0,"Helcular's Revenge"},{{3,0,1},{3,0,1},{3,0,1},{2,3710,1}}},
    [94873]={257685,5412,1443,5625,5957,2,"Gurda Wildmane","Desolace","Gurda Wildmane",false,false,1414,{30,45,405,0,"ffffffffffffffff",1,1.0,0,"Buying Friendship: Gelkis"},{{2,257685,1}}},
    [1136]={5838,3441,1456,6144,8080,2,"Melor Stonehoof","Thunder Bluff","Melor Stonehoof",false,false,1414,{26,37,1638,0,"ffffffffffffffff",7,1.0,0,"Frostmaw"},{{2,5811,1}}},
    [95163]={268521,256728,2548,7072,2822,2,"Na'zok","Riverglades","Na'zok",false,false,1415,{38,40,16591,0,"aa2aaaaa4e0ab3b2",5,1.0,0,"Drive Them Back"},{{1,266883,10},{2,268521,1}}},
    [2987]={9466,8021,1444,7565,4430,2,"Orwin Gizzmick","Feralas","Orwin Gizzmick",false,false,1414,{38,43,357,0,"ffffffffffffffff",5,1.0,0,"Gordunni Cobalt"},{{2,9463,12},{2,9466,1}}},
    [5581]={14547,11624,1443,2576,6830,2,"Taiga Wisemane","Desolace","Taiga Wisemane",false,false,1414,{32,38,405,0,"ffffffffffffffff",6,1.0,0,"Portals of the Legion"},{{1,11937,6},{2,14547,1}}},
    [95147]={263931,260026,2548,2361,6778,1,"Scout Bolain","Riverglades","Scout Bolain",false,false,1415,{36,37,16591,0,"55155555b1354c4d",1,1.0,0,"The Lost Scout"},{}},
    [96105]={271779,258031,2548,6052,4798,2,"Neza Bloodsnout","Riverglades","Neza Bloodsnout",false,1289490,1415,{36,41,16591,1,"aa2aaaaa4e0ab3b2",5,1.0,0,"King of the Wild Plains"},{{2,281052,1},{2,271779,1}}},
    [95148]={268421,259353,2548,3956,7471,1,"Cedric Dalton","Riverglades","Cedric Dalton",false,false,1415,{36,37,16591,0,"55155555b1354c4d",1,1.0,0,"Southern Watch Gnoll Report"},{}},
    [94481]={265066,256655,2548,5865,4471,2,"Gorg","Riverglades","Gorg",false,false,1415,{36,38,16591,0,"aa2aaaaa4e0ab3b2",4,1.0,0,"A Serving of Strength"},{{1,256749,8}}},
    [95986]={271779,259352,2548,5956,6397,1,"Watcher Cornelius","Riverglades","Watcher Cornelius",false,1289490,1415,{36,41,16591,1,"55155555b1354c4d",5,1.0,0,"King of the Wild Plains"},{{2,281052,1},{2,271779,1}}},
    [5381]={14523,11624,1443,2576,6830,2,"Taiga Wisemane","Desolace","Taiga Wisemane",false,false,1414,{32,38,405,0,"ffffffffffffffff",5,1.0,0,"Hand of Iruxos"},{{2,13542,1},{2,14523,1}}},
    [1435]={6436,4498,1443,5224,5358,2,"Maurin Bonesplitter","Desolace","Maurin Bonesplitter",false,false,1414,{25,33,405,0,"ffffffffffffffff",5,1.0,0,"The Burning of Spirits"},{{2,6436,1},{2,6435,15}}},
    [5441]={16114,11378,1411,4463,6866,2,"Foreman Thazz'ril","Durotar","Foreman Thazz'ril",false,false,1414,{3,4,363,0,"ffffffffffffffff",6,1.0,0,"Lazy Peons"},{{1,10556,5},{2,16114,1}}},
    [2118]={7586,3701,1439,3880,4343,1,"Tharnariun Treetender","Darkshore","타나리운 트리텐더",false,false,1414,{10,14,148,0,"ffffffffffffffff",5,1.0,0,"Plagued Lands"},{{3,0,1}}},
    [4762]={12350,3649,1439,3742,4020,1,"Thundris Windweaver","Darkshore","툰드리스 윈드위버",false,false,1414,{11,15,148,0,"ffffffffffffffff",4,1.0,0,"The Cliffspring River"},{{2,12349,1}}},
    [868]={5059,3428,1413,5110,2964,2,"Korran","The Barrens","Korran",false,false,1414,{17,22,17,0,"ffffffffffffffff",5,1.0,0,"Egg Hunt"},{{2,5058,12}}},
    [877]={5068,3448,1413,5222,3195,2,"Tonga Runetotem","The Barrens","Tonga Runetotem",false,false,1414,{10,16,17,0,"ffffffffffffffff",5,1.0,0,"The Stagnant Oasis"},{{3,0,1}}},
    [929]={5619,3515,1438,5619,6168,1,"Corithras Moonrage","Teldrassil","Corithras Moonrage",false,false,1414,{1,5,141,0,"ffffffffffffffff",4,1.0,0,"Crown of the Earth"},{{2,5639,1}}},
    [4812]={14338,2930,1439,3769,4345,1,"Sentinel Glynda Nal'Shea","Darkshore","Sentinel Glynda Nal'Shea",false,false,1414,{12,14,148,0,"ffffffffffffffff",3,1.0,0,"As Water Cascades"},{{2,14339,1}}},
    [1492]={6462,3390,1413,5148,3019,2,"Apothecary Helbrim","The Barrens","Apothecary Helbrim",false,false,1414,{9,11,17,0,"ffffffffffffffff",3,1.0,0,"Wharfmaster Dizzywig"},{{2,6462,1}}},
    [6381]={16208,11864,1442,4739,5853,2,"Tammra Windfield","Stonetalon Mountains","Tammra Windfield",false,false,1414,{17,25,406,0,"ffffffffffffffff",5,1.0,0,"New Life"},{{3,0,10},{2,16208,1}}},
    [6621]={16972,12757,1440,1186,3455,2,"Karang Amakkar","Ashenvale","Karang Amakkar",false,20737,1414,{21,26,331,0,"ffffffffffffffff",6,1.0,0,"King of the Foulweald"},{{2,16976,1}}},
    [2520]={8155,7313,1457,3644,8616,1,"Priestess A'moora","Darnassus","Priestess A'moora",false,false,1414,{5,12,1657,0,"ffffffffffffffff",5,1.0,0,"Sathrah's Sacrifice"},{}},
    [5151]={12942,10941,1441,2141,3256,2,"Wizlo Bearingshiner","Thousand Needles","Wizlo Bearingshiner",false,17176,1414,{24,30,400,1,"ffffffffffffffff",6,1.0,0,"Hypercapacitor Gizmo"},{{2,12942,1},{2,12946,1}}},
    [91772]={247970,248415,1429,5120,4092,1,"Tordrin Sternblade","Elwynn Forest","Tordrin Sternblade",false,false,1415,{1,4,9,0,"ffffffffffffffff",5,1.0,0,"Shhh! We're Hunting Kobolds"},{{3,0,6},{2,247970,1}}},
    [91775]={279935,240,1429,4216,6602,1,"Marshal Dughan","Elwynn Forest","Marshal Dughan",false,false,1415,{1,6,12,1,"ffffffffffffffff",6,1.0,0,"Book Return"},{{2,248002,1},{2,248001,6}}},
    [921]={5185,3514,1438,5909,3942,1,"Tenaron Stormgrip","Teldrassil","Tenaron Stormgrip",true,false,1414,{1,5,188,0,"ffffffffffffffff",4,1.0,0,"Crown of the Earth"},{{2,5184,1}}},
    [928]={5186,3514,1438,5909,3942,1,"Tenaron Stormgrip","Teldrassil","Tenaron Stormgrip",true,false,1414,{1,5,188,0,"ffffffffffffffff",3,1.0,0,"Crown of the Earth"},{{2,5186,1}}},
    [3522]={10642,8583,1438,6095,4199,1,"Dirania Silvershine","Teldrassil","Dirania Silvershine",true,false,1414,{2,4,188,0,"ffffffffffffffff",6,1.0,0,"Iverron's Antidote"},{{2,10642,1}}},
}
local function suppliedRecordedNPCContact(q,row,data,side,db,item,preview)
    local w=suppliedRecordedNPC71619[q]
    if not (w and data.owner and plain(AT.char) and type(AT.char)=="table"
        and call(GetLocale)=="enUS" and type(GetBuildInfo)=="function") then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(b) and version=="1.60.1" and (b==71619 or b=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    for i=1,9 do if field(d,i)~=w[13][i] then return end end
    local work=field(d,10)
    if not (type(work)=="table" and #work==#w[14] and field(row,"title")==w[13][9]
        and field(row,"level")==w[13][2] and data.previewMap==w[3]) then return end
    for i,o in ipairs(w[14]) do
        local v=field(work,i)
        if type(v)~="table" or #v~=3 then return end
        for j=1,3 do if field(v,j)~=o[j] then return end end
    end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local sources=field(item,2)
    if not (field(field(AT.ForeverQuestItemOrigins,w[1]),q)==2 and field(item,1)==w[1]
        and type(sources)=="table" and next(sources)==nil
        and absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,w[1]) and absent(AT.LevelGuideWorldStartAreas,q)
        and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)) then return end
    if w[11] then
        local uses=field(AT.ForeverProvidedQuestUses,q)
        local use=field(uses,1)
        if not (type(uses)=="table" and #uses==1 and type(use)=="table" and #use==2
            and field(use,1)==w[1] and field(use,2)==w[11]) then return end
    elseif not absent(AT.ForeverProvidedQuestUses,q) then return end
    local function matches(set,name,secondary)
        local rs=field(set,q)
        if not (type(rs)=="table" and #rs==1) then return end
        local r=field(rs,1)
        return type(r)=="table" and field(r,1)==w[3] and field(r,2)==w[4]/10000
            and field(r,3)==w[5]/10000 and field(r,4)==w[6] and field(r,5)==w[2] and field(r,6)==name
            and plain(r[7]) and (secondary and r[7]==0 or not secondary and r[7]==nil)
    end
    if w[10] then
        if not absent(AT.LevelGuideQuestGivers,q) then return end
    elseif not matches(AT.LevelGuideQuestGivers,w[7],false) then return end
    if not matches(AT.LevelGuideMoreOffers,w[9],true) then return end
    if side~=w[6] then data.reason="restricted";return true end
    data.reason="missing"
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,w[3])
        local area=caption(field(info,"name"))
        if area==w[8] and field(info,"mapID")==w[3] and field(info,"parentMapID")==w[12] and field(info,"mapType")==3 then
            data.npcOfferPreview={quest=q,map=w[3],x=w[4]/10000,y=w[5]/10000,name=w[7],area=area,
                actor=w[2],owner=data.owner,character=AT.char,side=side,suppliedContact=true,
                recordedAuthoredContact=true,knownQuestFaction=true}
        end
    end
    return true
end

-- q1052: the letter is supplied on acceptance, not a quest starter.
-- Preserve only the already authored 71542 observed Brother Anton pickup;
-- 71619 independently confirms the quest identity, item role and delivery
-- objective. Current Raleigh observation is the turn-in, not the pickup.
-- https://questing.wiki/wow-forever/quests/1052/
-- https://forg.gg/en/forever/quest/1052
-- Never promote an older recorded contact into a native offer or route.
local function suppliedScarletDeliveryContact(q,row,data,side,db,item,preview)
    if q~=1052 or not (data.owner and plain(AT.char) and type(AT.char)=="table"
        and call(GetLocale)=="enUS" and type(GetBuildInfo)=="function") then return end
    local ok,version,b=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(b) and version=="1.60.1" and (b==71619 or b=="71619")) then return end
    local old=currentRecordedOffers[q]
    local historical={"Down the Scarlet Path",1182,"Brother Anton",1,1443,6647,779,1,34,40,405,"ffffffffffffffff",5539}
    for i,v in ipairs(historical) do if field(old,i)~=v then return end end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local signature={34,40,405,0,"ffffffffffffffff",3,1,0,"Down the Scarlet Path"}
    for i,v in ipairs(signature) do if field(d,i)~=v then return end end
    local work=field(d,10)
    local objective=field(work,1)
    if not (type(work)=="table" and #work==1 and type(objective)=="table" and #objective==3
        and field(objective,1)==2 and field(objective,2)==5539 and field(objective,3)==1
        and field(row,"title")==signature[9] and field(row,"level")==40 and data.previewMap==1443) then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    local sources=field(item,2)
    if not (field(field(AT.ForeverQuestItemOrigins,5539),q)==2 and field(item,1)==5539
        and type(sources)=="table" and next(sources)==nil and absent(item,3)
        and absent(field(db,"ItemStarterWitnesses"),q) and absent(AT.LiveOnlyItemStarterWitnesses,5539)
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)
        and absent(AT.ForeverProvidedQuestUses,q) and absent(AT.LevelGuideQuestGivers,q)
        and absent(AT.LevelGuideMoreOffers,q)) then return end
    if side~=1 then data.reason="restricted";return true end
    data.reason="missing"
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,1443)
        local area=caption(field(info,"name"))
        if area=="Desolace" and field(info,"mapID")==1443 and field(info,"parentMapID")==1414 and field(info,"mapType")==3 then
            data.npcOfferPreview={quest=q,map=1443,x=old[6]/10000,y=old[7]/10000,name=old[3],area=area,
                actor=old[2],owner=data.owner,character=AT.char,side=side,suppliedContact=true,
                recordedAuthoredContact=true,knownQuestFaction=true}
        end
    end
    return true
end

-- Words of the High Chief receives its log from Donova, unlike the
-- actual item-start Final Piece. The current raw associated item field
-- alone cannot distinguish the two. No contact position or offer is added.
-- https://warcrafthub.com/forever/quest/5128-words-of-the-high-chief
-- https://questing.wiki/wow-forever/quests/5128/
local function suppliedWinterfallLog(q,row,data,db,item)
    if q~=5128 or not (data.owner and plain(AT.char) and type(AT.char)=="table"
        and call(GetLocale)=="enUS" and field(row,"title")=="Words of the High Chief"
        and field(row,"level")==59) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    if call(AT.GetLevelGuideHighQuestPrior,q,d,71619)~=5123 then return end
    local sources=field(item,2)
    if field(item,1)~=12842 or type(sources)~="table" or next(sources)~=nil
        or field(field(AT.ForeverQuestItemOrigins,12842),q)~=2 then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    if not (absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,12842)
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.LevelGuideQuestGivers,q) and absent(AT.LevelGuideMoreOffers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q))
        then return end
    data.reason="providedWinterfallLog"
    return true
end

-- The submerged world object starts #3845 and supplies the inventory
-- pack. The similarly named #3844 ends at that object; it is not this
-- pickup. Reuse only the existing recorded object tuple as an approximate
-- preview, never a native offer, user pin or route destination.
-- https://warcrafthub.com/forever/quest/3845-its-a-secret-to-everybody
-- https://questing.wiki/wow-forever/quests/3845/
-- https://questing.wiki/wow-forever/quests/providers/
local function suppliedLinkenPackObject(q,row,data,side,db,item,preview)
    if q~=3845 then return end
    local owner,guid=AT.char,data.owner
    if not (guid and plain(owner) and type(owner)=="table" and (side==1 or side==2)
        and call(GetLocale)=="enUS" and field(row,"title")=="It's a Secret to Everybody"
        and field(row,"level")==52 and plain(GetBuildInfo) and type(GetBuildInfo)=="function") then return end
    local ok,version,reported=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(reported) and version=="1.60.1"
        and (reported==71619 or reported=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local signature={47,52,490,0,"ffffffffffffffff",5,1,0,"It's a Secret to Everybody"}
    for i=1,9 do if field(d,i)~=signature[i] then return end end
    local work=field(d,10)
    local goals={{2,11104,1},{2,11105,1},{2,11106,1}}
    if type(work)~="table" or #work~=#goals then return end
    for i,o in ipairs(goals) do
        local v=field(work,i)
        if type(v)~="table" or #v~=3 then return end
        for j=1,3 do if field(v,j)~=o[j] then return end end
    end
    local locations=field(item,2)
    if field(item,1)~=11107 or type(locations)~="table" or next(locations)~=nil
        or field(field(AT.ForeverQuestItemOrigins,11107),q)~=2 then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    if not (absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,11107)
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.LevelGuideQuestGivers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)) then return end
    local recorded=field(AT.LevelGuideMoreOffers,q)
    if type(recorded)~="table" or #recorded~=1 then return end
    local v=field(recorded,1)
    local expected={1449,.6306,.6918,0,161504,"A Small Pack",1}
    if type(v)~="table" or #v~=#expected then return end
    for i,value in ipairs(expected) do if field(v,i)~=value then return end end
    local candidate
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,v[1])
        local area=caption(field(info,"name"))
        if area=="Un'Goro Crater" and field(info,"mapID")==v[1]
            and field(info,"parentMapID")==1414 and field(info,"mapType")==3 then
            candidate={quest=q,map=v[1],x=v[2],y=v[3],name=v[6],area=area,object=v[5],
                owner=guid,character=owner,side=side,suppliedContact=true,
                recordedAuthoredContact=true,knownQuestFaction=true}
        end
    end
    local faction=call(UnitFactionGroup,"player")
    local current=player()
    if owner~=AT.char or guid~=current or faction~=((side==1) and "Alliance" or "Horde") then return end
    data.reason="providedLinkenPackObject"
    data.objectPreview=candidate
    return true
end

-- The two recorded Sander clue pickups are ordinary world objects that
-- supply their respective clues. Their shared quest title is not authority
-- for any other stage; #136 is a real item starter and #140 is not covered.
-- https://warcrafthub.com/forever/quest/138-captain-sanders-hidden-treasure
-- https://warcrafthub.com/forever/quest/139-captain-sanders-hidden-treasure
-- https://questing.wiki/wow-forever/quests/138/
-- https://questing.wiki/wow-forever/quests/139/
local function suppliedSanderClueObject(q,row,data,side,db,item,preview)
    local itemID,expected
    if q==138 then itemID,expected=1358,{1436,.2596,.4782,0,35,"Captain's Footlocker",1}
    elseif q==139 then itemID,expected=1361,{1436,.4051,.477,0,36,"Broken Barrel",1}
    else return end
    local owner,guid=AT.char,data.owner
    if not (guid and plain(owner) and type(owner)=="table" and (side==1 or side==2)
        and call(GetLocale)=="enUS" and field(row,"title")=="Captain Sander's Hidden Treasure"
        and field(row,"level")==16 and plain(GetBuildInfo) and type(GetBuildInfo)=="function") then return end
    local ok,version,reported=pcall(GetBuildInfo)
    if not (ok and plain(version) and plain(reported) and version=="1.60.1"
        and (reported==71619 or reported=="71619")) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    local signature={10,16,40,0,"ffffffffffffffff",3,1,0,"Captain Sander's Hidden Treasure"}
    for i=1,9 do if field(d,i)~=signature[i] then return end end
    local work=field(d,10)
    if type(work)~="table" or next(work)~=nil then return end
    local locations=field(item,2)
    if field(item,1)~=itemID or type(locations)~="table" or next(locations)~=nil
        or field(field(AT.ForeverQuestItemOrigins,itemID),q)~=2 then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    if not (absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,itemID)
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.LevelGuideQuestGivers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)) then return end
    local recorded=field(AT.LevelGuideMoreOffers,q)
    if type(recorded)~="table" or #recorded~=1 then return end
    local v=field(recorded,1)
    if type(v)~="table" or #v~=#expected then return end
    for i,value in ipairs(expected) do if field(v,i)~=value then return end end
    local candidate
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,v[1])
        local area=caption(field(info,"name"))
        if area=="Westfall" and field(info,"mapID")==v[1]
            and field(info,"parentMapID")==1415 and field(info,"mapType")==3 then
            candidate={quest=q,map=v[1],x=v[2],y=v[3],name=v[6],area=area,object=v[5],
                owner=guid,character=owner,side=side,suppliedContact=true,
                recordedAuthoredContact=true,knownQuestFaction=true}
        end
    end
    local faction=call(UnitFactionGroup,"player")
    local current=player()
    if owner~=AT.char or guid~=current or faction~=((side==1) and "Alliance" or "Horde") then return end
    data.reason="providedSanderClueObject"
    data.objectPreview=candidate
    return true
end

local function suppliedLowQuestObject(q,row,data,side,preview)
    local owner,guid=AT.char,data.owner
    local sign=lowQuestObjectIdentity(q,row)
    if not (sign and guid and plain(owner) and type(owner)=="table" and (side==1 or side==2)
        and (sign[1]==0 or side==sign[1])) then return end
    local v=sign[4]
    local candidate
    if preview==true then
        local info=call(C_Map and C_Map.GetMapInfo,v[1])
        local area=caption(field(info,"name"))
        if area==sign[5] and field(info,"mapID")==v[1]
            and field(info,"parentMapID")==sign[6] and field(info,"mapType")==3 then
            candidate={quest=q,map=v[1],x=v[2],y=v[3],name=v[6],area=area,object=v[5],
                owner=guid,character=owner,side=side,suppliedContact=true,
                recordedAuthoredContact=true,knownQuestFaction=true}
        end
    end
    if lowQuestObjectIdentity(q,row)~=sign then return end
    local faction=call(UnitFactionGroup,"player")
    local current=player()
    if not plain(AT.char) or not rawequal(owner,AT.char) or guid~=current
        or faction~=((side==1) and "Alliance" or "Horde") then return end
    data.reason="providedLowQuestObject"
    data.objectPreview=candidate
    return true
end

-- The raw associated-item rows for these two Linken stages describe
-- supplies received from the ordinary quest giver, not items that begin
-- quests. Exact source identity and no competing starter/contact witness.
-- https://warcrafthub.com/forever/quest/4005-aquementas
-- https://questing.wiki/wow-forever/quests/4005/
-- https://warcrafthub.com/forever/quest/3961-linkens-adventure
-- https://questing.wiki/wow-forever/quests/3961/
local function suppliedLinkenStage(q,row,data,side,db,item)
    local title,itemID,prior,reason
    local level,signature,goals=54
    if q==4005 then title,itemID,prior,reason="Aquementas",11617,4084,"providedLinkenSupplies"
    elseif q==3961 then title,itemID,prior,reason="Linken's Adventure",11522,4005,"providedLinkenTotem"
    -- These four roles are identity-only evidence. They do not create a
    -- paid prerequisite, NPC offer or world-object marker.
    -- https://warcrafthub.com/forever/quest/3912-meet-at-the-grave
    -- https://questing.wiki/wow-forever/quests/3912/
    -- https://warcrafthub.com/forever/quest/3913-a-grave-situation
    -- https://questing.wiki/wow-forever/quests/3913/
    -- https://warcrafthub.com/forever/quest/3914-linkens-sword
    -- https://questing.wiki/wow-forever/quests/3914/
    -- https://warcrafthub.com/forever/quest/3962-its-dangerous-to-go-alone
    -- https://questing.wiki/wow-forever/quests/3962/
    elseif q==3912 then
        title,itemID,level,reason="Meet at the Grave",11136,52,"providedLinkenDonovaSword"
        signature,goals={47,52,490,0,"ffffffffffffffff",5,1,0,title},{{1,271897,1}}
    elseif q==3913 then
        title,itemID,level,reason="A Grave Situation",11136,52,"providedLinkenGaeriyanSword"
        signature,goals={47,52,490,0,"ffffffffffffffff",3,1,0,title},{{2,11136,1}}
    elseif q==3914 then
        title,itemID,level,reason="Linken's Sword",11162,52,"providedLinkenGravestone"
        signature,goals={47,52,490,0,"ffffffffffffffff",5,1,0,title},{{2,11162,1}}
    elseif q==3962 then
        title,itemID,level,reason="It's Dangerous to Go Alone",11522,56,"providedLinkenFinalTotem"
        signature,goals={47,56,490,1,"ffffffffffffffff",6,1,0,title},{{1,9376,1},{2,11179,1},{2,11522,1}}
    else return end
    local owner,guid=AT.char,data.owner
    if not (guid and plain(owner) and type(owner)=="table" and (side==1 or side==2)
        and call(GetLocale)=="enUS" and field(row,"title")==title and field(row,"level")==level) then return end
    local d=field(AT.ForeverLevelGuideQuests,q)
    if prior then
        if call(AT.GetLevelGuideHighQuestPrior,q,d,71619,side)~=prior then return end
    else
        if not plain(GetBuildInfo) or type(GetBuildInfo)~="function" then return end
        local ok,version,reported=pcall(GetBuildInfo)
        if not (ok and plain(version) and plain(reported) and version=="1.60.1"
            and (reported==71619 or reported=="71619")) then return end
        for i=1,9 do if field(d,i)~=signature[i] then return end end
        local work=field(d,10)
        if type(work)~="table" or #work~=#goals then return end
        for i,o in ipairs(goals) do
            local v=field(work,i)
            if type(v)~="table" or #v~=3 then return end
            for j=1,3 do if field(v,j)~=o[j] then return end end
        end
    end
    local sources=field(item,2)
    if field(item,1)~=itemID or type(sources)~="table" or next(sources)~=nil
        or field(field(AT.ForeverQuestItemOrigins,itemID),q)~=2 then return end
    local function absent(t,k)
        return plain(t) and type(t)=="table" and plain(t[k]) and t[k]==nil
    end
    if not (absent(item,3) and absent(field(db,"ItemStarterWitnesses"),q)
        and absent(AT.LiveOnlyItemStarterWitnesses,itemID)
        and absent(AT.LevelGuideWorldStartAreas,q) and absent(field(db,"QuestSearchTradeCampEvidence"),q)
        and absent(AT.LevelGuideQuestGivers,q) and absent(AT.LevelGuideMoreOffers,q)
        and absent(field(db,"Starts"),q) and absent(field(db,"ClassicStarts"),q)
        and absent(AT.ForeverObservedOfferContacts,q) and absent(AT.ForeverSourceLinkedQuestStarters,q)) then return end
    local faction=call(UnitFactionGroup,"player")
    local current=player()
    if owner~=AT.char or guid~=current or faction~=((side==1) and "Alliance" or "Horde") then return end
    data.reason=reason
    return true
end

function AT.GetLevelGuideQuestSearchGivers(q,includeObject,includeRecordedContact,capturedWitness)
    local row=id(q) and build().byID[q]
    if not row then return end
    local previewMap=row.previewMap
    local label=chart(previewMap)
    local data={options={},previewMap=label and previewMap or nil,previewName=label,owner=player()}
    if row.source=="internal" then data.reason="internal";data.previewMap=nil;return data end
    local f=call(UnitFactionGroup,"player")
    local side=f=="Alliance" and 1 or f=="Horde" and 2
    if not (data.owner and side) then data.reason="character";return data end
    local db=AT.NQTDB or {}
    local camp=field(db.QuestSearchTradeCampEvidence,q)
    local campSide=field(camp,1)
    local compatible=allows(q,side,nil,true)
    if compatible~=true or campSide and campSide~=side then
        local exactObject=compatible==false and lowQuestObjectIdentity(q,row)
        data.reason=exactObject and exactObject[1]==1 and side==2 and "restrictedAllianceFaction"
            or exactObject and exactObject[1]==2 and side==1 and "restrictedFaction"
            or (compatible==false or campSide and campSide~=side) and "restricted" or "character"
        return data
    end

    local item=field(AT.LevelGuideItemStarts,q)
    if suppliedElwynnContact(q,row,data,side,db,item,includeObject) then return data end
    if suppliedBadlandsContact(q,row,data,side,db,item,includeObject) then return data end
    if suppliedCurrentNPCContact(q,row,data,side,db,item,includeObject) then return data end
    if suppliedRecordedNPCContact(q,row,data,side,db,item,includeObject) then return data end
    if suppliedScarletDeliveryContact(q,row,data,side,db,item,includeObject) then return data end
    if suppliedWinterfallLog(q,row,data,db,item) then return data end
    if suppliedLinkenPackObject(q,row,data,side,db,item,includeObject) then return data end
    if suppliedSanderClueObject(q,row,data,side,db,item,includeObject) then return data end
    if suppliedLowQuestObject(q,row,data,side,includeObject) then return data end
    if suppliedLinkenStage(q,row,data,side,db,item) then return data end
    if isSuppliedShoreObject(q,row,data,side,db,item) then
        data.reason="object"
        return data -- No map pin, coordinates, or current-offer authority.
    end
    if item or field(db.ItemStarterWitnesses,q) or field(camp,2) then
        data.reason="item"
        if includeObject==true then
            data.npcOfferPreview=recordedNpcDespiteItem(q,row,side,data.owner,db,camp,item)
            if not data.npcOfferPreview then previewDungeonOffer(q,row,data) end
            if not data.npcOfferPreview then
                local contact=AT.GetCurrentQuestSearchOfferPreview(q)
                if contact and contact.item then data.npcOfferPreview=contact;data.itemRoleUnknown=true end
            end
        end
        return data
    end
    local items=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q] or {}
    local extra=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q] or {}
    local authored=db.Starts and db.Starts[q] or {}
    local opposing={}
    for _,src in ipairs({items,extra,authored}) do
        for _,r in ipairs(src) do
            if r[4]==3-side and (r[7]==nil or r[7]==0) and id(r[5]) then opposing[r[5]]=true end
        end
    end
    local object,other,invalid,noCurrentOffer
    local function offer(r,provenance)
        local map,x,y,sideOf,npc,name,kind=unpack(r)
        if sideOf~=0 and sideOf~=side then
            if sideOf==3-side then other=true end
            return
        end
        if kind==1 then object=true;return end
        local reviewed=reviewedObjectStarts[q]
        if reviewed and npc==reviewed[1] then invalid=true;return end
        if kind~=0 and kind~=nil or not id(npc) or not caption(name) or not coords(x,y) then return end
        if sideOf==0 and opposing[npc] then other=true;return end
        local area=chart(map)
        if not area then invalid=true;return end
        for _,g in ipairs(data.options) do
            -- Repeated or translated captures of the same actor at the
            -- same spot are one choice. Keep genuinely distinct locations.
            if g.map==map and g.npc==npc and math.abs(x-g.x)+math.abs(y-g.y)<=.004 then return end
        end
        data.options[#data.options+1]={map=map,x=x,y=y,npc=npc,name=name,area=area,source=provenance}
    end
    for _,src in ipairs({items,extra,authored}) do
        for _,r in ipairs(src) do offer(r,"recorded") end
    end
    if #data.options==0 and not (other or object or invalid or field(AT.LevelGuideWorldStartAreas,q)) then
        local linked=call(AT.GetLevelGuideSourceLinkedStarter,q,side)
        if linked then offer({linked[2],linked[7],linked[8],side,linked[1],linked[4],0},"recorded") end
        local contact=field(camp,3)
        if #data.options==0 and contact then offer(contact,"recorded") end
        if #data.options==0 then
            local native
            local witness=nativeContactWitness(q,row,side)
            local current,contact=currentContactWitness(q)
            if current and not witness then
                witness=current
                data.currentRecordedContact=contact
                -- The native chart is the only pickup authority. It may
                -- differ from a quest's catalogue category.
                data.previewMap,data.previewName=contact.map,contact.area
            end
            if witness and (not capturedWitness or rawequal(witness,capturedWitness)) then
                local matches=call(C_QuestLog and C_QuestLog.GetQuestsOnMap,witness[2])
                if not (capturedWitness or current==witness) or completeNativeContactPacket(matches) then
                    native,noCurrentOffer=matchNativeContact(q,witness,matches,(includeObject==true or includeRecordedContact==true)
                        and recordedMissingSearchContacts[q]~=nil)
                end
                if native then
                    offer(native,"current")
                    if current==witness and #data.options==1 then data.options[1].capturedWitness=witness end
                    if includeObject==true and #data.options==1 and data.previewMap==witness[2] then data.nativePOIWitness=witness end
                elseif includeObject==true and (noCurrentOffer==true or current==witness) and data.previewMap==witness[2] then data.nativePOIWitness=witness end
            end
        end
    end
    table.sort(data.options,function(a,b)
        if a.area~=b.area then return a.area<b.area end
        if a.map~=b.map then return a.map<b.map end
        if a.name~=b.name then return a.name<b.name end
        if a.npc~=b.npc then return a.npc<b.npc end
        if a.x~=b.x then return a.x<b.x end
        return a.y<b.y
    end)
    if #data.options==0 then
        data.reason=(object or field(AT.LevelGuideWorldStartAreas,q)) and "object" or other and "faction"
            or invalid and "chart" or "missing"
    end
    if includeObject==true and data.reason=="object" and object
        and not (other or invalid or field(AT.LevelGuideWorldStartAreas,q)) then
        data.objectPreview=recordedObjectStart(q,row,side,data.owner,items,extra,authored)
    end
    if q==2861 and includeObject==true and data.reason=="faction" and camp==nil then
        -- A current Alliance contact was observed independently of the
        -- old Horde trainers. Show a passive map preview only, never turn
        -- a recorded contact into a native offer or an automatic pin.
        local npc=AT.GetCurrentQuestSearchOfferPreview(q)
        if npc and npc.previewOnly==true and npc.side==side and npc.actor==5497 then
            data.reason="missing";data.npcOfferPreview=npc
        end
    end
    if (includeObject==true or includeRecordedContact==true) and data.reason=="missing" and camp==nil then
        if not data.npcOfferPreview then
            data.recordedMissingContact=recordedMissingSearchContact(q,row,side,data.owner,db,noCurrentOffer)
        end
        if includeObject==true and not data.recordedMissingContact and not data.npcOfferPreview then
            previewDungeonOffer(q,row,data)
            if not data.npcOfferPreview then
                local contact=AT.GetCurrentQuestSearchOfferPreview(q)
                if contact and not contact.item then data.npcOfferPreview=contact end
            end
            if not data.npcOfferPreview then
                local npc=AT.GetCurrentQuestSearchPassiveOffer(q,false)
                if npc then data.npcOfferPreview=npc
                else
                    local object=AT.GetCurrentQuestSearchPassiveOffer(q,true)
                    if object then data.reason="object";data.objectPreview=object end
                end
            end
        end
    end
    return data
end
end

local readSearchSnapshot
function AT.GetLevelGuideQuestSearchSnapshot(...)
    if AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed(true) then
        return readSearchSnapshot(...)
    end
    local result=AT.GuideFlightSnapshot and AT.GuideFlightSnapshot()
    if result then
        if not result.flightProgress then result.flightProgress=readSearchSnapshot(nil,nil,nil,nil,true) end
        return result.flightProgress
    end
end
readSearchSnapshot=function(keyboardFirst,keyboardSecond,keyboardTitle,reopened,visibleSearchRows)
    local keyboard=id(keyboardFirst) and id(keyboardSecond) and keyboardFirst~=keyboardSecond
        and caption(keyboardTitle)
    local keyboardID,keyboardAmbiguous
    local guid=player()
    if not guid then return {logged={},completed={},status={}} end
    if ownerKey~=guid or ownerRef~=AT.char then ownerKey,ownerRef,turnInEvidence=guid,AT.char,{} end
    local q=C_QuestLog
    local ok,paid,bulk=pcall(AT.ReadLevelGuideQuestSearchHistory)
    if not ok or not plain(paid) then paid,bulk=nil,nil end
    local holdWitness=type(paid)=="table" and plain(bulk) and bulk==true
    local active,list={}
    local buildOK,version,buildID=pcall(GetBuildInfo)
    local currentTitles=buildOK and plain(version) and plain(buildID) and version=="1.60.1"
        and (buildID==71619 or buildID=="71619") and {} or nil
    local currentRewardRows=currentTitles and {} or nil
    if type(paid)~="table" then
        paid={};list=call(q and q.GetAllCompletedQuestIDs)
        holdWitness=type(list)=="table"
    end
    if type(list)=="table" then
        for k,v in pairs(list) do
            if id(k) and id(v) then paid[v]=true
            elseif id(k) and plain(v) and type(v)=="boolean" then
                if v then paid[k]=true end
            else
                -- Match the primary modern completion reader. Valid
                -- positives survive; omissions from a partial packet
                -- do not prove the rest of the catalogue is unpaid.
                holdWitness=false
            end
        end
    end
    -- This one-show proof uses the native bulk sample, not the session or
    -- saved flags merged into ordinary Search progress.
    local ID=reopened and reopened.id
    local bulkPaid=id(ID) and holdWitness and field(paid,ID)==true
    local fuzzy=reopened and reopened.fuzzy
    local nativeMatches
    if id(ID) and holdWitness and fuzzy and type(fuzzy.ids)=="table" and #fuzzy.ids>=1
        and #fuzzy.ids<=8 and (bulkPaid or #fuzzy.ids>1) and type(fuzzy.done)=="table" then
        nativeMatches={}
        for i,q in ipairs(fuzzy.ids) do nativeMatches[i]=field(paid,q)==true end
    end
    for k in pairs(turnInEvidence) do paid[k]=true end
    local count,total
    local getCount=q and q.GetNumQuestLogEntries
    if plain(getCount) and type(getCount)=="function" then
        local ok,shown,all=pcall(getCount)
        if ok and plain(shown) then count=shown end
        if ok and plain(all) then total=all end
    end
    local logComplete=type(count)=="number" and count>=0 and count<=1000 and count%1==0
    local hiddenLogged
    local collapsed,typedRows,shownQuests=false,true,0
    local strictlyVisible=true
    -- No separate read: collect the exact native title/index only when
    -- this is the visible Search list's normal bounded log sample.
    local indexedSearchRows=visibleSearchRows==true and type(total)=="number"
        and total>=1 and total<=64 and total%1==0 and {} or nil
    -- The whole log need not be expanded to prove one ordinary visible
    -- row. Keep duplicate detection separate from the strict keyboard
    -- receipt, including an explicitly hidden copy of the same ID.
    local searchSeen,searchDuplicate
    if indexedSearchRows then searchSeen,searchDuplicate={},{} end
    local singleIndexedRepeatGap
    if type(count)=="number" and count>=0 and count<=1000 then
        for idx=1,math.floor(count) do
            local row
            if visibleSearchRows==true and count==1 and total==1 then
                -- Keep the existing one native read. A returned nil is
                -- distinct from a failed call or a protected result.
                local getInfo=field(q,"GetInfo")
                if type(getInfo)=="function" then
                    local ok,value=pcall(getInfo,idx)
                    if ok and plain(value) then
                        row=value
                        singleIndexedRepeatGap=value==nil
                    end
                end
            else row=call(q and q.GetInfo,idx) end
            local n=field(row,"questID")
            local header,hidden=field(row,"isHeader"),field(row,"isHidden")
            if searchSeen and id(n) and header~=true then
                if searchSeen[n] then searchDuplicate[n]=true end
                searchSeen[n]=true
            end
            if header==true then
                local fold=field(row,"isCollapsed")
                if fold==true then collapsed=true end
                if fold~=false then strictlyVisible=false end
            elseif header==false and id(n) then
                if hidden~=false or active[n]~=nil then strictlyVisible=false end
                shownQuests=shownQuests+1
            else typedRows=false end
            if header~=true then
                if not id(n) then logComplete=false
                elseif hidden==true then
                    hiddenLogged=hiddenLogged or {}
                    hiddenLogged[n]=true
                end
            end
            if id(n) and header~=true and hidden~=true then
                if currentTitles then
                    local title=caption(field(row,"title"))
                    -- The already-read native title can reject a contradictory
                    -- identity for a current supplemental catalogue row. Do not
                    -- query another log index or expand the native log scan.
                    if currentTitles[n]~=nil then currentTitles[n]=false else currentTitles[n]=title or false end
                    local level=field(row,"level")
                    if currentRewardRows[n]~=nil then currentRewardRows[n]=false
                    else
                        currentRewardRows[n]=header==false and hidden==false and field(row,"isTask")==false
                            and field(row,"questLogIndex")==idx and title and id(level) and level<=100
                            and {title=title,level=level} or false
                    end
                end
                local done=call(q and q.ReadyForTurnIn,n)
                local bit=field(row,"isComplete")
                local failed=bit==-1 or field(row,"isFailed")==true or call(q and q.IsFailed,n)==true
                active[n]=failed and "failed" or call(q and q.IsQuestDisabledForSession,n)==true and "unavailable"
                    or (done==true or done~=false and (bit==true or bit==1)) and "ready" or "in_progress"
                if indexedSearchRows and shownQuests<=total and header==false and hidden==false
                    and field(row,"isTask")==false and field(row,"questLogIndex")==idx then
                    -- The exact indexed ID/title may label a failed quest
                    -- too. Keyboard selection still rejects failed rows.
                    indexedSearchRows[n]=caption(field(row,"title"))
                end
            end
            if keyboard and (n==keyboardFirst or n==keyboardSecond) then
                if keyboardID or header~=false or field(row,"isHidden")~=false
                    or field(row,"isTask")~=false or field(row,"questLogIndex")~=idx
                    or field(row,"title")~=keyboardTitle or not active[n] or active[n]=="failed" or active[n]=="unavailable"
                    or paid[n]==true or field(field(AT.char,"levelGuideTurnIns"),n)==true then
                    keyboardAmbiguous=true
                else keyboardID=n end
            end
        end
    end
    -- This is a one-click tie-break only. Do not extend the public history
    -- snapshot or treat a collapsed, partial or duplicate log as unique.
    local keyboardChoice=keyboardID and not keyboardAmbiguous and logComplete and typedRows
        and not collapsed and total==shownQuests and keyboardID or nil
    local collapsedLogGap=logComplete and typedRows and collapsed and type(total)=="number"
        and total>shownQuests and total<=1000 and total%1==0
    local snapshot={guid=guid,owner=AT.char,logged=active,completed=paid,status={},historyAvailable=holdWitness,logComplete=logComplete,
        hiddenLogged=hiddenLogged,current71619Titles=currentTitles,current71619RewardRows=currentRewardRows,
        collapsedLogGap=collapsedLogGap or nil,
        singleIndexedRepeatGap=singleIndexedRepeatGap or nil,
        typedOpenLog=logComplete and typedRows and strictlyVisible and total==shownQuests or nil}
    if snapshot.typedOpenLog then snapshot.indexedSearchRows=indexedSearchRows end
    -- An unrelated collapsed category or unavailable bulk completion
    -- packet is not evidence that an exact visible held row disappeared.
    -- On those partial snapshots only, corroborate the indexed rows
    -- with the positive native held API. No hidden or catalogue scan;
    -- at most the existing <=64 visible quest IDs, once per snapshot.
    -- This receipt labels current presence only, never completion or
    -- a keyboard selection, and known historical payment still wins.
    if indexedSearchRows and logComplete and typedRows and shownQuests<=total
        and not (snapshot.typedOpenLog and holdWitness) then
        local heldReader=field(q,"IsOnQuest")
        local receipt,saved={},field(snapshot.owner,"levelGuideTurnIns")
        if type(heldReader)=="function" then
            for n,title in pairs(indexedSearchRows) do
                if not (searchDuplicate[n] or field(hiddenLogged,n)==true or paid[n]==true
                    or field(saved,n)==true) and active[n] and call(heldReader,n)==true then receipt[n]=title end
            end
            if rawequal(q,C_QuestLog) and rawequal(heldReader,field(q,"IsOnQuest"))
                and rawequal(snapshot.owner,AT.char) and player()==guid then snapshot.indexedSearchHeld=receipt end
        end
    end
    if (bulkPaid or nativeMatches) and logComplete and typedRows and not collapsed and total==shownQuests
        and active[ID]==nil and field(hiddenLogged,ID)~=true then
        local book=searchEarnedLedger(AT.char,guid)
        if bulkPaid then
            reopened.paid=true
            local amount=book and field(book.byQuest,ID)
            if type(amount)=="number" and amount>=0 and amount<2147483648 and amount%1==0 then
                reopened.earned=amount
            end
        end
        -- The aggregate belongs to the drawn filter, not its selected quest.
        if nativeMatches and snapshot.typedOpenLog then
            local complete,recorded,actual,done=0,0,0,{}
            local ambiguous
            local saved=field(AT.char,"levelGuideTurnIns")
            for i,q in ipairs(fuzzy.ids) do
                local native=nativeMatches[i]
                local held=active[q]~=nil
                local award=book and field(book.byQuest,q)
                local known=type(award)=="number" and award>=0 and award<2147483648 and award%1==0
                if (native and held) or (not native and (fuzzy.done[i] or known
                    or not held and (field(paid,q)==true or field(saved,q)==true))) then
                    ambiguous=true;break -- never use just the selected quest
                end
                done[i]=native
                if native then
                    complete=complete+1
                    if known then recorded,actual=recorded+1,actual+award end
                end
            end
            if not ambiguous and complete>fuzzy.completed then
                reopened.aggregate={done=done,earned={completed=complete,recorded=recorded,xp=actual}}
            end
        end
    end
    if keyboardChoice then return snapshot,keyboardChoice end
    return snapshot
end
function AT.NoteLevelGuideQuestSearchTurnIn(q)
    local guid=player()
    if not guid or not id(q) then return end
    if ownerKey~=guid or ownerRef~=AT.char then ownerKey,ownerRef,turnInEvidence=guid,AT.char,{} end
    turnInEvidence[q]=true
end
-- A completion flag never tells us what XP the character was paid. Persist
-- only native one-time turn-in XP, including explicit zero. This uses the
-- already registered Guide lifecycle events, even before creating its window.
do
    local limit=8192 -- more than the current playable catalog; no eviction or replay writes
    searchEarnedLedger=function(owner,guid)
        local book=field(owner,"levelGuideSearchEarned")
        if field(book,"version")==1 and field(book,"guid")==guid
            and type(field(book,"byQuest"))=="table" then return book end
    end
    local function actual(v)
        return plain(v) and type(v)=="number" and v>=0 and v<2147483648 and v%1==0
    end
    function AT.RecordLevelGuideQuestSearchEarnedXP(q,xp)
        local owner,guid=AT.char,player()
        if not (type(owner)=="table" and plain(owner) and guid and type(AT.db)=="table"
            and field(AT.db,"enabled")~=false and id(q) and actual(xp)) then return end
        local log=C_QuestLog
        if call(log and log.IsRepeatableQuest,q)~=false then return end
        local replay=field(log,"IsQuestReplayable")
        if type(replay)=="function" and call(replay,q)~=false then return end
        local book=searchEarnedLedger(owner,guid)
        if not book then
            -- Never reuse or overwrite a saved ledger held under another
            -- character identity, even if this owner table is still loaded.
            if field(owner,"levelGuideSearchEarned")~=nil then return end
            book={version=1,guid=guid,byQuest={},count=0}
            owner.levelGuideSearchEarned=book
        end
        local count=field(book,"count")
        if not (actual(count) and count<limit and field(book.byQuest,q)==nil) then return end
        book.byQuest[q]=xp
        book.count=count+1
        return true -- this callback just recorded a new, verified one-time turn-in
    end
    function AT.HasSettledLevelFilterPayment(q,owner,guid,snapshot)
        -- The filter contained no prior payment for this held quest. Only
        -- its new one-time ledger entry and a complete, current log sample
        -- can advance the history-only receipt, never a forecast.
        if not (id(q) and owner==AT.char and owner==ownerRef and guid==ownerKey
            and field(snapshot,"owner")==owner and field(snapshot,"guid")==guid
            and field(snapshot,"logComplete")==true and field(field(snapshot,"logged"),q)==nil
            and field(field(snapshot,"hiddenLogged"),q)~=true and turnInEvidence[q]==true) then return end
        local book=searchEarnedLedger(owner,guid)
        local xp=book and field(book.byQuest,q)
        if actual(xp) then return true,xp end
    end
    function AT.ReadLevelGuideQuestSearchFilterPayment(q,owner,guid)
        if not (id(q) and owner==AT.char and owner==ownerRef and guid==ownerKey
            and player()==guid and turnInEvidence[q]==true) then return end
        local log=C_QuestLog
        if call(log and log.IsOnQuest,q)~=false or call(log and log.IsRepeatableQuest,q)~=false then return end
        local replay=field(log,"IsQuestReplayable")
        if type(replay)=="function" and call(replay,q)~=false then return end
        local book=searchEarnedLedger(owner,guid)
        local xp=book and field(book.byQuest,q)
        return true,actual(xp) and xp or nil
    end
    function AT.SummarizeLevelGuideQuestSearchEarned(rows,snapshot,visibleDungeonEarned,searchChainPaid,checkpoint)
        if type(rows)~="table" or not plain(rows) or not searchSnapshotValid(snapshot) then return end
        local result={xp=0,recorded=0,completed=0,partial=false,total=0}
        local book=searchEarnedLedger(snapshot.owner,snapshot.guid)
        local chainPaid=searchChainPaid==true and #rows<=256 and field(snapshot,"typedOpenLog")==true
            and field(snapshot,"historyAvailable")==true and book
        local indexed=build().byID
        local seen={}
        for _,row in ipairs(rows) do
            if checkpoint then checkpoint() end
            local q=field(row,"id") or row
            local entry=id(q) and indexed[q]
            if entry and entry.source~="internal" and not seen[q] then
                seen[q]=true
                result.total=result.total+1
                local xp=book and field(book.byQuest,q)
                local state=searchListProgress(q,snapshot,false)
                -- An admitted paid event is its own completion witness,
                -- even if the client hasn't synced the flag yet.
                if actual(xp) then
                    result.xp,result.recorded=result.xp+xp,result.recorded+1
                    result.completed=result.completed+1
                    -- The headline still counts independently admitted payments.
                    -- A row label needs the same settled, unheld catalog step.
                    if chainPaid and state=="completed" and field(row,"source")=="catalog"
                        and field(entry,"source")=="catalog" and field(row,"status")=="completed"
                        and field(snapshot.completed,q)==true and field(snapshot.logged,q)==nil
                        and field(field(snapshot,"hiddenLogged"),q)~=true then
                        result.chainPaid=result.chainPaid or {}
                        result.chainPaid[q]=xp
                    end
                elseif state=="completed" then
                    result.completed=result.completed+1
                elseif state=="unknown" then
                    result.partial=true
                end
            end
        end
        -- Dungeon Browse may ask this same owned read for the amounts of
        -- other completed nodes on its current page. Never change totals,
        -- prepare forecasts, ask the log again or reuse a different book.
        local candidates=book and field(visibleDungeonEarned,"candidates")
        local out=candidates and field(visibleDungeonEarned,"amounts")
        if book and field(snapshot,"typedOpenLog")==true and field(snapshot,"historyAvailable")==true
            and type(candidates)=="table" and #candidates<=12 and type(out)=="table" then
            for _,node in ipairs(candidates) do
                local q=field(node,"id")
                local entry=id(q) and indexed[q]
                if entry and field(entry,"source")=="catalog" and field(node,"source")=="catalog"
                    and field(entry,"title")==field(node,"title") and field(node,"status")=="completed"
                    and field(snapshot.completed,q)==true and field(snapshot.logged,q)==nil
                    and field(field(snapshot,"hiddenLogged"),q)~=true then
                    local amount=field(book.byQuest,q)
                    if actual(amount) and amount>0 then out[q]=amount end
                end
            end
        end
        return result
    end
end
-- One visible held row can prove a changed phase before the stock quest
-- log emits its update. Never turn unreadable/secret responses into a
-- recovery. This is a read-only exact indexed witness, not a catalogue scan.
-- A current-build supplemental row has independent exact catalog
-- identity even without leveling/terrain evidence. This authorizes only
-- the existing read-only visible phase verifier, never a map destination.
function AT.IsVisibleQuestSearchCatalogIdentity(q,title)
    if not (id(q) and caption(title)) then return false end
    local catalog=field(AT.ForeverLevelGuideQuests,q)
    if field(catalog,9)==title then return true end
    local row=build().byID[q]
    local ok,version,build=pcall(GetBuildInfo)
    local current=field(AT.QuestSearchCurrent71542,q)==title
        or ok and plain(version) and plain(build) and version=="1.60.1"
            and (build=="71619" or build==71619) and field(AT.QuestSearchCurrent71619,q)==title
    return current and row and row.source=="catalog" and row.title==title or false
end
function AT.ReadVisibleQuestSearchHeldPhase(q,title,snapshot,allowAcquire,acceptKnownCompletion)
    local owner,guid=AT.char,player()
    local oldHeld=field(field(snapshot,"logged"),q)
    if not (AT.IsVisibleQuestSearchCatalogIdentity(q,title) and plain(snapshot) and type(snapshot)=="table"
        and plain(owner) and type(owner)=="table" and snapshot.owner==owner and snapshot.guid==guid and guid
        and not field(snapshot.hiddenLogged,q)
        and (oldHeld or allowAcquire==true
            and field(snapshot.completed,q)~=true
            and (field(snapshot.status,q)~="completed" or acceptKnownCompletion==true)
            and field(field(owner,"levelGuideTurnIns"),q)~=true)) then return end
    local api=C_QuestLog
    local indexReader,infoReader,heldReader=api and api.GetLogIndexForQuestID,api and api.GetInfo,api and api.IsOnQuest
    local failedReader,disabledReader,readyReader=api and api.IsFailed,api and api.IsQuestDisabledForSession,api and api.ReadyForTurnIn
    local held=call(heldReader,q)
    -- A focused, already visible unheld catalog row can also receive a
    -- late one-time completion flag after the readable bulk packet. It
    -- must still be unheld in a fully typed log, with an exact absent
    -- native index. This is history evidence, not a turn-in reward.
    local unheldCompletion=not oldHeld and allowAcquire==true
        and snapshot.typedOpenLog==true and snapshot.historyAvailable==true
    if held==false and (oldHeld or unheldCompletion) and type(indexReader)=="function"
        and (snapshot.typedOpenLog==true or field(snapshot.indexedSearchHeld,q)==title) then
        local priorTitle=field(snapshot.indexedSearchRows,q)
        if priorTitle and priorTitle~=title then return end
        local flagReader,repeatReader,replayReader=api.IsQuestFlaggedCompleted,api.IsRepeatableQuest,api.IsQuestReplayable
        -- For an unheld row do not ask for an index repeatedly when the
        -- ordinary native one-time flag has not changed.
        local flag
        if unheldCompletion then
            flag=call(flagReader,q)
            if flag~=true or call(failedReader,q)~=false then return end
        end
        local ok,index=pcall(indexReader,q)
        if not ok or not plain(index) or index~=nil and index~=0 then return end
        if oldHeld then flag=call(flagReader,q) end
        local phase
        if flag==false and oldHeld then phase="not_completed"
        elseif flag==true and call(repeatReader,q)==false
            and (not replayReader or call(replayReader,q)==false) then phase="completed" end
        if phase and api==C_QuestLog and indexReader==api.GetLogIndexForQuestID
            and heldReader==api.IsOnQuest and flagReader==api.IsQuestFlaggedCompleted
            and repeatReader==api.IsRepeatableQuest and replayReader==api.IsQuestReplayable
            and (not unheldCompletion or failedReader==api.IsFailed)
            and owner==AT.char and guid==player() then return phase end
        return
    end
    if held~=true then return end
    local index=call(indexReader,q)
    local row=id(index) and index<=1000 and call(infoReader,index)
    if not (field(row,"questID")==q and field(row,"title")==title and field(row,"isHeader")==false
        and field(row,"isHidden")==false and field(row,"isTask")==false
        and (field(row,"questLogIndex")==nil or field(row,"questLogIndex")==index)) then return end
    local countReader
    if not oldHeld then
        -- A newly accepted row must be in the ordinary visible log range.
        -- Never enlarge/expand a collapsed log or manufacture an active row.
        countReader=api.GetNumQuestLogEntries
        local shown=call(countReader)
        if type(shown)~="number" or shown%1~=0 or shown<index or shown>1000
            or field(row,"questLogIndex")~=index then return end
    end
    local failed,disabled,ready=call(failedReader,q),call(disabledReader,q),call(readyReader,q)
    local bit=field(row,"isComplete")
    local phase
    if failed==true or bit==-1 or field(row,"isFailed")==true then phase="failed"
    elseif failed==false and disabled==true then phase="unavailable"
    elseif failed==false and disabled==false and ready==true then phase="ready"
    elseif failed==false and disabled==false and ready==false and bit~=true and bit~=1 then phase="in_progress" end
    if phase and api==C_QuestLog and indexReader==api.GetLogIndexForQuestID and infoReader==api.GetInfo
        and heldReader==api.IsOnQuest and failedReader==api.IsFailed and disabledReader==api.IsQuestDisabledForSession
        and readyReader==api.ReadyForTurnIn and (not countReader or countReader==api.GetNumQuestLogEntries)
        and owner==AT.char and guid==player() then return phase end
end

-- This native one-time completed flag is session evidence for the
-- completion count even if the bulk completion packet is delayed.
-- It supplies no actual reward, never writes the earned-XP ledger, and
-- is not recorded for an invented/ambiguous departure or repeat.
function AT.ConfirmVisibleQuestSearchCompletion(q,title,snapshot,allowUnheld,acceptKnownCompletion)
    local owner,guid=AT.char,player()
    if not guid or field(snapshot,"owner")~=owner or field(snapshot,"guid")~=guid
        or AT.ReadVisibleQuestSearchHeldPhase(q,title,snapshot,allowUnheld==true,acceptKnownCompletion==true)~="completed"
        or owner~=AT.char or guid~=player() then return false end
    if ownerKey~=guid or ownerRef~=owner then ownerKey,ownerRef,turnInEvidence=guid,owner,{} end
    turnInEvidence[q]=true
    return true
end

local function progress(q,s,reopened)
    if not s then return "unknown" end
    local active=s.logged[q]
    if active then
        local expected=field(AT.QuestSearchCurrent71619,q)
        if expected and s.current71619Titles and s.current71619Titles[q]~=expected then return "unknown" end
        return active
    end
    -- If the log index is temporarily incomplete, a positive native exact
    -- held witness still takes precedence over old completion history.
    local api=C_QuestLog
    local held=call(api and api.IsOnQuest,q)
    if reopened and held==false then reopened.unheld=(reopened.unheld or 0)+1 end
    if held==true then
        if call(api.IsFailed,q)==true then return "failed" end
        if call(api.IsQuestDisabledForSession,q)==true then return "unavailable" end
        return call(api.ReadyForTurnIn,q)==true and "ready" or "in_progress"
    end
    if s.completed[q] or field(field(s.owner,"levelGuideTurnIns"),q)==true then return "completed" end
    local cached=s.status[q]
    if cached then return cached end
    local fn=AT.ReadLevelGuideQuestSearchFlag or C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    local yes=call(fn,q)
    if yes==nil then yes=call(_G.IsQuestFlaggedCompleted,q) end
    local state=yes==true and "completed" or yes==false and "not_completed" or "unknown"
    s.status[q]=state
    return state
end
searchSnapshotValid=function(s)
    return plain(s) and type(s)=="table" and field(s,"guid") and player()==s.guid
        and s.owner==AT.char and type(s.logged)=="table" and type(s.completed)=="table" and type(s.status)=="table"
end
searchListProgress=function(q,s,allowFlag)
    local active=s.logged[q]
    if active then
        local expected=field(AT.QuestSearchCurrent71619,q)
        if expected and s.current71619Titles and s.current71619Titles[q]~=expected then return "unknown" end
        return active
    end
    if s.completed[q] or field(field(s.owner,"levelGuideTurnIns"),q)==true then return "completed" end
    local cached=s.status[q]
    if cached then return cached end
    if s.historyAvailable==true then return "not_completed" end
    return allowFlag and progress(q,s) or "unknown"
end

local function legacyEdgeOrder(a,b)
    if a.from~=b.from then return a.from<b.from end
    if a.to~=b.to then return a.to<b.to end
    return a.kind<b.kind
end
local function edgeOrder(a,b)
    if a.from==b.from and a.to==b.to and a.kind==b.kind then
        return tostring(a.group or "")<tostring(b.group or "")
    end
    return legacyEdgeOrder(a,b)
end

local function searchChain(q,snapshot,focused,reopened)
    if not id(q) then return end
    local c=build()
    if not c.byID[q] then return end
    local ids,have,allEdges,got={q},{[q]=true},{},{}
    local function include(n,e)
        if not got[e] then got[e]=true;allEdges[#allEdges+1]=e end
        if not have[n] then have[n]=true;ids[#ids+1]=n end
    end
    if focused then
        -- Start both traversals at the selection, never from the results of
        -- the other traversal. A co-parent of a later step is a condition,
        -- not a new branch to walk, and a sibling of an ancestor is not part
        -- of this thread. Keep only edges actually traversed in that direction.
        local function walk(towardParents)
            local queue,visited={q},{[q]=true}
            for _,v in ipairs(queue) do
                for _,e in ipairs(c.byNode[v] or {}) do
                    local n
                    if towardParents and e.to==v then n=e.from
                    elseif not towardParents and e.from==v then n=e.to end
                    if n then
                        include(n,e)
                        if not visited[n] then visited[n]=true;queue[#queue+1]=n end
                    end
                end
            end
        end
        walk(true);walk(false)
    else
        for _,v in ipairs(ids) do
            for _,e in ipairs(c.byNode[v] or {}) do
                include(e.from==v and e.to or e.from,e)
            end
        end
    end
    local partial=false
    for _,v in ipairs(ids) do if c.unresolved[v] then partial=true;break end end
    table.sort(ids)
    table.sort(allEdges,focused and edgeOrder or legacyEdgeOrder)
    local incoming,outgoing,depth,roots={},{},{},{}
    for _,v in ipairs(ids) do incoming[v]=0;outgoing[v]={} end
    for _,e in ipairs(allEdges) do
        incoming[e.to]=incoming[e.to]+1
        outgoing[e.from][#outgoing[e.from]+1]=e.to
    end
    for _,v in ipairs(ids) do if incoming[v]==0 then roots[#roots+1]=v;depth[v]=0 end end
    local ordered={}
    for _,v in ipairs(roots) do
        ordered[#ordered+1]=v
        for _,n in ipairs(outgoing[v]) do
            depth[n]=math.max(depth[n] or 0,depth[v]+1)
            incoming[n]=incoming[n]-1
            if incoming[n]==0 then roots[#roots+1]=n end
        end
    end
    local cyclic=#ordered<#ids
    if cyclic then
        local displayed={}
        for _,v in ipairs(ordered) do displayed[v]=true end
        for _,v in ipairs(ids) do if not displayed[v] then ordered[#ordered+1]=v;depth[v]=nil end end
    end
    local s=snapshot or AT.GetLevelGuideQuestSearchSnapshot()
    if not plain(s) or type(s)~="table" or not field(s,"guid") or player()~=s.guid or s.owner~=AT.char or type(s.logged)~="table"
        or type(s.completed)~="table" or type(s.status)~="table" then s=nil end
    local nodes,edges,relatedSet,current,nCurrent={},{},{},nil,0
    for _,v in ipairs(ordered) do
        local row=rowCopy(c.byID[v])
        row.status,row.depth,row.selected=row.source=="internal" and "unknown" or progress(v,s,v==q and reopened),depth[v],v==q
        nodes[#nodes+1]=row
        if row.status=="in_progress" or row.status=="ready" then current=v;nCurrent=nCurrent+1 end
        if not focused then
            for key in pairs(c.related[v] or {}) do if not have[key] then relatedSet[key]=true end end
        end
    end
    for _,e in ipairs(allEdges) do edges[#edges+1]={from=e.from,to=e.to,kind=e.kind,group=e.group,
        witnessBuild=e.witnessBuild,optionSide=e.optionSide,targetSide=e.targetSide} end
    local related={}
    for v in pairs(relatedSet) do related[#related+1]=rowCopy(c.byID[v]) end
    table.sort(related,function(a,b)return a.id<b.id end)
    local gaps={}
    for _,v in ipairs(ids) do
        for _,m in pairs(c.missingChoices[v] or {}) do
            gaps[#gaps+1]={to=m.to,group=m.group,count=m.count,scoped=m.scoped,targetSide=m.targetSide,
                bySide={[0]=m.bySide[0],[1]=m.bySide[1],[2]=m.bySide[2]}}
        end
    end
    table.sort(gaps,function(a,b)return a.to==b.to and a.group<b.group or a.to<b.to end)
    local faction=s and call(UnitFactionGroup,"player")
    local result={nodes=nodes,edges=edges,currentQuestID=nCurrent==1 and current or nil,related=related,
        characterSide=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil,missingChoices=gaps,
        chainCoverage=(partial or cyclic) and "partial" or #edges==0 and "unknown" or "connected",hasCycle=cyclic}
    if focused then
        local external={}
        for _,v in ipairs(ids) do
            for _,e in ipairs(c.byNode[v] or {}) do
                if e.to==v and not got[e] and (e.kind=="hard_all" or e.kind=="hard_any") then
                    local source=c.byID[e.from]
                    local stage=progress(e.from,s)
                    local req={from=e.from,to=e.to,kind=e.kind,group=e.group,witnessBuild=e.witnessBuild,
                        title=source.title,zoneLabel=source.zoneLabel,status=stage}
                    if stage~="unknown" then req.satisfied=stage=="completed" end
                    external[#external+1]=req
                end
            end
        end
        table.sort(external,edgeOrder)
        result.externalRequirements=external
        result.selectedQuestID=q
    end
    return result
end

function AT.GetLevelGuideQuestSearchChain(q,snapshot,reopened)
    if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
    return searchChain(q,snapshot,false,reopened)
end

function AT.GetLevelGuideQuestSearchPath(q,snapshot,reopened)
    if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
    return searchChain(q,snapshot,true,reopened)
end

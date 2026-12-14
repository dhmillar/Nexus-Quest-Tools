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
local cache
local function build()
    if cache then return cache end
    local base=AT.ForeverLevelGuideQuests or {}
    local supplemental,nextFor,older=AT.QuestSearchObservedQuests or {},AT.QuestSearchObservedNext or {},AT.QuestSearchOlder or {}
    if AT.GetQuestSearchSupplement then supplemental,nextFor,older=AT.GetQuestSearchSupplement() end
    local ids={}
    for k in pairs(base) do if id(k) then ids[k]=true end end
    for k in pairs(supplemental) do if id(k) then ids[k]=true end end
    local classify=call(AT.GetLevelGuideQuestSearchZoneResolver)
    local ordered,byID,byZone,zones={},{},{},{}
    for q in pairs(ids) do
        local live,old=supplemental[q],base[q]
        local name=caption(field(live,1)) or caption(field(old,9))
        if name then
            local development=not not internal(q,name)
            local area=field(live,3) or field(old,3)
            -- This is a catalog association, not a pickup, entry or reachability claim.
            local place=call(classify,area,q)
            local key,label=caption(field(place,"key")),caption(field(place,"label"))
            if not key or not label then
                local linked=call(AT.ForeverDungeonsForQuest,q)
                if type(linked)=="table" and #linked==1 then
                    local dungeon=caption(field(linked,1))
                    if dungeon then key,label="dungeon:"..fold(dungeon),dungeon end
                end
            end
            if development then key,label="internal","Internal catalog records" end
            key,label=key or "unknown",label or unknown
            local level=field(live,2) or field(old,2)
            if not id(level) then level=nil end
            local row={id=q,title=name,zoneKey=key,zoneLabel=label,level=level,previewMap=not development and field(place,"previewMap") or nil,
                source=development and "internal" or older[q] and "archive" or "catalog",observedBuild=older[q],normalized=fold(name)}
            byID[q]=row
            if not development then
                ordered[#ordered+1]=row
                local group=byZone[key]
                if not group then group={key=key,label=label,hits={}};byZone[key]=group;zones[#zones+1]=group end
                group.hits[#group.hits+1]=row
            end
        end
    end
    -- An empty search is a true zone directory. Named results retain exact
    -- title/prefix/substring/term order, then title and quest ID for ties.
    table.sort(zones,zoneOrder)
    table.sort(ordered,titleOrder)
    local directory={}
    for _,group in ipairs(zones) do
        table.sort(group.hits,titleOrder);group.count=#group.hits
        for _,row in ipairs(group.hits) do directory[#directory+1]=row end
    end
    local byNode,seen,unresolved,missingChoices={},{},{},{}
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
        local e={from=from,to=to,kind=kind,group=group,optionSide=optionSide,targetSide=targetSide,
            witnessBuild=kind=="sequence" and (AT.QuestSearchPriorWitness or {})[from] or nil}
        for _,n in ipairs({from,to}) do byNode[n]=byNode[n] or {};byNode[n][#byNode[n]+1]=e end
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
    for to,row in pairs(payoutPrior) do
        local from=field(row,1)
        if byID[to] and byID[from] and byID[to].title==field(row,2) and byID[from].title==field(row,3)
            and byID[to].source=="catalog" and byID[from].source=="catalog" then
            prerequisite(from,to,"hard_all")
            observedPaid[from..":"..to]=true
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
    for to,list in pairs(db.GuideChainPredecessors or {}) do
        for _,from in ipairs(list) do
            if not hard[from..":"..to] and expanded[from]~=to then
                if heldBack[from]==to then unresolved[from]=true
                elseif different[from]==to or id(nextFor[from]) and nextFor[from]~=to then rel(from,to)
                else edge(from,to,"sequence") end
            end
        end
    end
    for from,to in pairs(nextFor) do
        if expanded[from]~=to then
            if heldBack[from]==to then unresolved[from]=true
            elseif different[from]==to then rel(from,to)
            elseif id(to) and not hard[from..":"..to] then edge(from,to,"sequence") end
        end
    end
    cache={ordered=ordered,directory=directory,byZone=byZone,byID=byID,zones=zones,byNode=byNode,related=related,unresolved=unresolved,missingChoices=missingChoices}
    return cache
end

local function rowCopy(x)
    return {id=x.id,title=x.title,zoneKey=x.zoneKey,zoneLabel=x.zoneLabel,level=x.level,source=x.source,observedBuild=x.observedBuild}
end
local searchSnapshotValid,searchListProgress
function AT.QueryLevelGuideQuestSearch(query,zoneKey,offset,limit,snapshot,wantXP)
    local c=build()
    if not plain(query) or type(query)~="string" then query="" end
    local input=query:sub(1,160):gsub("^%s+",""):gsub("%s+$","")
    local literal=tonumber(input:match("^#?(%d+)$"))
    local normalized=fold(input)
    if not plain(zoneKey) or type(zoneKey)~="string" or zoneKey=="all" then zoneKey=nil end
    if not plain(offset) or type(offset)~="number" or offset~=offset or offset<0 then offset=0 end
    if not plain(limit) or type(limit)~="number" or limit~=limit or limit<1 then limit=40 end
    offset=math.min(100000,math.floor(offset));limit=math.min(100,math.floor(limit))
    local bands={{},{},{},{}}
    local total=0
    local terms={}
    for t in normalized:gmatch("%S+") do terms[#terms+1]=t end

    local countProgress=searchSnapshotValid and searchSnapshotValid(snapshot)
    local matched=(countProgress or wantXP) and {} or nil
    local function check(row)
        if zoneKey and zoneKey~=row.zoneKey then return end
        if row.source=="internal" and row.id~=literal then return end
        local score
        if literal then if row.id==literal then score=1 end
        elseif normalized~="" then
            if row.normalized==normalized then score=1
            elseif row.normalized:sub(1,#normalized)==normalized then score=2
            elseif row.normalized:find(normalized,1,true) then score=3
            else
                local all=true
                for _,t in ipairs(terms) do if not row.normalized:find(t,1,true) then all=false;break end end
                if all and #terms>0 then score=4 end
            end
        end
        if score then
            total=total+1;local b=bands[score];b[#b+1]=row
            if matched then matched[#matched+1]=row.id end
        end
    end
    local group=zoneKey and c.byZone[zoneKey]
    local bucket=group and group.hits or not zoneKey and c.directory or {}
    local found,i={},0
    if literal then local q=c.byID[literal];if q then check(q) end
    elseif input=="" then
        total=#bucket
        if matched then for _,row in ipairs(bucket) do matched[#matched+1]=row.id end end
        for j=offset+1,math.min(total,offset+limit) do found[#found+1]=rowCopy(bucket[j]) end
    else
        for _,q in ipairs(zoneKey and bucket or c.ordered) do check(q) end
    end
    for _,b in ipairs(bands) do
        for _,x in ipairs(b) do
            i=i+1
            if i>offset and #found<limit then found[#found+1]=rowCopy(x) end
            if #found==limit then break end
        end
        if #found==limit then break end
    end
    local zones={}
    for i,z in ipairs(c.zones) do zones[i]={key=z.key,label=z.label,count=z.count} end
    local relevantEdges
    if wantXP and matched then
        relevantEdges={}
        local included={}
        for _,id in ipairs(matched) do
            for _,e in ipairs(c.byNode[id] or {}) do
                if e.kind=="hard_any" and e.from==id and not included[e] then
                    included[e]=true;relevantEdges[#relevantEdges+1]=e
                end
            end
        end
    end
    local complete,checked=0,0
    local evidenceAvailable=countProgress and snapshot.historyAvailable==true
    local rewardRows=wantXP and (countProgress and {} or matched) or nil
    local db=rewardRows and AT.NQTDB
    local measured=db and db.GuideMeasuredQuestXP
    local observed=db and db.GuideSameLevelObservedXP
    if countProgress then
        -- Check only the displayed rows (or a small, focused filter) when
        -- the client cannot deliver bulk history. Never flag thousands of
        -- quests just because the search box changed.
        for _,r in ipairs(found) do
            r.completed=searchListProgress(r.id,snapshot,not evidenceAvailable)=="completed"
        end
        for index,id in ipairs(matched) do
            local state=searchListProgress(id,snapshot,not evidenceAvailable and total<=64)
            if state=="completed" then complete=complete+1 end
            if state~="unknown" then checked=checked+1 end
            if rewardRows then
                local row=c.byID[id]
                -- Bare IDs suffice for native payouts. Keep exact title and
                -- provenance only where a recorded reference might apply or
                -- an explicit internal row must be excluded by the reducer.
                if row and (row.source=="internal" or state=="not_completed" and row.source~="archive"
                    and (measured and measured[id] or observed and observed[id])) then
                    rewardRows[index]={id=id,title=row.title,source=row.source,status=state}
                else rewardRows[index]=id end
            end
        end
    end
    return {rows=found,total=total,zones=zones,catalogCount=#c.ordered,
        completedCount=countProgress and complete or nil,
        completionComplete=total==0 or countProgress and (evidenceAvailable or checked==total) or false,
        matchedIDs=wantXP and matched or nil,matchedXPRows=rewardRows,matchedEdges=relevantEdges,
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
local function allows(q,side)
    local d=(AT.ForeverLevelGuideQuests or {})[q]
    local mask=caption(field(d,5))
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
local function nativeContact(q,row,side)
    local w=(AT.ForeverObservedOfferContacts or {})[q]
    if not w or w[3]~=side or w[5]~=row.title then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    local build=plain(b) and tonumber(b)
    local locale=call(GetLocale)
    if not (ok and plain(version) and version=="1.60.1" and build and build>=w[6] and
        (build==71139 or build==71309 or build==71346) and (locale=="enUS" or locale=="enGB")) then return end
    local matches=call(C_QuestLog and C_QuestLog.GetQuestsOnMap,w[2])
    if type(matches)~="table" or #matches>2000 then return end
    local here
    for _,r in ipairs(matches) do
        if field(r,"questID")==q then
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
    return here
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
local function recordedObjectStart(q,row,side,owner,items,extra,authored)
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
function AT.GetLevelGuideQuestSearchGivers(q,includeObject)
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
    local compatible=allows(q,side)
    if compatible~=true or campSide and campSide~=side then
        data.reason=(compatible==false or campSide and campSide~=side) and "restricted" or "character";return data
    end

    if field(AT.LevelGuideItemStarts,q) or field(db.ItemStarterWitnesses,q) or field(camp,2) then
        data.reason="item";return data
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
    local object,other,invalid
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
            local native=nativeContact(q,row,side)
            if native then offer(native,"current") end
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
    return data
end
end

function AT.GetLevelGuideQuestSearchSnapshot()
    local guid=player()
    if not guid then return {logged={},completed={},status={}} end
    if ownerKey~=guid or ownerRef~=AT.char then ownerKey,ownerRef,turnInEvidence=guid,AT.char,{} end
    local q=C_QuestLog
    local ok,paid,bulk=pcall(AT.ReadLevelGuideQuestSearchHistory)
    if not ok or not plain(paid) then paid,bulk=nil,nil end
    local holdWitness=type(paid)=="table" and plain(bulk) and bulk==true
    local active,list={}
    if type(paid)~="table" then
        paid={};list=call(q and q.GetAllCompletedQuestIDs)
        holdWitness=type(list)=="table"
    end
    if type(list)=="table" then
        for k,v in pairs(list) do
            if id(v) then paid[v]=true
            elseif plain(v) and v==true and id(k) then paid[k]=true end
        end
    end
    for k in pairs(turnInEvidence) do paid[k]=true end
    local count=call(q and q.GetNumQuestLogEntries)
    if type(count)=="number" and count>=0 and count<=1000 then
        for idx=1,math.floor(count) do
            local row=call(q and q.GetInfo,idx);local n=field(row,"questID")
            if id(n) and field(row,"isHeader")~=true and field(row,"isHidden")~=true then
                local done=call(q and q.ReadyForTurnIn,n)
                local bit=field(row,"isComplete")
                local failed=bit==-1 or field(row,"isFailed")==true or call(q and q.IsFailed,n)==true
                active[n]=failed and "failed" or (done==true or done~=false and (bit==true or bit==1)) and "ready" or "in_progress"
            end
        end
    end
    return {guid=guid,owner=AT.char,logged=active,completed=paid,status={},historyAvailable=holdWitness}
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
    local function ledger(owner,guid)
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
        local book=ledger(owner,guid)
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
    end
    function AT.SummarizeLevelGuideQuestSearchEarned(rows,snapshot)
        if type(rows)~="table" or not plain(rows) or not searchSnapshotValid(snapshot) then return end
        local result={xp=0,recorded=0,completed=0,partial=false,total=0}
        local book=ledger(snapshot.owner,snapshot.guid)
        local indexed=build().byID
        local seen={}
        for _,row in ipairs(rows) do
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
                elseif state=="completed" then
                    result.completed=result.completed+1
                elseif state=="unknown" then
                    result.partial=true
                end
            end
        end
        return result
    end
end
local function progress(q,s)
    if not s then return "unknown" end
    local active=s.logged[q]
    if active then return active end
    -- If the log index is temporarily incomplete, a positive native exact
    -- held witness still takes precedence over old completion history.
    local api=C_QuestLog
    if call(api and api.IsOnQuest,q)==true then
        if call(api.IsFailed,q)==true then return "failed" end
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
    if active then return active end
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

local function searchChain(q,snapshot,focused)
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
        row.status,row.depth,row.selected=row.source=="internal" and "unknown" or progress(v,s),depth[v],v==q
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

function AT.GetLevelGuideQuestSearchChain(q,snapshot)
    return searchChain(q,snapshot,false)
end

function AT.GetLevelGuideQuestSearchPath(q,snapshot)
    return searchChain(q,snapshot,true)
end

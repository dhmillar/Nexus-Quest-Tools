-- Guided local journey. Planning reads native observations; only an explicit
-- Track click can call the existing Level Guide routing helpers.
-- No movement, interaction, or native user-waypoint mutation.
local _, AT=...
local PAGE, CAP=8, 12
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function id(v) return ordinary(v) and type(v)=="number" and v>=1 and v<=2147483647 and v%1==0 end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not ordinary(a) then a=nil end
        if not ordinary(b) then b=nil end
        return a,b
    end
end
local function boolean(v) if v==true then return true elseif v==false then return false end end
local function characterKey()
    local g=read(UnitGUID,"player")
    if type(g)=="string" and g:match("^Player%-%d+%-%x+$") and #g<=96 then return g end
end
local function safeTitle(s)
    return ordinary(s) and type(s)=="string" and s~="" and #s<256 and not s:find("[|%z\1-\31\127]") and s or nil
end
local function questlogSlots(Q)
    local _,n=read(Q and Q.GetNumQuestLogEntries)
    local ceiling=read(Q and Q.GetMaxNumQuestsCanAccept)
    if type(n)=="number" and n%1==0 and n>=0 and id(ceiling) then return math.max(0,ceiling-n) end
end
-- A discovery row can outlive a loading screen or phase change. A verified
-- eligible pickup in this pilot also needs a fresh unambiguous local offer.
local function liveOffers(map)
    if not id(map) then return {} end
    local list=read(C_QuestLog and C_QuestLog.GetQuestsOnMap,map)
    if type(list)~="table" then return {} end
    local accepted,rejected={},{}
    for _,entry in ipairs(list) do
        if ordinary(entry) and type(entry)=="table" and id(entry.questID) then
            local q=entry.questID
            if ordinary(entry.isQuestStart) and entry.isQuestStart==true then
                local usable=true
                for _,key in ipairs({"isHidden","inProgress","isOnQuest","isAccountCompleted"}) do
                    local v=entry[key]
                    if not ordinary(v) or v~=nil and v~=false then usable=false;break end
                end
                local start=entry.startMapID
                if not ordinary(start) or start~=nil and start~=map then usable=false end
                if usable then accepted[q]=true else rejected[q]=true end
            elseif not ordinary(entry.isQuestStart) then rejected[q]=true end
        end
    end
    for q in pairs(rejected) do accepted[q]=nil end
    return accepted
end
local function dungeonKind(q,place)
    if read(AT.IsForeverOutdoorQuest,q)==true then return false end
    local exact=read(AT.ForeverDungeonsForQuest,q)
    if type(exact)=="table" and #exact>0 then return true end
    local record=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local dungeonTag=Enum and Enum.QuestTag and Enum.QuestTag.Dungeon or 81
    local tag=read(C_QuestLog and C_QuestLog.GetQuestTagInfo,q)
    if type(tag)=="table" and ordinary(tag.tagID) and tag.tagID==dungeonTag
        or type(record)=="table" and record[4]==dungeonTag then return true end
    if place and (place.kind=="dungeon" or place.kind=="zone") then return place.kind=="dungeon" end
end
local function gather(w,map,dungeons,offers)
    local byID,candidates={},{}
    for _,p in ipairs(w.result and w.result.places or {}) do
        for _,q in ipairs(p.quests or {}) do
            if id(q.id) and (not byID[q.id] or p.map==map) then
                byID[q.id]={q=q,place=p}
            end
        end
    end
    for _,p in ipairs(w.result and w.result.places or {}) do
        if id(map) and p.map==map and (p.kind=="zone" or p.kind=="dungeon" and dungeons) then
            for _,q in ipairs(p.quests or {}) do
                local kind=id(q.id) and dungeonKind(q.id,p)
                if id(q.id) and kind~=nil and (kind==false or dungeons) and q.confirmed
                   and (q.held or q.status=="Pick up" and q.fits and offers[q.id])
                   and not (q.held and w.hideHeld)
                   and (not w.questKind or w.questKind==q.kind) then
                    candidates[#candidates+1]=q.id
                end
            end
        end
    end
    local ids,seen={},{}
    for _,q in ipairs(candidates) do
        if not seen[q] and #ids<CAP then ids[#ids+1]=q;seen[q]=true end
    end
    return byID,ids
end
local function facts(q, candidate, anchoredHere,offer)
    local Q=C_QuestLog
    local held=boolean(read(Q and Q.IsOnQuest,q))
    local done=boolean(read(Q and Q.IsQuestFlaggedCompleted,q))
    local ready=boolean(read(Q and Q.ReadyForTurnIn,q))
    if held==true and ready==nil then
        local complete=read(Q and Q.IsComplete,q)
        if complete==true or complete==1 then ready=true end
        local index=read(Q and Q.GetLogIndexForQuestID,q)
        local data=id(index) and read(Q and Q.GetInfo,index)
        if type(data)=="table" and ordinary(data.questID) and data.questID==q and ordinary(data.isComplete) then
            if data.isComplete==true or data.isComplete==1 then ready=true
            elseif ready==nil and data.isComplete==false then ready=false end
        end
    end
    local shown=candidate and candidate.q
    local place=candidate and candidate.place
    local eligible,prerequisite
    local dungeon=dungeonKind(q,place)
    if dungeon==nil then held,ready=nil,nil end
    if anchoredHere and offer and shown and shown.confirmed and shown.status=="Pick up" and shown.fits and held==false then
        eligible=true -- confirmed native offer; catalog leads never assert eligibility
        prerequisite=true
    elseif read(Q and Q.IsQuestDisabledForSession,q)==true then eligible=false end
    return {held=held,ready=ready,turnedIn=done,eligible=eligible,prerequisite=prerequisite,dungeon=dungeon,verifiedRoute=false}
end
local stages={
    turned_in="Turned in", skipped="Skipped", dungeon_opt_in="Dungeon opt-in is off",
    turn_in="Turn in", objectives="Do objectives", unknown="Can't verify quest state",
    ineligible="Not eligible in this session", prerequisite="Prerequisite not confirmed",
    waiting_for_space="Waiting for quest-log space", capacity_unknown="Quest-log space unknown",
    pick_up="Pick up",
}
local function bestAreas(w,currentMap,dungeons)
    local build=AT.BuildJourneyRecommendations
    if type(build)~="function" then return {} end
    local slots=questlogSlots(C_QuestLog)
    local areas,cache={},{}
    for _,place in ipairs(w.result and w.result.places or {}) do
        if id(place.map) and (place.kind=="zone" or place.kind=="dungeon" and dungeons) then
            local quests,signals,lead={}, {},0
            local offers
            for _,q in ipairs(place.quests or {}) do
                if id(q.id) and not (q.held and w.hideHeld) and (not w.questKind or q.kind==w.questKind) then
                    local group=dungeonKind(q.id,place)
                    if group~=nil and (not group or dungeons) and not (place.kind=="zone" and group==true) then
                        if q.confirmed and (q.held or q.status=="Pick up" and q.fits) then
                            if not offers then
                                if not cache[place.map] then cache[place.map]=liveOffers(place.map) end
                                offers=cache[place.map]
                            end
                            local observed=facts(q.id,{q=q,place=place},true,offers[q.id])
                            local pickup=q.status=="Pick up" and observed.held==false and observed.turnedIn==false
                                and observed.eligible==true
                            local held=q.held and observed.held==true and observed.turnedIn~=true and observed.ready~=nil
                            if pickup or held then
                                local row={}
                                for k,v in pairs(q) do row[k]=v end
                                if held then row.status=observed.ready and "Turn in" or "In log" end
                                quests[#quests+1]=row
                                signals[q.id]={eligible=pickup and true or nil,offer=offers[q.id]==true,completed=observed.turnedIn}
                            end
                        elseif q.status=="Recorded start" and not q.confirmed then lead=lead+1 end
                    end
                end
            end
            if #quests>0 or lead>0 then
                local result=read(build,{places={{id=place.id,map=place.map,kind=place.kind,name=place.name,quests=quests}}},{
                    zoneID=currentMap,dungeons=dungeons,freeSlots=slots,strategy=w.journeyStrategy,signals=signals,limit=30,
                })
                local plan=result and result.zonePlans and result.zonePlans[1]
                local rows=plan and plan.actions or {}
                local confirmed=0
                local byStatus={pick_up=0,objective=0,turn_in=0}
                for _,q in ipairs(quests) do confirmed=confirmed+1 end
                for _,q in ipairs(rows) do byStatus[q.action]=(byStatus[q.action] or 0)+1 end
                areas[#areas+1]={id=place.id,map=place.map,name=safeTitle(place.name) or ("Map "..place.map),kind=place.kind,
                    score=plan and plan.score or 0,confirmed=confirmed,rows=rows,counts=byStatus,leads=lead,
                    verified=plan and plan.verifiedXP or 0,estimated=plan and plan.estimatedXP or 0,
                    here=place.map==currentMap,blocked=result and result.blocked or {}}
            end
        end
    end
    table.sort(areas,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.confirmed~=b.confirmed then return a.confirmed>b.confirmed end
        if a.here~=b.here then return a.here end
        if a.leads~=b.leads then return a.leads>b.leads end
        if a.name~=b.name then return a.name<b.name end
        return tostring(a.id)<tostring(b.id)
    end)
    return areas
end
local function model()
    local m=AT.GuidedBatchModel
    if type(m)~="table" then return end
    for _,fn in ipairs({"Create","Restore","Save","Reconcile","Resume","Skip","UndoSkip"}) do
        if type(m[fn])~="function" then return end
    end
    return m
end
function AT.CreateLevelGuideBatchView(w,canvas,theme)
    if not model() then return end
    local frame=CreateFrame("Frame",nil,canvas)
    frame:SetPoint("TOPLEFT",canvas,"TOPLEFT",13,-86)
    frame:SetPoint("BOTTOMRIGHT",canvas,"BOTTOMRIGHT",-17,19)
    frame:SetFrameLevel(canvas:GetFrameLevel()+60)
    frame:EnableMouse(true)
    theme.fill(frame,nil,{.085,.083,.078,1}):SetAllPoints()
    local title=theme.label(frame,"GameFontNormalLarge","Leveling journey")
    title:SetPoint("TOPLEFT",14,-13)
    local overview=theme.label(frame,"GameFontHighlightSmall","")
    overview:SetPoint("TOPLEFT",14,-41)
    local hint=theme.label(frame,"GameFontHighlightSmall","")
    hint:SetPoint("BOTTOMLEFT",14,12)
    local nextLine=theme.label(frame,"GameFontHighlightSmall","")
    nextLine:SetPoint("TOPLEFT",14,-61)
    local currentAction=theme.label(frame,"GameFontHighlightSmall","")
    currentAction:SetPoint("TOPLEFT",14,-79)
    currentAction:SetWordWrap(false)
    local controls=CreateFrame("Frame",nil,frame)
    controls:SetPoint("TOPLEFT",14,-102)
    controls:SetSize(820,25)
    frame.rows={}
    local offset,revision=1,0
    local current,owner,notice
    local dungeon=false
    local storeName="levelGuideBatchPilotRecords"
    local function records()
        local character=AT.char
        if type(character)~="table" then return end
        local all=character[storeName]
        if all==nil or type(all)=="table" then return character,all end
    end
    local function save(key,record)
        local character,all=records()
        if not character or not key or characterKey()~=key then return false end
        if not all then all={};character[storeName]=all end
        all[key]=record
        return true
    end
    local function resolve()
        local m,key=model(),characterKey()
        if not m or not key then current,owner,offset,notice,dungeon=nil,nil,1,nil,false;return end
        if owner~=key then
            owner,current,offset,notice=key,nil,1,nil
            local c,all=records()
            local saved=all and all[key]
            if c and saved then current=read(m.Restore,key,saved); if not current then notice="Saved plan could not be verified." end end
            dungeon=current and current.record.dungeons==true or false
        end
        return m,key
    end
    local function inputs()
        local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local offers=liveOffers(map)
        local b,ids=gather(w,map,dungeon,offers)
        if id(map) and #ids>0 and AT.BuildJourneyRecommendations then
            local localPlaces,evidence,wanted={},{},{}
            for _,q in ipairs(ids) do
                wanted[q]=true
                local f=facts(q,b[q],true,offers[q])
                evidence[q]={completed=f.turnedIn,offer=offers[q]==true,eligible=f.eligible}
            end
            for _,place in ipairs(w.result and w.result.places or {}) do
                if place.map==map then
                    local copy={id=place.id,map=place.map,kind=place.kind,name=place.name,quests={}}
                    for _,q in ipairs(place.quests or {}) do
                        if wanted[q.id] then copy.quests[#copy.quests+1]=q end
                    end
                    localPlaces[#localPlaces+1]=copy
                end
            end
            local r=read(AT.BuildJourneyRecommendations,{places=localPlaces},{
                zoneID=map,dungeons=dungeon,freeSlots=questlogSlots(C_QuestLog),
                faction=read(UnitFactionGroup,"player"),level=w.result and w.result.level,
                strategy=w.journeyStrategy,signals=evidence,limit=CAP,
            })
            if r then
                local order,added={},{}
                local function append(q)
                    if id(q) and not added[q] and #order<CAP then
                        order[#order+1]=q;added[q]=true
                    end
                end
                -- Core owns sequence weighting. Add nonactionable future
                -- references only AFTER verified recommendations, no re-ranking.
                for _,row in ipairs(r.actions or {}) do if wanted[row.id] then append(row.id) end end
                for _,row in ipairs(r.blocked or {}) do if wanted[row.id] then append(row.id) end end
                for _,q in ipairs(ids) do append(q) end
                for _,step in ipairs(r.sequence and r.sequence.steps or {}) do
                    if step.previewOnly and id(step.id) and not added[step.id] then
                        local f=facts(step.id,b[step.id],true,offers[step.id])
                        if not (w.hideHeld and f.held==true) then append(step.id) end
                    end
                end
                ids=order
            end
        end
        return map,b,ids,offers
    end
    local function live(map,by,offers,session)
        local state={}
        if session then
            local here=map==session.record.map
            for _,q in ipairs(session.record.ids) do state[q]=facts(q,by[q],here,offers[q]) end
            local slots=questlogSlots(C_QuestLog)
            local full
            if slots~=nil then full=slots==0 end
            return state,{logFull=full,dungeons=dungeon}
        end
        return state,{}
    end
    local function preview(m,key,map,ids)
        if current then return current end
        if m and key and id(map) and #ids>0 then return read(m.Create,key,"journey-preview",map,ids,dungeon) end
    end
    local function track(qid)
        local m,key=resolve()
        if not m or not key or not id(qid) then return end
        local map,by,ids,offers=inputs()
        local session=preview(m,key,map,ids)
        local obs,env=live(map,by,offers,session)
        local snap=session and read(m.Reconcile,session,obs,env)
        local chosen
        if snap and snap.active then
            for _,r in ipairs(snap.rows) do if r.id==qid and r.actionable then chosen=r;break end end
        end
        local q=by[qid] and by[qid].q
        local success,why
        if chosen and q then success,why=read(AT.TrackLevelGuideJourneyStep,q,chosen.status) end
        notice=success and "Step tracking selected. Accept, complete, and turn in quests yourself."
            or why=="waypoint" and "Your current map pin has priority and was left unchanged."
            or why=="other" and "Another quest is already being tracked; it was left unchanged."
            or "This step does not have a verified available route now."
        frame:Update()
    end
    local function change(op,q)
        local m,key=resolve()
        if not m or not key then return end
        local map,by,ids,offers=inputs()
        local obs,env=live(map,by,offers,current)
        local updated
        if op=="build" then
            if not id(map) or #ids==0 then notice="No verified local candidates meet the current filters.";frame:Update();return end
            revision=revision+1
            local stamp=read(GetServerTime) or read(time)
            stamp=id(stamp) and stamp or 0
            updated=read(m.Create,key,("journey-%d-%d"):format(stamp,revision),map,ids,dungeon)
        elseif not current then return
        elseif op=="end" then
            if save(key,nil) then current,offset,notice=nil,1,"Journey ended. Quest tracking was not changed." end
            frame:Update();return
        elseif op=="resume" then updated=read(m.Resume,current,obs,env)
        elseif op=="skip" then updated=read(m.Skip,current,q,obs[q])
        elseif op=="undo" then updated=read(m.UndoSkip,current,q) end
        local record=updated and read(m.Save,updated)
        if record and save(key,record) then
            current=updated
            if op=="resume" or op=="build" then offset=1 end
            notice=nil
        else notice="The plan could not be changed." end
        frame:Update()
    end
    frame.start=theme.button(controls,"Build journey",104,21,0,0,function()change("build")end)
    frame.resume=theme.button(controls,"Resume",85,21,109,0,function()change("resume")end)
    frame.finish=theme.button(controls,"End journey",94,21,199,0,function()change("end")end)
    frame.dungeon=theme.button(controls,"Dungeons: off",132,21,298,0,function()
        if resolve() then dungeon=not dungeon;frame:Update() end
    end)
    frame.prev=theme.button(controls,"Prev",54,21,461,0,function()offset=math.max(1,offset-PAGE);frame:Update()end)
    frame.nextPage=theme.button(controls,"Next",54,21,519,0,function()offset=offset+PAGE;frame:Update()end)
    frame.strategy=theme.button(controls,"Plan: Balanced",105,21,585,0,function()
        w.journeyStrategy=w.journeyStrategy=="quick" and "experience" or w.journeyStrategy=="experience" and "balanced" or "quick"
        frame:Update()
    end)
    frame.bestAreas=theme.button(controls,"Best areas",105,21,704,0,function()
        frame.areaPicker:Show();frame:Update()
    end)
    frame.trackNext=theme.button(frame,"Track next",95,22,0,0,function()
        if frame.nextQuest then track(frame.nextQuest) end
    end)
    frame.trackNext:ClearAllPoints();frame.trackNext:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-48)
    for i=1,PAGE do
        local row=CreateFrame("Frame",nil,frame)
        row:SetPoint("TOPLEFT",14,-138-(i-1)*29)
        row:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-138-(i-1)*29)
        row:SetHeight(25)
        row.text=theme.label(row,"GameFontHighlightSmall","")
        row.text:SetPoint("LEFT",4,0)
        row.skip=theme.button(row,"Skip",75,20,0,0,function()
            local r=row.info
            if r then change(r.status=="skipped" and "undo" or "skip",r.id) end
        end)
        row.skip:ClearAllPoints();row.skip:SetPoint("RIGHT",row,"RIGHT",0,0)
        row.track=theme.button(row,"Track",72,20,0,0,function()
            if row.info and row.info.actionable then track(row.info.id) end
        end)
        row.track:ClearAllPoints();row.track:SetPoint("RIGHT",row,"RIGHT",-80,0)
        frame.rows[i]=row
    end
    local areaPicker=CreateFrame("Frame",nil,frame)
    frame.areaPicker=areaPicker
    areaPicker:SetAllPoints(frame)
    areaPicker:SetFrameLevel(frame:GetFrameLevel()+15)
    areaPicker:EnableMouse(true)
    theme.fill(areaPicker,nil,{.085,.083,.078,1}):SetAllPoints()
    local areaTitle=theme.label(areaPicker,"GameFontNormalLarge","Best areas to level")
    areaTitle:SetPoint("TOPLEFT",14,-13)
    local areaHint=theme.label(areaPicker,"GameFontHighlightSmall","")
    areaHint:SetPoint("TOPLEFT",14,-41)
    local areaBack=theme.button(areaPicker,"Journey",90,21,0,0,function() areaPicker:Hide();frame:Update() end)
    areaBack:ClearAllPoints();areaBack:SetPoint("TOPRIGHT",areaPicker,"TOPRIGHT",-14,-12)
    local areaChoice,areaPage=nil,1
    local list={}
    areaPicker.rows=list
    for i=1,PAGE do
        local row=CreateFrame("Frame",nil,areaPicker)
        row:SetPoint("TOPLEFT",14,-79-(i-1)*39)
        row:SetPoint("TOPRIGHT",areaPicker,"TOPRIGHT",-14,-79-(i-1)*39)
        row:SetHeight(36)
        row.name=theme.label(row,"GameFontHighlight","")
        row.name:SetPoint("TOPLEFT",3,-2)
        row.detail=theme.label(row,"GameFontHighlightSmall","")
        row.detail:SetPoint("TOPLEFT",3,-21)
        row.detail:SetWordWrap(false)
        row.preview=theme.button(row,"Preview",76,20,0,0,function()
            if row.area then areaChoice,areaPage=row.area,1;frame:Update() end
        end)
        row.preview:ClearAllPoints();row.preview:SetPoint("RIGHT",row,"RIGHT",-88,0)
        row.browse=theme.button(row,"Browse",76,20,0,0,function()
            if row.area and w.ShowJourneyAreaInBrowser then w.ShowJourneyAreaInBrowser(row.area) end
        end)
        row.browse:ClearAllPoints();row.browse:SetPoint("RIGHT",row,"RIGHT",0,0)
        list[i]=row
    end
    local function switchPage(delta) areaPage=math.max(1,areaPage+delta);frame:Update() end
    local pageBack=theme.button(areaPicker,"Prev",54,21,0,0,function()switchPage(-1)end)
    pageBack:ClearAllPoints();pageBack:SetPoint("BOTTOMRIGHT",areaPicker,"BOTTOMRIGHT",-76,9)
    local pageNext=theme.button(areaPicker,"Next",54,21,0,0,function()switchPage(1)end)
    pageNext:ClearAllPoints();pageNext:SetPoint("BOTTOMRIGHT",areaPicker,"BOTTOMRIGHT",-14,9)
    local chooseAreas=theme.button(areaPicker,"All areas",90,21,0,0,function()
        areaChoice,areaPage=nil,1;frame:Update()
    end)
    chooseAreas:ClearAllPoints();chooseAreas:SetPoint("BOTTOMLEFT",areaPicker,"BOTTOMLEFT",14,9)
    areaPicker:Hide()
    local function updateAreas()
        local currentMap=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local areas=bestAreas(w,currentMap,dungeon)
        local selected
        if areaChoice then
            for _,a in ipairs(areas) do if a.id==areaChoice.id and a.kind==areaChoice.kind then selected=a;break end end
            -- Retain explicit remote selection even if all server offers vanish.
            selected=selected or {id=areaChoice.id,map=areaChoice.map,name=areaChoice.name,kind=areaChoice.kind,rows={},blocked={}}
        end
        local output={}
        if selected then
            for _,q in ipairs(selected.rows) do output[#output+1]=q end
            for _,q in ipairs(selected.blocked) do output[#output+1]=q end
        else output=areas end
        areaTitle:SetText(selected and ("Preview: "..selected.name) or "Best areas to level")
        areaHint:SetText(selected and (#output==0 and "No current quest actions confirmed here. Browse recorded leads separately."
            or "Compare from here. Remote preview never changes pins, routes, or quest tracking.")
            or (#areas==0 and "No eligible areas confirmed. You can still inspect Zones or Dungeons."
            or "Options are independent. Confirmed counts reflect current game evidence; estimates are labeled."))
        local maxPage=math.max(1,math.ceil(#output/PAGE))
        areaPage=math.min(areaPage,maxPage)
        pageBack:SetShown(areaPage>1);pageNext:SetShown(areaPage<maxPage);chooseAreas:SetShown(selected~=nil)
        for i,row in ipairs(list) do
            local item=output[(areaPage-1)*PAGE+i]
            row.area=selected or item
            row.item=item
            row:SetShown(item~=nil)
            if item then
                row.name:SetText(safeTitle(item.name) or "Unknown quest")
                row.name:SetWidth(math.max(200,canvas:GetWidth()-230))
                row.detail:SetWidth(math.max(200,canvas:GetWidth()-230))
                if selected then
                    local summaries={turn_in="Turn in",objective="Do objectives",pick_up="Pick up"}
                    local stage=summaries[item.action] or "Review"
                    local reason=item.blockedReason=="log_full" and " | Waiting for quest-log space"
                        or item.blockedReason=="capacity_unknown" and " | Quest-log space unknown"
                        or not item.actionable and " | Cannot verify action" or ""
                    local xp=item.xpConfidence=="verified" and (" | %d verified XP"):format(item.xp)
                        or item.xpConfidence=="estimate" and (" | %d estimated XP"):format(item.xp) or ""
                    row.detail:SetText(stage..reason..xp)
                    row.preview:Hide();row.browse:SetShown(i==1)
                else
                    local c=item.counts
                    local xp=("%d verified XP + %d estimated XP"):format(item.verified,item.estimated)
                    row.detail:SetText(("%d confirmed | %d pickup / %d objective / %d turn-in | %s | %d recorded leads"):format(
                        item.confirmed,c.pick_up,c.objective,c.turn_in,xp,item.leads))
                    row.preview:Show();row.browse:Show()
                end
            end
        end
    end
    function frame:Update()
        if areaPicker:IsShown() then updateAreas();return end
        local m,key=resolve()
        local map,by,ids,offers=inputs()
        local session=preview(m,key,map,ids)
        local obs,env=live(map,by,offers,session)
        local snap=session and read(m.Reconcile,session,obs,env)
        local count=snap and #snap.rows or 0
        if offset>count then offset=math.max(1,1+PAGE*math.floor(math.max(0,count-1)/PAGE)) end
        local anchored=session and session.record.map
        local place=anchored and read(C_Map and C_Map.GetMapInfo,anchored)
        local name=type(place)=="table" and safeTitle(place.name)
        if not name and anchored then name="map "..anchored end
        local quantities=snap and snap.counts or {}
        overview:SetText(not key and "Character identity cannot be verified."
            or snap and ("%s: %s | %d turned in | %d skipped | Rows %d-%d of %d"):format(current and "Journey" or "Preview",name,quantities.turned_in or 0,quantities.skipped or 0,offset,math.min(count,offset+PAGE-1),count)
            or ("%d verified local candidates. Build a plan when ready."):format(#ids))
        local nextQuest=snap and snap.nextQuest
        frame.nextQuest=nextQuest
        local nextStatus,nextState,nextDetail
        for _,r in ipairs(snap and snap.rows or {}) do
            if r.id==nextQuest then
                nextStatus=stages[r.status]
                local q=by[r.id] and by[r.id].q
                nextState=q and read(AT.GetLevelGuideJourneyTrackState,q,r.status)
                local giver=q and q.giver
                if r.status=="pick_up" and giver and safeTitle(giver.name) then
                    nextDetail="Accept from "..giver.name
                else
                    nextDetail=q and safeTitle(read(AT.GetLevelGuideActionText,q))
                end
                break
            end
        end
        local blocked=(quantities.dungeon_opt_in or 0)+(quantities.unknown or 0)+(quantities.ineligible or 0)
            +(quantities.prerequisite or 0)+(quantities.waiting_for_space or 0)+(quantities.capacity_unknown or 0)
        if blocked>0 then overview:SetText(overview:GetText()..(" | %d blocked or unverified"):format(blocked)) end
        local nextTitle=nextQuest and (by[nextQuest] and safeTitle(by[nextQuest].q.name) or safeTitle(read(C_QuestLog and C_QuestLog.GetTitleForQuestID,nextQuest)) or "Quest #"..nextQuest)
        nextLine:SetText(nextTitle and "Next Action: "..(nextStatus or "Review").." - "..nextTitle
            or snap and not snap.active and "Resume to check current objectives and turn-ins."
            or snap and (quantities.waiting_for_space or 0)>0 and "Free a quest-log slot to pick up another quest."
            or (w.hideHeld and "Uncheck In Quest Log to include held objectives and turn-ins." or "No actionable step confirmed."))
        nextLine:SetWidth(math.max(250,canvas:GetWidth()-165))
        nextLine:SetWordWrap(false)
        currentAction:SetWidth(math.max(250,canvas:GetWidth()-85))
        currentAction:SetText(nextDetail or "")
        frame.trackNext:SetShown(nextState=="available" or nextState=="active")
        frame.trackNext.caption:SetText(nextState=="active" and "Tracking" or "Track next")
        hint:SetText(not m and "Journey is unavailable." or notice or anchored and map~=anchored and
            "Location changed. Rebuild explicitly to plan here; the current plan stays saved."
            or nextTitle and nextState=="waypoint" and "Your map pin has priority; the guide will not replace it."
            or nextTitle and nextState=="other" and "Another quest is already tracked; the guide will not replace it."
            or nextTitle and nextState~="available" and nextState~="active" and "No verified available route for the next step."
            or current and "Tracking is optional. This guide never accepts or turns in quests."
            or "Preview only until you build the journey. Track can be used independently.")
        frame.start.caption:SetText(current and "Rebuild journey" or "Build journey")
        frame.start:SetShown(m~=nil and key~=nil)
        frame.resume:SetShown(current~=nil and snap~=nil and not snap.active)
        frame.finish:SetShown(current~=nil)
        frame.dungeon:SetShown(m~=nil and key~=nil)
        frame.dungeon.caption:SetText(dungeon and "Dungeons: on" or "Dungeons: off")
        frame.strategy.caption:SetText(w.journeyStrategy=="quick" and "Plan: Quick" or w.journeyStrategy=="experience" and "Plan: XP" or "Plan: Balanced")
        frame.prev:SetShown(offset>1 and count>PAGE);frame.nextPage:SetShown(offset+PAGE-1<count)
        for i,row in ipairs(frame.rows) do
            local r=snap and snap.rows[offset+i-1]
            row.info=r;row:SetShown(r~=nil)
            if r then
                local q=by[r.id] and by[r.id].q
                local n=q and safeTitle(q.name) or safeTitle(read(C_QuestLog and C_QuestLog.GetTitleForQuestID,r.id)) or "Quest #"..r.id
                row.text:SetText(("%02d  %s  |  %s"):format(offset+i-1,n,stages[r.status] or "Can't verify"))
                row.text:SetWidth(math.max(120,canvas:GetWidth()-225))
                row.text:SetWordWrap(false)
                local trackState=snap.active and r.actionable and q and read(AT.GetLevelGuideJourneyTrackState,q,r.status)
                row.track:SetShown(trackState=="available" or trackState=="active")
                row.track.caption:SetText(trackState=="active" and "Tracking" or "Track")
                row.skip:SetShown(current~=nil and snap.active and r.status~="turned_in")
                row.skip.caption:SetText(r.status=="skipped" and "Undo skip" or "Skip")
            end
        end
    end
    frame:Hide()
    return frame
end

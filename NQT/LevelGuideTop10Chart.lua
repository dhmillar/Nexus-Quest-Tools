-- Production Top10 graph painter. It consumes the already-computed
-- ranking model and existing owned card widgets; no quest/terrain API.
local _,AT=...
local function int(v) return type(v)=="number" and v==v and v>=0 and v<2147483648 and v%1==0 end
local function zero(v)return int(v) and v or 0 end
function AT.Top10ZoneGraphLayout(width,height,g,scale)
    width=math.max(128,math.floor(width));height=math.max(40,math.floor(height))
    local inset,gap=11,12
    local graph=math.floor((width-inset*2-gap)*2/3)
    local dataX=inset+graph+gap
    local dataW=math.max(1,width-inset-dataX)
    local quest,kill=zero(g and (g.questXP or g.xp)),zero(g and g.killXP)
    local known=g and (zero(g.known)>0 or zero(g.killKnown)>0)
    local scaleKnown=int(scale) and scale>0
    local denom=scaleKnown and scale or 1
    local right=known and scaleKnown and math.floor(graph*math.min(denom,quest+kill)/denom+.5) or 0
    local questEdge=known and scaleKnown and math.floor(graph*math.min(denom,quest)/denom+.5) or 0
    return {width=width,height=height,graphX=inset,graphW=graph,dataX=dataX,dataW=dataW,
        quest=quest,kill=kill,total=quest+kill,known=not not known,questW=questEdge,killW=math.max(0,right-questEdge),
        partial=g and (zero(g.unknown)>0 or zero(g.killUnknown)>0),
        combatKnown=g and int(g.killXP) and (zero(g.killKnown)>0 or zero(g.count)>0 and zero(g.killUnknown)==0)}
end
-- Shared axis rounds maximum to a human-readable ceiling; four equally
-- spaced ticks are drawn at exact fractions of that same ceiling.
function AT.Top10ChartScale(n)
    if not int(n) or n==0 then return 0 end
    local target=n/4
    local magnitude=10^math.floor(math.log10(target))
    local normalized=target/magnitude
    local step=(normalized<=1 and 1 or normalized<=2 and 2 or normalized<=2.5 and 2.5 or normalized<=3 and 3 or normalized<=4 and 4 or normalized<=5 and 5 or normalized<=6 and 6 or normalized<=8 and 8 or 10)*magnitude
    return math.max(4,math.ceil(step)*4)
end
local function visible(w,v)if v then w:Show() else w:Hide() end end
function AT.PaintTop10ChartAxis(panel,width,scale,fmt,column,theme)
    local l=AT.Top10ZoneGraphLayout(width,40,nil,scale)
    if not panel.chartAxis then
        panel.chartAxis={ticks={},legend={},swatches={}}
        local a=panel.chartAxis
        for i=1,5 do a.ticks[i]=theme.label(panel,"GameFontHighlightSmall","",{.72,.80,.82,1}) end
        for i=1,2 do
            a.swatches[i]=theme.fill(panel,"ARTWORK",i==1 and {.26,.72,.61,1} or {.92,.64,.23,1})
            a.legend[i]=theme.label(panel,"GameFontHighlightSmall","",{.82,.86,.84,1})
        end
        a.data=theme.label(panel,"GameFontHighlightSmall","",{.86,.88,.88,1})
    end
    local a=panel.chartAxis
    local half=math.floor(l.graphW/2)
    for i=1,2 do
        local x=14+l.graphX+(i-1)*half
        column(a.swatches[i],panel,x,68,10,10);a.swatches[i]:Show()
        column(a.legend[i],panel,x+15,65,half-18,16)
        a.legend[i]:SetText(i==1 and "Quest XP" or "Estimated monster XP");a.legend[i]:Show()
    end
    for i=1,5 do
        local x=14+l.graphX+math.floor(l.graphW*(i-1)/4+.5)
        local left=math.max(14+l.graphX,math.min(x-32,14+l.graphX+l.graphW-64))
        column(a.ticks[i],panel,left,86,64,15)
        a.ticks[i]:SetJustifyH(i==1 and "LEFT" or i==5 and "RIGHT" or "CENTER")
        a.ticks[i]:SetText(scale>0 and fmt(scale*(i-1)/4) or (i==1 and "XP unknown" or ""))
        a.ticks[i]:Show()
    end
    column(a.data,panel,14+l.dataX,86,l.dataW,15)
    a.data:SetText("CURRENT XP  /  RATE");a.data:Show()
end
function AT.PaintTop10ZoneGraph(card,row,item,ordinal,refRank,count,reported,estimated,unknown,catalog,level,width,scale,fmt,column,safeTitle,height)
    local z=catalog and catalog.zoneTotal
    local o=z and z.optimal
    local l=AT.Top10ZoneGraphLayout(width,height or 50,o,scale)
    local h=l.height
    local alternating=(ordinal or refRank or 1)%2==0
    -- Flush, contiguous plot rows; no per-zone borders/card headers.
    card.back:SetColorTexture(alternating and .065 or .048,alternating and .095 or .080,alternating and .11 or .095,1)
    column(card.back,row,0,0,l.width,h);card.back:Show()
    card.header:Hide();card.accent:Hide();card.rankSeal:Hide()
    local rankFace,_,rankFlags=card.rankValue:GetFont()
    if rankFace then card.rankValue:SetFont(rankFace,15,rankFlags) end
    column(card.rankValue,row,l.graphX,2,26,20);card.rankValue:SetText(tostring(ordinal or refRank or "—"));card.rankValue:Show()
    column(row.name,row,l.graphX+36,2,math.max(8,l.graphW-44),20)
    row.name:SetText(safeTitle(item.name) or "Leveling area")
    if row.name.GetFont and not card.originalNameFont then
        local face,size,flags=row.name:GetFont()
        if face and type(size)=="number" then card.originalNameFont={face,size,flags} end
    end
    if card.originalNameFont then row.name:SetFont(card.originalNameFont[1],14,card.originalNameFont[3]) end
    row.detail:Hide()
    for _,k in ipairs({"iconBack","icon","ratioLabel","ratioBack","ratioFill","outdoorTrack","outdoorFill",
        "dungeonTrack","dungeonFill","dungeonNames","projection","bands","fitMarker","liveBG","catalogBG","live","catalog","optimal","totalTag"}) do card[k]:Hide() end
    -- A single shared scale and grid. Every row's bars have identical
    -- zero and tick coordinates; stacked lengths permit total comparison.
    local barY,barH=23,math.max(8,h-28)
    column(card.xpBack,row,l.graphX,barY,l.graphW,barH);card.xpBack:Show()
    if not card.chartGrid then
        card.chartGrid={}
        for i=1,5 do
            local line=row:CreateTexture(nil,"ARTWORK",nil,1)
            line:SetColorTexture(.32,.43,.45,.58)
            card.chartGrid[i]=line
        end
    end
    for i,line in ipairs(card.chartGrid) do
        local x=l.graphX+math.min(l.graphW-1,math.floor(l.graphW*(i-1)/4+.5))
        column(line,row,x,barY,1,barH);line:Show()
    end
    card.xp[1]:SetColorTexture(.26,.72,.61,1); card.xp[2]:SetColorTexture(.92,.64,.23,1)
    column(card.xp[1],row,l.graphX,barY,math.max(1,l.questW),barH);visible(card.xp[1],l.questW>0)
    column(card.xp[2],row,l.graphX+l.questW,barY,math.max(1,l.killW),barH);visible(card.xp[2],l.killW>0)
    card.xp[3]:Hide()
    card.totalTag:SetText("CURRENT XP EST.")
    local rx,rw=l.dataX,l.dataW
    card.fit:SetColorTexture(.18,.29,.33,1);column(card.fit,row,rx-6,0,1,h);card.fit:Show()
    local totalW=math.floor(rw*.45)
    local face,_,flags=card.total:GetFont()
    if face then card.total:SetFont(face,17,flags) end
    column(card.total,row,rx,2,totalW,19);card.total:SetJustifyH("LEFT")
    card.total:SetText(l.known and fmt(l.total)..(l.partial and "+" or "") or "Unknown");card.total:Show()
    local rate=o and (o.arrivalRate or o.xpHour)
    column(card.timeRate,row,rx+totalW,2,math.max(1,rw-totalW-5),19)
    card.timeRate:SetText(rate and (fmt(rate).." XP/h"..(l.partial and "+" or "")) or "Rate —");card.timeRate:Show()
    local split=math.floor((rw-4)/2)
    column(card.splitOutdoor,row,rx,23,split,16)
    card.splitOutdoor:SetText("Quest: "..(o and zero(o.known)>0 and fmt(l.quest) or "—"));card.splitOutdoor:Show()
    column(card.splitDungeon,row,rx+split,23,math.max(1,rw-split),16)
    card.splitDungeon:SetText("Mob: "..(l.combatKnown and fmt(l.kill)..((o.killUnknown or 0)>0 and "+" or "") or "Unknown"));card.splitDungeon:Show()
    column(card.caution,row,rx,40,math.max(1,rw-70),16);card.caution:SetJustifyH("LEFT")
    card.caution:SetText(l.partial and "Partial estimate" or (o and (o.killConditional or 0)>0 and "Loot model" or ""))
    visible(card.caution,h>=55 and (l.partial==true or o and (o.killConditional or 0)>0))
    for j=2,#row.comparison do row.comparison[j]:Hide() end
    row.catalogFollowups:Hide();row.catalogUnknown:Hide()
    -- The full row remains clickable and the tooltip retains the same
    -- detail/preview. Avoid visually adding ten separate card buttons.
    row.preview:Hide()
end

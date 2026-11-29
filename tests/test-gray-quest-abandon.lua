local AT={db={enabled=true,questHUDEnabled=true}}
local frames,messages,abandoned={},{},{}
local function noop() end
local frameMethods=setmetatable({
    SetSize=function(self,w,h)self.w,self.h=w,h end,
    GetHeight=function(self)return rawget(self,"h") or 234 end,
    SetHeight=function(self,h)self.h=h end,
    SetVerticalScroll=function(self,n)self.offset=n end,
    GetVerticalScroll=function(self)return rawget(self,"offset") or 0 end,
    SetEnabled=function(self,value)self.enabled=value end,
    SetScript=function(self,k,v)self.scripts[k]=v end,
    Show=function(self) self.shown=true end,
    Hide=function(self) if self.shown then self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end end,
    IsShown=function(self)return self.shown==true end,
    SetText=function(self,t)self.text=t end,
    GetFont=function(self)return "TestFont",rawget(self,"fontSize") or 12,"" end,
    SetFont=function(self,_,n)self.fontSize=n end,
    GetFontString=function(self)return self end,
},{__index=function() return noop end})
local function widget(kind,name,parent)
    local f=setmetatable({kind=kind,name=name,parent=parent,scripts={}}, {__index=frameMethods})
    f.CreateFontString=function(self) return widget("FontString",nil,self) end
    frames[#frames+1]=f
    return f
end
CreateFrame=widget
UIParent={}
UISpecialFrames={}
StaticPopupDialogs={}
local popup
function StaticPopup_Show(k,sub,_,data) popup={k=k,sub=sub,data=data};return {} end
function StaticPopup_Hide(k) if popup and popup.k==k then popup=nil end end
local function popupClick(action)
    local p=assert(popup)
    popup=nil
    StaticPopupDialogs[p.k][action](nil,p.data)
end
local combat=false
function InCombatLockdown()return combat end
local selection,staged=100,nil
local function quest(id,title,grade,level,extra)
    local q={questID=id,title=title,grade=grade,level=level}
    for k,v in pairs(extra or {}) do q[k]=v end
    return q
end
local records={
    quest(nil,"Tanaris",nil,nil,{isHeader=true}), quest(101,"A gray errand",0,10), quest(100,"Relevant work",2,30), quest(102,"Another gray errand",0,12),
    quest(103,"Hidden",0,12,{isHidden=true}), quest(nil,"Un'Goro Crater",0,nil,{isHeader=true}),
    quest(104,"Cannot abandon",0,15,{locked=true}), quest(105,"Legacy gray",nil,5),
    quest(106,"Legacy green",nil,31), quest(107,"Unknown grade",nil,nil),
    quest(108,"Ready to turn in",0,17,{isComplete=true}),
}
local function seek(id)
    for i,row in ipairs(records) do if row.questID==id then return i,row end end
end
Enum={RelativeContentDifficulty={Trivial=0,Easy=1,Fair=2}}
C_PlayerInfo={GetContentDifficultyQuestForPlayer=function(id)local _,q=seek(id);return q and q.grade end}
function GetQuestDifficultyColor(level)
    if level==5 then return {r=.5,g=.5,b=.5} end
    return {r=.25,g=.75,b=.25}
end
C_Map={GetMapInfo=function(id)
    if id==17 then return {name="Shaper's Terrace",mapType=5,parentMapID=16} end
    if id==16 then return {name="Un'Goro Crater",mapType=3} end
end}
function AT.GetReadyQuestTurnInArea(id)if id==108 then return "Gadgetzan, Tanaris" end end
local pendingObjective="Salvage gathered: 2/5"
local fullObjectives={{text="Speak with the Chief Engineer",finished=true},{text=pendingObjective,finished=false}}
C_QuestLog={
    GetNextWaypoint=function(id)if id==105 then return 17 end end,
    GetQuestObjectives=function(id)if id==101 then return fullObjectives end end,
    GetNumQuestLogEntries=function()return #records end,
    GetInfo=function(i)return records[i] end,
    IsOnQuest=function(id)return seek(id)~=nil end,
    GetLogIndexForQuestID=function(id)return seek(id) end,
    GetSelectedQuest=function()return selection end,
    SetSelectedQuest=function(id)selection=id end,
    SetAbandonQuest=function()staged=selection end,
    GetAbandonQuest=function()return staged end,
    CanAbandonQuest=function(id)local _,q=seek(id);return q and not q.locked end,
    AbandonQuest=function()
        assert(not combat)
        local i=assert(seek(staged))
        table.remove(records,i)
        abandoned[#abandoned+1]=staged
    end,
}
function AT.Say(t)messages[#messages+1]=t end
local refreshed={}
function AT.RefreshRankQuestAfterAbandon(id)refreshed[#refreshed+1]=id end
assert(loadfile("NQT/QuestMenu.lua"))("NQT",AT)
AT.ToggleGrayQuestAbandon()
local f
for _,w in ipairs(frames) do if w.name=="NQTGrayQuestAbandon" then f=w end end
assert(f and f:IsShown() and f.rows[1].questID==105 and f.rows[2].questID==101
    and f.rows[3].questID==102 and f.rows[4].questID==108 and not f.rows[5])
assert(f.bulk.enabled and f.count.text=="4 gray quests" and UISpecialFrames[1]==f.name)
assert(f.rows[1].area.text=="Shaper's Terrace, Un'Goro Crater  |  In progress")
assert(f.rows[2].area.text=="Tanaris  |  1/2 objectives complete" and f.rows[2].progress.text==pendingObjective)
assert(f.rows[4].area.text=="Gadgetzan, Tanaris  |  Ready to turn in")
assert(f.rows[2].title.fontSize==15 and f.rows[2].area.fontSize==15 and f.rows[2].progress.fontSize==15
    and f.rows[2].fontSize==15 and f.bulk.fontSize==15 and f.count.fontSize==15,"all text grows by 25 percent")
local owner,lines=nil,{}
GameTooltip={
    SetOwner=function(_,button)owner=button end,SetText=noop,
    AddLine=function(_,text)lines[#lines+1]=text end,Show=noop,
    IsOwned=function(_,button)return owner==button end,Hide=function()owner=nil end,
}
f.rows[2].scripts.OnEnter(f.rows[2])
assert(lines[3]=="Speak with the Chief Engineer" and lines[4]==pendingObjective)
f.rows[2].scripts.OnLeave(f.rows[2]);assert(not owner)
fullObjectives[2].text="Salvage gathered: 3/5"
f.scripts.OnEvent(f,"QUEST_LOG_UPDATE")
assert(f.rows[2].progress.text==fullObjectives[2].text)

local function click(b) b.scripts.OnClick(b) end
click(f.rows[2])
assert(#abandoned==0)
popupClick("OnCancel")
assert(#abandoned==0)
click(f.rows[2]);popupClick("OnAccept");f.scripts.OnEvent(f,"QUEST_LOG_UPDATE")
assert(#abandoned==1 and abandoned[1]==101 and selection==100 and not rawget(f.rows[4],"questID"))
click(f.bulk);assert(popup and popup.sub=="3" and #abandoned==1)
local _,moved=seek(102);moved.grade=1
records[#records+1]=quest(109,"New gray quest",0,6)
popupClick("OnAccept")
assert(#abandoned==3 and abandoned[2]==105 and abandoned[3]==108 and selection==100)
assert(seek(102) and seek(100) and seek(109),"do not abandon a changed or newly added quest")
assert(#messages==1 and #refreshed==3)
assert(f.count.text=="1 gray quest" and f.rows[1].questID==109)
click(f.bulk)
combat=true
f.scripts.OnEvent(f,"PLAYER_REGEN_DISABLED")
assert(not f.bulk.enabled and not f.rows[1].enabled)
popupClick("OnAccept")
assert(seek(109) and #abandoned==3)
combat=false
f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED")
click(f.bulk)
AT.CloseGrayQuestAbandon()
assert(not popup and not f:IsShown() and seek(109))
AT.ToggleGrayQuestAbandon()
click(f.bulk);popupClick("OnAccept")
assert(f.count.text=="No gray quests can be abandoned." and not f.bulk.enabled and selection==100)
print("PASS gray-only panel, legacy gray fallback, per-row and bulk confirm, changed difficulty, new quests, combat, list refresh and selection restore")

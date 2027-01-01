from pathlib import Path
from lupa.lua51 import LuaRuntime
root='nqt-release2596-cpu112-smartbuff-hold/source'
base=Path('nqt-dungeon-hud-index2575/tests/dungeon-hud-index-fixture.lua').read_text().split('if mode=="churn" then')[0]
# Actual 71619-style two return values, known nonhidden held rows and
# same positive current supertracked quest ID across observed events.
test=r'''
selected=12
C_SuperTrack.IsSuperTrackingQuest=function()return true end
-- Ensure exact ordinary native quest count and complete model.
entries[#entries]=nil -- remove only the fixture's deliberately hidden sample
C_QuestLog.GetNumQuestLogEntries=function()
 local n=0;for _,e in ipairs(entries)do if not e.isHeader then n=n+1 end end
 return #entries,n
end
AT.db.questHUDCollapsed=true;AT.RefreshQuestHUD()
local beforeRows=AT.GetLevelGuideQuestLog();local beforeCount=select(2,C_QuestLog.GetNumQuestLogEntries())
assert(beforeRows[12] and beforeRows[13] and not beforeRows[12].complete)
local before=counts.redraw
if mode=="same-count-replacement" then
 for i,e in ipairs(entries)do if e.questID==13 then entries[i]={questID=21,title="Native replacement quest",isHeader=false,isHidden=false};break end end
 assert(select(2,C_QuestLog.GetNumQuestLogEntries())==beforeCount and C_SuperTrack.GetSuperTrackedQuestID()==12)
 pulse("SUPER_TRACKING_CHANGED")
 return AT.GetCachedRankQuestIDs()[21]~=nil,AT.GetLevelGuideQuestLog()[21]~=nil,counts.redraw-before
elseif mode=="same-count-readiness" then
 local orig=C_QuestLog.ReadyForTurnIn
 local ready=false
 C_QuestLog.ReadyForTurnIn=function(q)if q==12 then return ready end;return orig(q)end
 AT.RefreshQuestHUD();before=counts.redraw
 ready=true
 assert(select(2,C_QuestLog.GetNumQuestLogEntries())==beforeCount and C_SuperTrack.GetSuperTrackedQuestID()==12)
 pulse("SUPER_TRACKING_CHANGED")
 return AT.GetLevelGuideQuestLog()[12].complete,counts.redraw-before
elseif mode=="same-count-destination" then
 dest[12]=501
 assert(select(2,C_QuestLog.GetNumQuestLogEntries())==beforeCount and C_SuperTrack.GetSuperTrackedQuestID()==12)
 pulse("SUPER_TRACKING_CHANGED")
 return AT.GetLevelGuideQuestLog()[12].targetMap,counts.redraw-before
end
'''
for p in [root+'/NQT/QuestHUD.lua','nqt-questhud-structural2596/NQT/QuestHUD.lua']:
 for case in ['same-count-replacement','same-count-readiness','same-count-destination']:
  l=LuaRuntime(unpack_returned_tuples=True)
  print(p,case,l.execute(base+test,root,p,case))

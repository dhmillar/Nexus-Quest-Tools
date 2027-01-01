from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,itertools
w=Path.cwd();root=w/'nqt-release2611-announcements-v61-hold/source';src=root/'NQT/PartyProgress.lua'
assert hashlib.sha256(src.read_bytes()).hexdigest()=='4684ec77202de96d3b4404803d2429e1f1cce3981c39bfc3b62571e2e8fb2f23'
# Reconstructed from independent reviewer's explicit native fixture recipes.
# Not byte-identical to the original in-memory review; all cases run on merged module.
prefix=(w/'nqt-announcement2609-audit/quiet-ready-v48-fresh.lua').read_text().split('local oldRows=',1)[0]
common2=r"""
local oldRows=C_QuestLog.GetQuestObjectives;local mode={[100]='full',[101]='full'};local scout,count=1,1
C_QuestLog.GetQuestObjectives=function(id)native();if id==100 or id==101 then
 local r={};for i=1,8 do r[i]={type='item',text='Supplies '..id..'-'..i..': '..scout..'/3',numRequired=3,numFulfilled=scout,finished=scout==3}end
 r[9]={type='monster',text='Raiders '..id..': '..count..'/3',numRequired=3,numFulfilled=count,finished=count==3}
 if mode[id]=='prefix' then r[9]=nil elseif mode[id]=='nil' then return nil end;return r
 elseif id==102 then return nil end;return oldRows(id)end
held[102]=false;local f=init();locked=true;event(f,'ADDON_RESTRICTION_STATE_CHANGED');count=3;event(f,'QUEST_WATCH_UPDATE',100);event(f,'QUEST_WATCH_UPDATE',101);tick(5);locked=false
mode[100]='prefix';mode[101]='prefix';event(f,'PLAYER_ENTERING_WORLD',false,false);tick(.5);assert(#sent==0)
held[102]=true;event(f,'QUEST_ACCEPTED',102);tick(.1);scout=3
"""
common_after=r"""event(f,'BAG_UPDATE_DELAYED');tick(.05);event(f,'UNIT_QUEST_LOG_CHANGED','player');complete(102);tick(.1)
"""
common1=r"""
local oldRows=C_QuestLog.GetQuestObjectives;local mode='full';local scout,count=1,1
C_QuestLog.GetQuestObjectives=function(id)native();if id==100 then
 local r={};for i=1,15 do r[i]={type='item',text='Supplies '..i..': '..scout..'/3',numRequired=3,numFulfilled=scout,finished=scout==3}end
 r[16]={type='monster',text='Raiders: '..count..'/3',numRequired=3,numFulfilled=count,finished=count==3}
 if mode=='prefix' then r[16]=nil elseif mode=='nil' then return nil end;return r
 elseif id==102 then return nil end;return oldRows(id)end
held[102]=false;local f=init();FLAG=true;event(f,'ADDON_RESTRICTION_STATE_CHANGED');count=3;event(f,'QUEST_WATCH_UPDATE',100);tick(5);FLAG=false;mode='prefix';event(f,'PLAYER_ENTERING_WORLD',false,false);tick(.5);assert(#sent==0)
held[102]=true;event(f,'QUEST_ACCEPTED',102);tick(.1);scout=3
"""
one_after=r"""event(f,'BAG_UPDATE_DELAYED');tick(.05);complete(101);event(f,'UNIT_QUEST_LOG_CHANGED','player');complete(102);tick(.1);mode='nil';event(f,'PLAYER_ENTERING_WORLD',false,false);tick(2)
"""
check=r"""
local function totals(q)
 local n,h=0,0
 for i,x in ipairs(sent) do
  local group=x.message:match('%[Quest '..q..'%] x(%d+)')
  if group then n=n+tonumber(group)
  elseif x.message:find('[Quest '..q..']',1,true) then n=n+1;if x.message:find('Quest complete!',1,true) then h=h+1 end end
  if i>1 then assert(x.at-sent[i-1].at>=.999,'pacing')end
 end
 return n,h
end
assert(blockedReads==0,'restricted read')
"""
count=0
def run(label,body):
 global count
 vm=LuaRuntime(unpack_returned_tuples=True);vm.globals().arg=vm.table_from([str(src),label])
 vm.execute(prefix+body);count+=1;print('RECONSTRUCTED PASS',label,flush=True)
def b(value):return 'true' if value else 'false'
for a,c,missing in itertools.product((False,True),(False,True),('100','101','both')):
 setready=f'completed[100]={b(a)};completed[101]={b(c)}\n'
 loading=('mode[100]="nil";' if missing in ('100','both') else '')+('mode[101]="nil";' if missing in ('101','both') else '')+'event(f,"PLAYER_ENTERING_WORLD",false,false);tick(3);mode[100]="prefix";mode[101]="prefix";event(f,"BAG_UPDATE_DELAYED");tick(30)\n'
 run('R1-'+str(a)+str(c)+missing,common2+setready+common_after+loading+check+f'local n,h=totals(100);assert(n==8 and h=={int(a)});n,h=totals(101);assert(n==8 and h=={int(c)});n,h=totals(102);assert(n==1 and h==1)')
for a,delay,gate in itertools.product((False,True),(.05,1.2,2.5),(False,True)):
 body=common2+f'completed[100]={b(a)};completed[101]=true\n'+common_after+f'mode[100]="nil";mode[101]="nil";event(f,"PLAYER_ENTERING_WORLD",false,false);tick({delay});mode[100]="prefix";event(f,"BAG_UPDATE_DELAYED");tick(.3);'
 if gate:body+='locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED");'
 body+='held[101]=false;event(f,"QUEST_REMOVED",101);event(f,"QUEST_TURNED_IN",101,450,50);'
 if gate:body+='tick(.3);locked=false;event(f,"PLAYER_ENTERING_WORLD",false,false);'
 body+='tick(35)\n'+check+f'local n,h=totals(100);assert(n==8 and h=={int(a)});n,h=totals(101);assert(n==1 and h==1)'
 run('R2-'+str(a)+str(delay)+str(gate),body)
for a,delay,first in itertools.product((False,True),(100,118,121),(100,101)):
 second=201-first;expected=0 if delay==121 else (1 if a and delay==118 else 8)
 body=common2+f'completed[100]={b(a)};completed[101]={b(a)}\n'+common_after+f'mode[100]="nil";mode[101]="nil";event(f,"PLAYER_ENTERING_WORLD",false,false);tick({delay});mode[{first}]="prefix";event(f,"BAG_UPDATE_DELAYED");tick(20);mode[{second}]="prefix";event(f,"BAG_UPDATE_DELAYED");tick(20)\n'+check+f'local n,h=totals({first});assert(n=={expected} and h=={int(a and delay<121)});n,h=totals({second});assert(n==0 and h==0)'
 run('R3-'+str(a)+str(delay)+str(first),body)
for a,case in itertools.product((False,True),('load','restriction','roster','changed','departed','extra')):
 body="home=false;instance=true;instanceRoster={'Player-1-222'}\n"+common1.replace('FLAG','realmRestricted')+f'completed[100]={b(a)}\n'+one_after+'mode="prefix";realmRestricted=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED");event(f,"BAG_UPDATE_DELAYED");tick(.3);realmRestricted=false;'
 if case=='load':body+='event(f,"PLAYER_ENTERING_WORLD",false,false);'
 elif case=='restriction':body+='event(f,"ADDON_RESTRICTION_STATE_CHANGED");'
 elif case=='roster':body+='event(f,"GROUP_ROSTER_UPDATE");'
 elif case=='changed':body+='instanceRoster={"Player-1-999"};event(f,"GROUP_ROSTER_UPDATE");'
 elif case=='departed':body+='instance=false;instanceRoster={};event(f,"GROUP_ROSTER_UPDATE");'
 else:body+='instanceRoster={"Player-1-222","Player-1-333"};event(f,"PLAYER_ENTERING_WORLD",false,false);'
 expected=15 if case in ('load','restriction','roster') else 0
 body+='tick(30)\n'+check+f'local n,h=totals(100);assert(n=={expected} and h=={int(a and expected>0)});for _,item in ipairs(sent) do assert(item.channel=="INSTANCE_CHAT")end'
 run('R4-'+str(a)+case,body)
for a,case in itertools.product((False,True),('feature','master','leave','reload','provider','audience')):
 body=common1.replace('FLAG','locked')+f'completed[100]={b(a)}\n'+one_after
 if case=='feature':body+='AT.db.rankQuestPartyAnnouncements=false;AT.RefreshRankQuestAnnouncements();tick(.2);AT.db.rankQuestPartyAnnouncements=true;AT.RefreshRankQuestAnnouncements();'
 elif case=='master':body+='AT.db.enabled=false;AT.RefreshRankQuestAnnouncements();tick(.2);AT.db.enabled=true;AT.RefreshRankQuestAnnouncements();'
 elif case=='leave':body+='home=false;homeRoster={};event(f,"GROUP_ROSTER_UPDATE");tick(.2);home=true;homeRoster={"Player-1-222"};event(f,"GROUP_ROSTER_UPDATE");'
 elif case=='reload':body+='event(f,"PLAYER_ENTERING_WORLD",false,true);'
 elif case=='provider':body+='local old=C_QuestLog.GetQuestObjectives;C_QuestLog.GetQuestObjectives=function(id)return old(id)end;event(f,"GROUP_ROSTER_UPDATE");'
 else:body+='homeRoster={"Player-1-999"};event(f,"GROUP_ROSTER_UPDATE");'
 body+='mode="prefix";event(f,"BAG_UPDATE_DELAYED");event(f,"QUEST_WATCH_UPDATE",100);tick(2);event(f,"QUEST_TURNED_IN",103,450,50);tick(2);event(f,"QUEST_TURNED_IN",103,450,50);tick(2)\n'+check+'local n,h=totals(100);assert(n==0 and h==0);n,h=totals(103);assert(n==1 and h==1)'
 run('R5-'+str(a)+case,body)
assert count==60;print('MERGED RECONSTRUCTED INDEPENDENT 60/60')

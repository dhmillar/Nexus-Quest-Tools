"""Offline public-init/event 71619 announcement regression and independent attack harness.
Run: PYTHONPATH=<location of lupa> python tests/announcements-2577/run.py [source-root]
No WoW client, process, or SavedVariables access.
"""
from lupa.lua51 import LuaRuntime
from pathlib import Path
import hashlib
import sys
p=Path(__file__).resolve().parent
root=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else p.parents[1]
candidate=root/'NQT/PartyProgress.lua'
assert hashlib.sha256(candidate.read_bytes()).hexdigest()=='ef8e996e9d7d1ada8692ae52c7044d4a61d60188f614fb57f909e7d3dfc88a1b', 'exact V8 candidate required'
cases=[]
def add(file,names,argtype='file'):
    for name in names.split():cases.append((file+'.lua',name,argtype))
add('startup','settings-off join cold-guid cold-log locked-login locked-login-already-ready mute-reopen','dir')
add('reconnect','reconnect','dir')
add('channel-startup','reconnect','dir')
add('own-peer-event','reconnect','dir')
add('delivery','normal dual-equal-size dual-same-size-same dual-smaller-home instance-only dual-unreadable-instance restriction-roster same-roster-rate restrict-at-start')
add('blocked-paid',' '.join('blocked-paid-'+s for s in 'unknown prior-ready accepting accepting-blocked cold changed-audience unknown-audience provider opaque zero removed'.split()))
add('adversarial-delivery','blocked-paid-queued-loading blocked-paid-queued-loading-changed-party blocked-paid-queued-loading-provider blocked-paid-queued-loading-clock blocked-paid-queued-loading-reacquired blocked-paid-queued-loading-gate same-members-reordered new-party-queue-retire lost-native-pacing restriction-after-queue explicit-refusal mixed-queued-loading pending-log-paid-then-gate rowless-ready-paid-reorder-loading delayed-load-rowless-gated-paid')
add('held-ready','control late-log hidden hidden-removed hidden-log-exit initial-ready')
add('late-ready-paused','hidden-paused hidden-paused-removed hidden-removed-paused hidden-log-exit-paused hidden-paused-other-party initial-ready-paused')
add('late-ready-loading','hidden hidden-removed hidden-log-exit hidden-pending hidden-queued hidden-initial hidden-reload hidden-other-party hidden-provider-change')
add('hidden-paid-pacing','hidden')
add('hidden-still-hidden-loading','hidden-paused')
add('hidden-watch-unwatch','hidden')
add('own-vs-peer-log','hidden')
add('queued-ready-zone','control zone changed-roster ready-regressed restriction')
add('queued-paid-zone','control zone duplicate changed-roster restriction reaccepted')
add('paid-batch-zone','control zone zone-dupe changed-roster restriction')
add('mixed-repeat-completion','mixed')
add('long-mixed-bag-expiry','control zone zone-paid changed-roster restriction regressed bag-only expired')
add('long-no-queue','control zone changed-roster restriction ready-regressed expired bag-only')
add('home-instance-loading','instance dual')
add('mixed-real-player-events','mixed')
fails=[]
for file,name,kind in cases:
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.globals().arg=lua.table_from({1:str(root if kind=='dir' else candidate),2:name})
    try:
        lua.execute((p/file).read_text())
    except Exception as e:
        fails.append((file,name,str(e)))
        print('RED',file,name,e,flush=True)
print('TOTAL',len(cases),'PASS',len(cases)-len(fails),'RED',len(fails),flush=True)
if fails:
    print(fails)
    raise SystemExit(1)

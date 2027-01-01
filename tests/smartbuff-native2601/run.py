"""Offline recovered SmartBuff fixtures. Run from repo; candidate is exact Lua path."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import argparse,hashlib,sys
p=argparse.ArgumentParser();p.add_argument('--candidate',type=Path,required=True);p.add_argument('--baseline',type=Path);p.add_argument('--mode',choices=['native','public','developer-fresh','independent','late','original'],required=True);a=p.parse_args()
here=Path(__file__).resolve().parent
base_file=here.parent/'test-combat-debuff-glow.lua'
native=(here/'developer/native.lua').read_text()
base=base_file.read_text().split('assert(loadfile(path))')[0]
if a.mode=='native':script=base+native;cases=[None]
elif a.mode=='public':script=base+(here/'developer/public-target.lua').read_text();cases=[None]
elif a.mode=='developer-fresh':
 script=base+native.split('local path = assert(SOURCE)')[0]+(here/'developer/native-fresh.lua').read_text()
 cases=['missing-template','cold-slot','filter-refusal','provider-owner','setunit-refusal','target-replacement','native-enable-refusal','native-no-repeated']
elif a.mode=='independent':
 script=base+native.split('local path = assert(SOURCE)')[0]+(here/'independent/fresh.lua').read_text()
 cases=['first-entry-already-current-target','opaque-target-existence-then-faction','opaque-target-death-then-flags','ordinary-owner-absent-and-restored','spell-learned-notification-recovery','host-hide-refused-container-disable','container-disable-refused-host-hide','master-toggle-in-combat']
elif a.mode=='late':
 n='local partialRecover=false\n'+native.split('local path = assert(SOURCE)')[0]
 old='function b:AddDispelTypeTexture(t,opts)';assert old in n
 n=n.replace(old,old+'\n            if CASE=="partial-registered-textures" and #entry.registered==2 and not partialRecover then return false end',1)
 script=base+n+(here/'independent/late-partial.lua').read_text();cases=['late-template-first-combat','wrong-native-build','partial-registered-textures']
else:script=base_file.read_text();cases=[None]
inputs=[(a.candidate.resolve(),False)]
if a.baseline and a.mode in ('native','public'):inputs.insert(0,(a.baseline.resolve(),True))
for src,baseline in inputs:
 print('SOURCE',hashlib.sha256(src.read_bytes()).hexdigest(),flush=True)
 for c in cases:
  l=LuaRuntime(unpack_returned_tuples=True);l.globals().SOURCE=str(src);l.globals().BASELINE=baseline;l.globals().CASE=c;l.execute(script)
print('PASS portable exact source figures',a.mode,len(cases),flush=True)

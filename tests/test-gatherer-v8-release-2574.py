"""Exact release runtime: initial suite then five distinct attacks. No game client."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,csv,collections,tempfile,hashlib
from PIL import Image
root=Path(sys.argv[1] if len(sys.argv)>1 else ".").resolve()
fixtures=Path(__file__).with_name("gatherer-2574")
runtime=root/"NQT/Gatherer.lua"
assert hashlib.sha256(runtime.read_bytes()).hexdigest()=="4acdf002dc5d211ee7774467feba4d5053124492cd4e4108157557c3681c8b9b"
count=0
def run(file,*args):
    global count
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.globals().arg=vm.table_from({i:x for i,x in enumerate((str(runtime),*args),1)})
    vm.execute((fixtures/file).read_text())
    count+=1
for rep in ("generic","path","fileID"):
    for case in ("census","npc-recycle","npc-recycle-exposed","direct-no-add","recycle","exposed-recycle","eligibility","negatives"):
        run("initial-file-id.lua",case,rep)
for rep in ("genericPath","pathID","atlasConflict","opaquePath","opaqueID","empty"):
    run("initial-cursor-coherence.lua","coherence","generic",rep)
for case in ("unknown-id-positive","alias-map","provider-replace","cold-lookup","zero-bare","reentrant-target"):
    run("initial-file-id.lua",case)
for case in ("roster-pressure","pending-roster","steady-churn","style-churn"):
    run("initial-stress.lua",case)
run("initial-lookup-stress.lua","lookup-hour")
for case in ("lost-parent","denied-owned-context","same-style-fallback","transient-multiple-hide","rapid-settings"):
    run("initial-stopped-ticker.lua",case)
for case in ("input-world","context-race","rank-provider","finite-rank"):
    run("initial-stopped-lifecycle.lua",case)
print("INITIAL PASS",count)
old=count
for route in ("direct","fallback"):
    for identity in ("same","different","secret","partial-secret","provider-revoked"):
        run("test-gatherer-host-identity-lifecycle-71619.lua","ordinary-object-alias","generic",identity,route)
for case in ("direct-unbound-visible-later","ordinary-fallback-no-comparator"):
    run("test-gatherer-host-identity-lifecycle-71619.lua",case,"path")
print("PASS 1 identity and native visibility",count-old)
old=count
for case in ("anchor-loss","anchor-receipt","status-color","visible-state-geometry","same-style-layer-hidden"):
    run("pass2-world-state.lua",case)
with tempfile.TemporaryDirectory() as tmp:
    table=Path(tmp)/"measured-layers.tsv"
    run("pass2-world-atlas.lua","atlas-render-matrix",str(table))
    run("pass2-world-atlas.lua","world-transition",str(table))
    groups=collections.defaultdict(list)
    for row in csv.reader(table.open(),delimiter="\t"):
        style,scale,size,offset,layer,file,*data=row
        groups[style,scale,size,offset].append((int(layer),file,*map(float,data)))
    assert len(groups)==81
    for key,layers in groups.items():
        style,scale,size,offset=key
        scale,size,offset=map(float,(scale,size,offset))
        canvas=Image.new("RGBA",(800,800))
        for layer,file,u1,u2,v1,v2,r,g,b,a,w,h,x,y in layers:
            img=Image.open(root/"NQT"/file.split("\\")[-1]).convert("RGBA")
            W,H=img.size
            img=img.crop((round(u1*W),round(v1*H),round(u2*W),round(v2*H)))
            img=img.resize((round(w*scale),round(h*scale)),Image.Resampling.LANCZOS)
            rgba=tuple(ch.point(lambda v,f=f:round(v*f)) for ch,f in zip(img.split(),(r,g,b,a)))
            img=Image.merge("RGBA",rgba)
            assert img.getchannel("A").getextrema()[1]>=70,(key,layer)
            calc=(round(400+x*scale-img.width/2),round(400-(offset+y)*scale-img.height/2))
            canvas.alpha_composite(img,calc)
        bb=canvas.getchannel("A").getbbox()
        assert bb and 0<bb[0]<bb[2]<800 and 0<bb[1]<bb[3]<800,key
    print("PASS 81 actual measured offline atlas composites")
run("pass2-dual-host.lua","dual-host")
run("pass2-steady-hover.lua","dual-host")
print("PASS 2 native visibility, atlas, and stable mouseover",count-old)
old=count
for case in ("partial-native-readiness","zoning-combat","lueur-late-handoff"):
    run("pass3-prior.lua",case)
for case in ("mixed-profession-combat","existing-owner-reload","fallback-readiness","late-learn-npc-selection","quest-filter-npc-without-plate","native-off-on-through-zone"):
    run("pass3-final.lua",case)
print("PASS 3 professions/native feed ownership",count-old)
old=count
for case in ("different-herb","npc"):
    run("pass4-native-rebind.lua",case)
for file,scenario in (("pass4-late-provider.lua","late"),("pass4-replaced-provider.lua","replacement"),("pass4-positive-then-empty.lua","same-provider"),("pass4-native-npc.lua","npc"),("pass4-soft-v5.lua","new-soft"),("pass4-pending-npc.lua","npc"),("pass4-world-transition.lua","world"),("pass4-mixed-profession.lua","mixed")):
    run(file,scenario)
for rep in ("path","fileID"):
    run("pass4-exposed-cursor.lua","diagnostic",rep)
print("PASS 4 selection/world transition/profession",count-old)
old=count
run("pass5-mixed-session.lua","mixed-session")
print("PASS 5 mixed session 240 cycles",count-old)
print("PASS total",count,"actual Lua fixture executions and 81 atlas composites")

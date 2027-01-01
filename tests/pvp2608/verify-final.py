from pathlib import Path
import hashlib,re,sys
r=Path(sys.argv[1]).resolve();base=Path(sys.argv[2]).resolve();d=r/'evidence'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
a=sha(r/'runtime-sha256.tsv');assert a=='218d7c5cd4de59fa31fc5911036c4f8905de3c102191bd2ec1f0781336335e2e'
old={p.relative_to(base):sha(p) for f in ('NQT','NQT_Database','NQT_Terrain') for p in (base/f).rglob('*') if p.is_file()}
new={p.relative_to(r/'source'):sha(p) for f in ('NQT','NQT_Database','NQT_Terrain') for p in (r/'source'/f).rglob('*') if p.is_file()}
assert len(old)==443 and len(new)==444
assert sorted(str(n) for n in new if old.get(n)!=new[n])==['NQT/Core.lua','NQT/EnemyNPCPvPIcon.lua','NQT/NQT.toc','NQT/Options.lua','NQT_Database/NQT_Database.toc','NQT_Terrain/NQT_Terrain.toc']
assert not (old.keys()-new.keys())
assert new[Path('NQT/EnemyNPCPvPIcon.lua')]=='4d6b6bf319b33e2fcd9a7d975aad77a93323774a1fb0e629b5791eb14902bf99'
assert new[Path('NQT/Core.lua')]=='2a9df1fd01012f818a23d1c9f0810eb01dc1480b3a5616e75ae30720b7e3a585'
assert new[Path('NQT/Options.lua')]=='d612d50f598660aba7def5205803f665c94a4f0a9ec1cbc78df53139079f1eb7'
print('444 exact runtime files, six intended deltas, all other official paths byte-identical')
def keys(name):
 s=(d/name).read_text();m=re.search(r'OPTIONS\t([^\r\n]+)',s);assert m
 return set(m.group(1).split(','))
a,b=keys('settings-base.log'),keys('pvp-settings24.log')
assert len(a)==89 and len(b)==90 and b-a=={'enemyNPCPvPIcon'} and not a-b
print('TOTAL SETTINGS INVENTORY 89→90 one new PvP option, no removal')
checks={'pvp-native85.log':'TOTAL\t85\t1169','independent8.log':'TOTAL INDEPENDENT 8 354','pvp-settings24.log':'TOTAL\t24','pvp-geometry12.log':'TOTAL NAMEPLATES GEOMETRY 12/12','reminder-native54.log':'TOTAL 54/54 green 0 red','reminder-native9.log':'TOTAL 9/9 green 0 red','reminder-settings12.log':'TOTAL 12 green 0 red','reminder-both-settings12.log':'TOTAL 12 green 0 red','three-shared6.log':'TOTAL 6 0','vendor27.log':'TOTAL 27 0','vendor9.log':'TOTAL 9 0','vendor-cpu15.log':'TOTAL 15 0','core-escort9.log':'TOTAL ACTUAL MERGED ESCORT/NEXUS 9/9','core-migration1.log':'TOTAL CORE PRESERVES PRIOR REMINDER OPT-IN 1/1','search12.log':'TOTAL SEARCH 12/12 exact navigation without mutations'}
for f,m in checks.items():
 s=(d/f).read_text();assert m in s and not re.search(r'(^|\n)(?:RED|FAIL|ERROR|Traceback)\b',s),(f,m)
 print(f,m)
print('ALL EXACT MERGED GROUPS GREEN')

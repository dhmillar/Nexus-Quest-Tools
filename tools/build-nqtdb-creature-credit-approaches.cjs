"use strict";
// Distinct from a spawn map: publish corroborated dry player approaches to a live numeric objective.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,creatures,old,current,chartFile,addon='NQT',out='NQTDBCreatureCreditWalkSpots.lua',mode='creature',lootDir]=process.argv.slice(2);
const spatial=mode==='groundCreature'||mode==='groundLoot';
const repeated=mode==='multiEncounter',slots=mode==='stableCreatureSlot'||mode==='stableItemSlot',item=mode==='corpseItem'||mode==='stableItemSlot'||mode==='groundLoot',type=item?'item':'monster';
if(!['creature','corpseItem','stableCreatureSlot','stableItemSlot','multiEncounter','groundCreature','groundLoot'].includes(mode)||item&&!lootDir)throw Error('invalid mode/loot directory');
if(!chartFile)throw Error('OBS_DIR CREATURE_DIR HISTORICAL_TYPED_DIR CURRENT_TYPED_FILE VERIFIED_CHARTS_TSV ADDON [OUTPUT|--bundle]');
const locks=Object.assign({},...['historical-walk','loot-walk','extended-walk','creature-walk'].map(n=>JSON.parse(fs.readFileSync('tools/nqtdb-'+n+'-source-lock.json','utf8'))));
function get(f,tag,build){
 const t=fs.readFileSync(f,'utf8').replace(/\r\n/g,'\n');if(h.createHash('sha256').update(t).digest('hex')!==locks[p.basename(f)])throw Error('source hash '+p.basename(f));
 const j=JSON.parse(t),m=j.meta;if(m.clientBuild!==build||m.product!=='wowf'||m.license!=='CC BY 4.0'||m.dataset!==tag||m.schemaVersion!==1||tag==='quests'&&m.locale!=='enUS')throw Error('metadata');return j;
}
const f=p.join(addon,'NQTDB.lua'),orig=fs.readFileSync(f,'utf8'),nl=orig.includes('\r\n')?'\r\n':'\n';
let db=orig.replace(/\r\n/g,'\n');const key=spatial?(item?'cross-source loot terrain':'cross-source creature terrain'):repeated?'multi-encounter creature approaches':slots?(item?'verified item storage approaches':'verified creature storage approaches'):item?'located creature item approaches':'creature-credit approaches',start='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
if(db.includes(start)||db.includes(end)){const i=db.indexOf(start),j=db.indexOf(end);if(i<0||j<=i||db.indexOf(start,i+1)>=0||db.indexOf(end,j+1)>=0)throw Error('bad bounds');db=db.slice(0,i)+db.slice(j+end.length).replace(/^\n/,'')}
const existing=new Set();function remember(s){for(const m of s.matchAll(/^ *\[(\d+)\]=\{(.*)$/gm))for(const i of m[2].matchAll(/\[(\d+)\]=/g))existing.add(m[1]+':'+i[1]);}
for(const k of ['ObjectiveSpots','ObjectPickupApproaches','TargetedItemApproaches','ExactDuplicateApproaches']){const s=db.split('db.'+k+'={')[1];if(!s)throw Error('missing primary');remember(s.split('\n}',1)[0])}
for(const key of ['historical monster approaches','corroborated corpse item approaches','corroborated object item approaches','extended historical approaches',...(item||slots||repeated?['creature-credit approaches','object-credit approaches']:[]),...(slots||repeated?['located creature item approaches']:[]),...(repeated?['verified creature storage approaches','verified item storage approaches']:[]),...(spatial?['creature-credit approaches','object-credit approaches','located creature item approaches','verified creature storage approaches','verified item storage approaches','multi-encounter creature approaches',...(item?['cross-source creature terrain']:[])]:[])]){
 const s=db.split('-- BEGIN NQTDB '+key+' (generated)\n')[1];if(!s)throw Error('merge '+key+' before rebuilding this module');const section=s.split('-- END NQTDB '+key)[0].match(/local (?:supplemental|new)=\{([\s\S]*?)\n\}/);if(!section)throw Error('invalid '+key);remember(section[1])
}
const cat=new Map();
for(const line of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').split(/\r?\n/)){
 const m=line.match(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),\{(.*)\}\},/);
 if(m)cat.set(m[1],{title:JSON.parse(m[2]),obj:Array.from(m[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g),v=>v.slice(1).map(Number))});
}if(cat.size<5500)throw Error('local catalogue');
const charts=new Map(),W=new Map([0,1,2991].map(n=>[n,readWorld(n,addon,spatial)]));
for(const line of fs.readFileSync(chartFile,'utf8').trim().split(/\r?\n/).slice(1)){
 const a=line.split('\t').map(Number);if(a[2]===3&&a[8]>0&&a[9]<=2)charts.set(a[0],a);
}
if(charts.size<30)throw Error('verified chart coverage');
const safe=z=>{const c=z&&charts.get(z.uiMap);return c&&c[1]===z.instance&&W.has(z.instance)&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1&&Math.hypot(z.worldX-(c[6]-(c[6]-c[4])*z.mapY),z.worldY-(c[7]-(c[7]-c[5])*z.mapX))<3;};
const id=n=>Number.isSafeInteger(n)&&n>0;
const near=(x,y,d)=>x.uiMap===y.uiMap&&x.instance===y.instance&&Math.hypot(x.worldX-y.worldX,x.worldY-y.worldY)<=d;
const rows=new Map(),wrong=new Set();
for(const file of Object.keys(locks).filter(s=>s.endsWith('-quests.enUS.json')).sort()){
 const build=file.split('-')[0],qs=get(build.endsWith('.71139')?current:p.join(old,file),'quests',build).quests;
 for(const [q,raw] of Object.entries(qs)){
  const c=cat.get(q);if(!c||!Array.isArray(raw.objectives))continue;
  for(let index=0;index<c.obj.length;index++){
   const k=q+':'+(index+1),[kind,npc,required]=c.obj[index],o=raw.objectives[index];
   if(existing.has(k)||kind!==(item?2:1)||!id(npc)||!id(required))continue;
   // C_QuestLog and the archived quest book display ordinal are not internal storage slots.
   // A nonidentity layout must be stable across complete books, with one exact slot and record for each eligible row.
   const stableSlot=(slots||repeated)&&raw.objectives.length===c.obj.length&&Number.isSafeInteger(o?.storageIndex)&&o.storageIndex>=0&&o.storageIndex<128&&raw.objectives.filter(v=>v.storageIndex===o.storageIndex).length===1;
   if(slots&&o?.storageIndex===index){wrong.add(k);continue}
   if(raw.title!==c.title||o?.type!==type||(!slots&&!repeated&&o.storageIndex!==index||(slots||repeated)&&!stableSlot)||o.objectId!==npc||o.amount!==required||!id(o.id)||raw.objectives.filter(a=>a.type===type&&a.objectId===npc&&a.amount===required).length!==1){wrong.add(k);continue}
   let a=rows.get(k);if(!a)rows.set(k,a={q:+q,i:index+1,npc,required,objectID:o.id,slot:o.storageIndex,typed:new Set(),gains:[]});
   if(a.objectID!==o.id||(slots||repeated)&&a.slot!==o.storageIndex)wrong.add(k);a.typed.add(build);
  }
 }
}
let ground=null;
if(spatial){
 const raw=fs.readFileSync(process.env.NQT_VERIFIED_CLASSIC_GRID);
 if(h.createHash('sha256').update(raw).digest('hex')!=='de18381207068f420b3cef026f65d3d30d402f909859a4fc8a4b6fd4d422dbeb')throw Error('cross-source spatial index failed checksum');
 ground=JSON.parse(raw);
}
const terrainWitness=(npc,z)=>{
 const here=locate(W,z);if(here.status!=='dryCell')return false;const heights=W.get(z.instance).heights;
 const height=heights.get(here.tileKey)[here.offset];
 return ground[npc]?.some(a=>{
  if(a[0]!==z.instance||Math.hypot(z.worldX-a[1],z.worldY-a[2])>18||Math.abs(a[3]-height)>8)return false;
  const home=locate(W,{instance:a[0],worldX:a[1],worldY:a[2]});
  return home.status==='dryCell'&&Math.abs(heights.get(home.tileKey)[home.offset]-a[3])<=6;
 });
};
const links=new Map(),exactWindows=new Map();const byNum=item?new Set():new Set(Array.from(rows.values(),a=>a.npc));
if(item)for(const file of Object.keys(locks).filter(s=>s.endsWith('-loot.json')).sort()){
 const b=file.split('-')[0],j=get(p.join(lootDir,file),'loot',b);if(j.format!==3)throw Error('loot format');
 for(const [key,r]of Object.entries(j.sources||{})){
  const n=key.match(/^npc:(\d+)\|quest(?:\|group)?$/);if(!n||!id(r.sources)||!id(r.windows))continue;
  for(const [q,qr]of Object.entries(r.quests||{}))for(const [it,x]of Object.entries(qr.items||{})){
   const v=r.items?.[it];if(!v||v.quest!==true||!id(qr.sources)||!id(qr.windows)||!id(x.drops)||x.drops>qr.windows||(x.shared||0)!==0)continue;
   const k=q+':'+it,z=links.get(k)||new Map();links.set(k,z);const sources=z.get(+n[1])||new Map();z.set(+n[1],sources);
   sources.set(b,!!sources.get(b)||x.drops>=2&&qr.sources>=2);byNum.add(+n[1]);
   // A source position can be attributed without mixing items only when every loot window in this
   // record actually dropped the exact required item in the quest context. This is not a drop-rate claim.
   if(r.windows===qr.windows&&x.drops===r.windows){
    const list=exactWindows.get(k)||[];for(const z of (r.positions||[]).filter(z=>safe(z)&&locate(W,z).status==='dryCell'))list.push({b,z,npc:+n[1]});exactWindows.set(k,list);
   }
  }
 }
}
const seen=new Map();
const buildNames=Object.keys(locks).filter(f=>f.endsWith('-creatures.json')).sort();
for(const name of buildNames){
 const build=name.split('-')[0],mobs=get(p.join(creatures,name),'creatures',build).creatures,goals=get(p.join(obs,build+'-objectives.json'),'objectives',build).quests;
 for(const n of byNum){
  const src=mobs[n];if(!src||!id(src.sources)||!id(src.seen))continue;let a=seen.get(n);if(!a)seen.set(n,a=[]);
  for(const z of (src.positions||[]).filter(safe))a.push({z,build,deaths:src.deaths||0});
 }
 for(const [q,os]of Object.entries(goals))for(const [i,o]of Object.entries(os)){
  const a=rows.get(q+':'+i);if(!a||o.type!==type||o.required!==a.required||!id(o.gains)||!id(o.sources))continue;
  // If the progress export has no same-build typed quest cache, require exact identity across two separate
  // matching build templates + a geographically matching source creature in the SAME build below.
  // A neighbouring published Forever build may have no cached quest book, not a contrary one.
  // Require three consistent complete templates, an immediately adjacent dated archive, and all three
  // SAME-build exact numeric creature and credit event pairs before its positions can be selected.
  const adjacent=buildNames.indexOf(name),nearestBook=repeated&&a.typed.size>=3&&[buildNames[adjacent-1],buildNames[adjacent+1]].some(f=>f&&a.typed.has(f.split('-')[0]));
  if(!a.typed.has(build)&&(spatial||slots||repeated&&!nearestBook||a.typed.size<2))continue;
  if(repeated&&(a.required<3||o.gains<3))continue;
  for(const z of (o.positions||[]).filter(z=>safe(z)&&locate(W,z).status==='dryCell'))a.gains.push({z,build});
 }
}
const output=new Map();let n=0,np=0;
for(const [k,a]of rows){
 if(wrong.has(k)||(slots||repeated)&&a.typed.size<2)continue;const sight=seen.get(a.npc)||[],gains=a.gains.slice().reverse(),pts=[];
 const repeatedPoints=new Set();
 if(repeated){
  const batches=new Map();
  for(const x of gains){
   if(!sight.some(y=>y.build===x.build&&y.deaths>=3&&near(x.z,y.z,6)))continue;
   const b=batches.get(x.build+':'+x.z.uiMap)||[];batches.set(x.build+':'+x.z.uiMap,b);
   if(!b.some(y=>near(x.z,y.z,24)))b.push(x);
  }
  // These are separate coordinate pairs from an exact creature/death dataset and the quest-counter dataset;
  // no second-player claim. Every published point must match; evidence from a different map cannot promote it.
  for(const b of batches.values())if(b.length>=3)for(const x of b)repeatedPoints.add(x);
 }
 for(const x of gains){
  if(spatial){
   if(a.typed.size<2)continue;
   const mobs=item?[...(links.get(a.q+':'+a.npc)||[])].filter(([,builds])=>builds.has(x.build)).map(([n])=>n):[a.npc];
   if(!mobs.some(n=>terrainWitness(n,x.z)&&(seen.get(n)||[]).some(y=>y.build===x.build&&y.deaths>0&&near(x.z,y.z,12))))continue;
  }else if(repeated){if(!repeatedPoints.has(x))continue}
  else if(item){
   let yes=false;
   for(const [npc,builds]of links.get(a.q+':'+a.npc)||[]){
    if(!builds.has(x.build))continue;
    const at=seen.get(npc)||[];
    if(at.some(y=>y.build===x.build&&near(x.z,y.z,12)) &&
       (builds.size>=2&&at.some(y=>y.build!==x.build&&near(x.z,y.z,60)) ||
        builds.get(x.build)&&at.some(y=>y.build!==x.build&&near(x.z,y.z,20)))){yes=true;break}
   }
   if(!yes)continue;
  }else{
   if(!sight.some(y=>y.build===x.build&&near(x.z,y.z,20)))continue;
   if(!sight.some(y=>y.build!==x.build&&near(x.z,y.z,60)))continue;
  }
  if(pts.some(z=>near(x.z,z,38)))continue;pts.push(x.z);if(pts.length===6)break;
 }
 if(item&&!spatial){
  const k=a.q+':'+a.npc;for(const w of (exactWindows.get(k)||[]).slice().reverse()){
   if(pts.length>=6)break;
   // This anchor is the actual, source-exclusive looting position. Independently require the exact
   // quest/item credit at this spot and either a separate window/build source or independent nearby sighting.
   const own=gains.some(g=>g.build===w.b&&near(w.z,g.z,25)),other=gains.some(g=>g.build!==w.b&&near(w.z,g.z,15));
   const link=links.get(k)?.get(w.npc),sight=seen.get(w.npc)||[];
   const corroborated=other||own&&(link?.size>=2||sight.some(y=>y.build!==w.b&&near(w.z,y.z,35)));
   if(corroborated&&!pts.some(z=>near(w.z,z,38)))pts.push(w.z);
  }
 }
 if(!pts.length)continue;if(!output.has(a.q))output.set(a.q,[]);
 output.get(a.q).push([a.i,'['+a.i+']={"'+type+'",'+a.npc+','+a.required+',{'+pts.map(z=>'{'+[z.uiMap,z.mapX,z.mapY].join(',')+'}').join(',')+'},nil,'+a.objectID+'}']);n++;np+=pts.length;
}
const b=[start,'-- Adapted from Efficient Games (https://efficient.games), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).','-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf',...(spatial?['-- Classic comparison: CMaNGOS Classic-DB commit 04bc47631b680b99cdfeee88488dafb5e871c207 (GPL-3.0); see ClassicDB.COPYRIGHT.md. Only measured Forever approach points are emitted.']:[]),spatial?'-- Recorded Forever approach: exact live quest identity, same-build creature encounter and credit were independently cross-checked against the pinned Classic dry-world spawn. Not a static spawn or a drop rate.':repeated?'-- At least three distinct same-map numeric creature encounters within six yards of matching quest credit, separated by over 24 yards.':item?'-- Quest-specific drop, player credit, exact creature present, independent corroboration. No rate or spawn inferred.':'-- Exact creature ID at a corroborated player credit location. Not a spawn coordinate; no guessed geometry.','do','local new={',...[...output].sort((a,b)=>a[0]-b[0]).map(([q,rs])=>' ['+q+']={'+rs.sort((a,b)=>a[0]-b[0]).map(z=>z[1]).join(',')+'},'),'}','for q,rs in pairs(new) do',' local t=db.ExactDuplicateApproaches[q] or {};db.ExactDuplicateApproaches[q]=t',' for i,r in pairs(rs) do if not t[i] then t[i]=r end end','end','end',end,''].join('\n');
if(out==='--bundle'){const u=(db.trimEnd()+'\n'+b).replace(/\n/g,nl);if(orig!==u)fs.writeFileSync(f,u)}else fs.writeFileSync(out,b);
console.log(JSON.stringify({quests:output.size,objectives:n,points:np,zoneCharts:charts.size}));

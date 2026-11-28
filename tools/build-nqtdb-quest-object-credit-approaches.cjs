"use strict";
// Validate actual numbered in-game interact objectives against this product and the shipped Level Guide.
// A parser's legacy type 3/ID 0 is not an entity; never route based on that zero or a count.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,old,current,chartFile,addon='NQT',out='NQTDBObjectCredit.lua']=process.argv.slice(2);
if(!chartFile)throw Error('OBS_DIR HISTORICAL_TYPED_DIR CURRENT_QUEST_JSON VERIFIED_CHARTS_TSV ADDON [FILE|--bundle]');
const locks=Object.assign({},...['historical-walk','loot-walk','extended-walk'].map(n=>JSON.parse(fs.readFileSync('tools/nqtdb-'+n+'-source-lock.json','utf8'))));
Object.assign(locks,JSON.parse(fs.readFileSync('tools/nqtdb-stationary-handin-source-lock.json','utf8')));
function get(file,b,kind){const t=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n');if(h.createHash('sha256').update(t).digest('hex')!==locks[p.basename(file)])throw Error('source hash '+file);
 const j=JSON.parse(t),m=j.meta;if(m.license!=='CC BY 4.0'||m.schemaVersion!==1||m.product!=='wowf'||m.clientBuild!==b||m.dataset!==kind||kind==='quests'&&m.locale!=='enUS')throw Error('metadata '+file);return kind==='npcs'?j:j.quests}
const id=n=>Number.isSafeInteger(n)&&n>0;
const file=p.join(addon,'NQTDB.lua'),orig=fs.readFileSync(file,'utf8'),nl=orig.includes('\r\n')?'\r\n':'\n';
let db=orig.replace(/\r\n/g,'\n');const key='object-credit approaches',start='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
if(db.includes(start)||db.includes(end)){const i=db.indexOf(start),j=db.indexOf(end);if(i<0||j<=i||db.indexOf(start,i+1)>=0||db.indexOf(end,j+1)>=0)throw Error('damaged block');db=db.slice(0,i)+db.slice(j+end.length).replace(/^\n/,'')}
const existing=new Set();function remember(s){for(const l of s.matchAll(/^ *\[(\d+)\]=\{(.*)$/gm))for(const m of l[2].matchAll(/\[(\d+)\]=/g))existing.add(l[1]+':'+m[1])}
for(const k of ['ObjectiveSpots','ObjectPickupApproaches','TargetedItemApproaches','ExactDuplicateApproaches']){const t=db.split('db.'+k+'={')[1];if(!t)throw Error('missing '+k);remember(t.split('\n}',1)[0])}
for(const t of db.matchAll(/-- BEGIN NQTDB ([^\n]+?) \(generated\)\n([\s\S]*?)-- END NQTDB \1/g)){const m=t[2].match(/local (?:supplemental|new)=\{([\s\S]*?)\n\}/);if(m)remember(m[1])}
const cat=new Map(),info=new Map();
for(const l of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').split(/\r?\n/)){
 const m=l.match(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),\{(.*)\}\},/);if(m)cat.set(m[1],{title:JSON.parse(m[2]),obj:Array.from(m[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g),v=>v.slice(1).map(Number))})
}
for(const l of fs.readFileSync(p.join(addon,'LevelGuideObjectiveText.lua'),'utf8').split('AT.LevelGuideInteractionDetails={')[1].split(/\r?\n/)){
 const m=l.match(/^ \[(\d+)\]=\{(.*)\},$/);if(m)info.set(m[1],Array.from(m[2].matchAll(/\{("(?:\\.|[^"\\])*"),(\d+)\}/g),r=>[JSON.parse(r[1]),+r[2]]));
}if(cat.size<5500||info.size<100)throw Error('unexpected current catalogue');
const charts=new Map(),W=new Map([0,1,2991].map(n=>[n,readWorld(n,addon)]));
for(const l of fs.readFileSync(chartFile,'utf8').trim().split(/\r?\n/).slice(1)){const c=l.split('\t').map(Number);if(c[2]===3&&c[8]>0&&c[9]<=2)charts.set(c[0],c)}
const safe=z=>{const c=z&&charts.get(z.uiMap);return c&&c[1]===z.instance&&W.has(z.instance)&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1&&Math.hypot(z.worldX-(c[6]-(c[6]-c[4])*z.mapY),z.worldY-(c[7]-(c[7]-c[5])*z.mapX))<3};
const near=(a,b,n)=>a.instance===b.instance&&a.uiMap===b.uiMap&&Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY)<=n;
const groups=new Map(),blocked=new Set();
for(const name of Object.keys(locks).filter(f=>f.endsWith('-quests.enUS.json')).sort()){
 const build=name.split('-')[0],qs=get(build.endsWith('.71139')?current:p.join(old,name),build,'quests'),os=get(p.join(obs,build+'-objectives.json'),build,'objectives');
 for(const [q,r]of Object.entries(qs)){
  const c=cat.get(q),details=info.get(q);if(!c||!details||!Array.isArray(r.objectives))continue;
  for(let i=0;i<c.obj.length;i++){
   const k=q+':'+(i+1),o=r.objectives[i],[type,target,req]=c.obj[i];if(existing.has(k)||type!==3||target!==0||!id(req))continue;
   // Display order and storage index are *not* interchangeably safe. Require both; skip quests with reordered records.
   if(r.title!==c.title||o?.type!=='gameObject'||o.storageIndex!==i||!id(o.id)||!id(o.objectId)||o.amount!==req||typeof o.text!=='string'||!o.text.trim()||o.text.length>130||/[\x00-\x1f\\|]/.test(o.text)||r.objectives.filter(z=>z.text===o.text||z.id===o.id||z.type==='gameObject'&&z.objectId===o.objectId).length!==1||details.filter(z=>z[0]===o.text&&z[1]===req).length!==1){blocked.add(k);continue}
   let a=groups.get(k);if(!a)groups.set(k,a={q:+q,i:i+1,object:o.objectId,req,id:o.id,text:o.text,zs:[],builds:new Set(),single:c.obj.filter(v=>v[0]===type&&v[2]===req).length===1});
   if(a.id!==o.id||a.object!==o.objectId||a.text!==o.text){blocked.add(k);continue}
   a.builds.add(build);const v=os[q]?.[i+1];if(v?.type!=='object'||v.required!==req||!id(v.sources)||!id(v.gains))continue;
   for(const z of (v.positions||[]).filter(safe))a.zs.push({b:build,z,dry:locate(W,z).status==='dryCell'});
  }
 }
}
const wanted=new Set(Array.from(groups.values(),a=>a.object)),source=new Map();
for(const file of Object.keys(locks).filter(s=>s.endsWith('-npcs.json')).sort()){
 const b=file.split('-')[0],npcs=get(p.join(obs,file),b,'npcs'),other=!locks[b+'-quests.enUS.json']?get(p.join(obs,b+'-objectives.json'),b,'objectives'):null;
 for(const id of wanted){const r=npcs.approached?.[id],os=source.get(id)||[];
  if(typeof r?.name==='string'&&r.name.length>0&&r.sources>0&&r.times>0){
   for(const z of (r.positions||[]).filter(safe))os.push({b,z});source.set(id,os);
  }
 }
 if(other)for(const [k,a] of groups){const row=other[a.q]?.[a.i];if(a.builds.size>=2&&a.single&&!blocked.has(k)&&row?.type==='object'&&row.required===a.req&&id(row.gains)&&id(row.sources))
  for(const z of (row.positions||[]).filter(safe))a.zs.push({b,z,referenceOnly:true});
 }
}
const outq=new Map();let nr=0,np=0;
for(const [k,a]of groups){
 if(blocked.has(k))continue;const keep=[];for(const v of a.zs.slice().reverse()){
  // Unlike a farming area, this is a specific lever/nest/sign. Demand a close (<12yd) distinct-build repeat.
  const seen=source.get(a.object)||[];
  const repeated=a.zs.some(b=>b.b!==v.b&&near(b.z,v.z,12));
  const objectConfirmed=seen.some(b=>b.b===v.b&&near(b.z,v.z,5))&&seen.some(b=>b.b!==v.b&&near(b.z,v.z,8));
  if(!v.referenceOnly&&v.dry&&(repeated||objectConfirmed)&&!keep.some(b=>near(b,v.z,20)))keep.push(v.z);
  if(keep.length===5)break;
 }if(!keep.length)continue;
 if(!outq.has(a.q))outq.set(a.q,[]);outq.get(a.q).push([a.i,'['+a.i+']={"object",'+a.object+','+a.req+',{'+keep.map(z=>'{'+[z.uiMap,z.mapX,z.mapY].join(',')+'}').join(',')+'},nil,'+a.id+','+JSON.stringify(a.text)+'}']);nr++;np+=keep.length;
}
const block=[start,'-- Adapted from Efficient Games (https://efficient.games), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).','-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf','-- Repeated game-object credit approaches (not object spawn coordinates); exact record/entity or unique English objective required.','do','local supplemental={',...[...outq].sort((a,b)=>a[0]-b[0]).map(([q,rs])=>' ['+q+']={'+rs.sort((a,b)=>a[0]-b[0]).map(v=>v[1]).join(',')+'},'),'}','for q,rs in pairs(supplemental) do',' local t=db.ExactDuplicateApproaches[q] or {};db.ExactDuplicateApproaches[q]=t',' for i,r in pairs(rs) do if not t[i] then t[i]=r end end','end','end',end,''].join('\n');
if(out==='--bundle'){const u=(db.trimEnd()+'\n'+block).replace(/\n/g,nl);if(u!==orig)fs.writeFileSync(file,u)}else fs.writeFileSync(out,block);
console.log(JSON.stringify({quests:outq.size,objectives:nr,positions:np}));

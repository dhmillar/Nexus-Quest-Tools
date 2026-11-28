"use strict";
// Older exporter kept the first sample in each 2%-wide chart bucket. Some buckets kept only
// obstructed points despite the signed SAME event row reporting further adjacent dry samples.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,old,current,addon='NQT',out='NQTDBDrySampleRecovery.lua']=process.argv.slice(2);
const pinned=Object.assign({},...['tools/nqtdb-historical-walk-source-lock.json','tools/nqtdb-loot-walk-source-lock.json'].map(x=>JSON.parse(fs.readFileSync(x,'utf8'))));
function get(file,tag){
 const raw=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n'),f=p.basename(file);if(h.createHash('sha256').update(raw).digest('hex')!==pinned[f])throw Error('source lock '+f);
 const d=JSON.parse(raw),m=d.meta;if(m.clientBuild!==f.split('-')[0]||m.schemaVersion!==1||m.product!=='wowf'||m.license!=='CC BY 4.0'||m.dataset!==tag||tag==='quests'&&m.locale!=='enUS')throw Error('wrong source');
 return d.quests;
}
const db=fs.readFileSync(p.join(addon,'NQTDB.lua'),'utf8').replace(/\r\n/g,'\n').split('db.ObjectiveSpots={')[1].split('\n}',1)[0];
const kind={monster:1,item:2,object:3},cat=new Map(),world=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)]));
for(const l of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').split(/\r?\n/)){
 const m=l.match(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),\{(.*)\}\},/);
 if(m)cat.set(m[1],{title:JSON.parse(m[2]),obj:[...m[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g)].map(m=>m.slice(1).map(Number))});
}
const R=new Map(),key=(m,u,v)=>m+':'+Number(u).toFixed(4)+':'+Number(v).toFixed(4);
for(const qm of db.matchAll(/^\s*\[(\d+)\]=\{(.*)/gm)){
 const q=qm[1],c=cat.get(q);if(!c)continue;
 for(const r of qm[2].matchAll(/\[(\d+)\]=\{"(monster|item|object)",(\d+),(\d+),\{((?:\{\d+,[\d.]+,[\d.]+\},?)+)\}\}/g)){
  const [i,t,n]=[+r[1],+r[3],+r[4]],e=c.obj[i-1];
  if(!e||e[0]!==kind[r[2]]||e[1]!==t||e[2]!==n)throw Error('baseline identity '+q+':'+i);
  const points=[...r[5].matchAll(/\{(\d+),([\d.]+),([\d.]+)\}/g)].map(m=>m.slice(1).map(Number));
  R.set(q+':'+i,{q,i,t,n,type:r[2],initial:points,seen:new Map(),candidates:new Map(),block:false});
 }
}
if(R.size<600)throw Error('failed to parse original objective approach table');
const valid=x=>world.has(x.instance)&&Number.isFinite(x.worldX)&&Number.isFinite(x.worldY)&&x.mapX>0&&x.mapX<1&&x.mapY>0&&x.mapY<1;
for(const fn of Object.keys(pinned).filter(f=>f.endsWith('-objectives.json')).sort()){
 const build=fn.split('-')[0],qsFile=build+'-quests.enUS.json',qs=pinned[qsFile]?get(build.endsWith('.71139')?current:p.join(old,qsFile),'quests'):null;
 const O=get(p.join(obs,fn),'objectives');
 for(const[q,os]of Object.entries(O))for(const[i,r]of Object.entries(os)){
  const cur=R.get(q+':'+i);if(!cur||r.type!==cur.type||r.required!==cur.n||r.gains<2)continue;
  const raw=qs?.[q],e=raw?.objectives?.[+i-1],pts=(r.positions||[]).filter(valid);
  const signed=raw&&raw.title===cat.get(q).title&&e?.type===cur.type&&e.storageIndex===+i-1&&e.objectId===cur.t&&e.amount===cur.n&&Number.isSafeInteger(e.id)&&e.id>0;
  if(raw?.objectives&&!signed){cur.block=true;continue}
  // Candidate and retained source sample must coexist in this particular original client build/event row.
  const base=new Set(cur.initial.map(v=>key(...v))),belongs=pts.some(z=>base.has(key(z.uiMap,z.mapX,z.mapY)));
  for(const z of pts){
   const k=key(z.uiMap,z.mapX,z.mapY),status=locate(world,z).status;
   if(base.has(k)){
    const prev=cur.seen.get(k);if(prev&&prev!==status)cur.block=true;cur.seen.set(k,status);
   }else if(signed&&belongs&&status==='dryCell'&&cur.initial.some(b=>b[0]===z.uiMap&&Math.floor(b[1]*50)===Math.floor(z.mapX*50)&&Math.floor(b[2]*50)===Math.floor(z.mapY*50))){
    cur.candidates.set(k,z);
   }
  }
 }
}
const rows=[];
for(const d of R.values()){
 if(d.block||!d.candidates.size||d.initial.some(pt=>!d.seen.has(key(...pt))||d.seen.get(key(...pt))==='dryCell'))continue;
 const chosen=[];
 for(const z of d.candidates.values()){
  if(chosen.every(v=>v.uiMap!==z.uiMap||Math.hypot(v.worldX-z.worldX,v.worldY-z.worldY)>=6))chosen.push(z);
  if(chosen.length>=4)break;
 }
 if(chosen.length)rows.push([d,chosen]);
}
const lines=['-- Dry progress samples lost to coordinate-bucket deduplication; exact same build, stored row and objective.','-- Efficient Games Forever observations (CC BY 4.0): https://efficient.games','-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf | https://creativecommons.org/licenses/by/4.0/','-- Existing native/recorded goals remain; these are additional real progress positions, never straight connectors.','local _,AT=...','local db=AT.NQTDB','if not db then return end','local recovery={'];
for(const[d,ps]of rows)lines.push(' {'+[d.q,d.i,JSON.stringify(d.type),d.t,d.n].join(',')+',{'+d.initial.map(v=>'{'+v.join(',')+'}').join(',')+'},{'+ps.map(z=>'{'+[z.uiMap,z.mapX,z.mapY].join(',')+'}').join(',')+'}},');
lines.push('}','for _,a in ipairs(recovery) do',' local original=db.ObjectiveSpots[a[1]];original=original and original[a[2]]',' if original and original[1]==a[3] and original[2]==a[4] and original[3]==a[5] and #original[4]==#a[6] then','  local same=true','  for i,p in ipairs(a[6]) do local r=original[4][i];if r[1]~=p[1] or r[2]~=p[2] or r[3]~=p[3] then same=false;break end end','  if same then for _,p in ipairs(a[7]) do original[4][#original[4]+1]=p end end',' end','end','');if(out==='--bundle'){
 const f=p.join(addon,'NQTDB.lua'),old=fs.readFileSync(f,'utf8'),base=old.replace(/\r\n/g,'\n');
 const marker='dry objective sample recovery',begin='-- BEGIN NQTDB '+marker+' (generated)',end='-- END NQTDB '+marker;
 const i=base.indexOf(begin+'\n'),j=base.indexOf(end);
 if((i<0)!==(j<0)||i>=0&&(j<=i||base.indexOf(begin,i+1)!==-1||base.indexOf(end,j+1)!==-1))throw Error('damaged recovery block');
 const block=begin+'\n'+lines.slice(0,lines.indexOf('local _,AT=...')).join('\n')+'\ndo\n'+lines.slice(lines.indexOf('local recovery={')).join('\n')+'end\n'+end+'\n';
 const next=i<0?base.trimEnd()+'\n'+block:base.slice(0,i)+block+base.slice(j+end.length).replace(/^\n/,'');
 const content=old.includes('\r\n')?next.replace(/\n/g,'\r\n'):next;if(content!==old)fs.writeFileSync(f,content);
}else fs.writeFileSync(out,lines.join('\n'));console.log({objectives:rows.length,points:rows.reduce((sum,r)=>sum+r[1].length,0),ids:rows.map(r=>r[0].q)});


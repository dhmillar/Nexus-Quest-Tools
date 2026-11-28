"use strict";
// Run both historical/corroborated importers with NQT_EXTENDED_WALK_SOURCES=1; see source locks.
// Only add identities absent from earlier validated providers. Never overwrite newer evidence.
const fs=require('node:fs'),p=require('node:path');
const [dir,monster,corpse,object,output]=process.argv.slice(2);
if(!dir||!object)throw Error('usage ADDON EXT_MONSTER EXT_CORPSE EXT_OBJECT [PREVIEW_LUA]');
const file=p.join(dir,'NQTDB.lua'),raw=fs.readFileSync(file,'utf8'),nl=raw.includes('\r\n')?'\r\n':'\n';
let db=raw.replace(/\r\n/g,'\n');
const key='extended historical approaches',start='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
let a=db.indexOf(start),b=db.indexOf(end);if(a>=0||b>=0){
 if(a<0||b<=a||db.indexOf(start,a+1)>=0||db.indexOf(end,b+1)>=0)throw Error('broken extended markers');
 db=db.slice(0,a)+db.slice(b+end.length).replace(/^\n/,'');
}
const existing=new Set();
function scan(body){
 for(const m of body.matchAll(/^\s*\[(\d+)\]=\{(.*)/gm))for(const z of m[2].matchAll(/\[(\d+)\]=/g))existing.add(m[1]+':'+z[1]);
}
for(const k of ['ObjectiveSpots','ObjectPickupApproaches','TargetedItemApproaches','ExactDuplicateApproaches']){
 const s=db.split('db.'+k+'={')[1];if(!s)throw Error('missing primary '+k);scan(s.split('\n}',1)[0]);
}
for(const key of ['historical monster approaches','corroborated corpse item approaches','corroborated object item approaches']){
 const matched=db.split('-- BEGIN NQTDB '+key+' (generated)\n')[1];if(!matched)throw Error('missing newer '+key);
 scan(matched.split('-- END NQTDB '+key)[0].split('local supplemental={')[1].split('\n}',1)[0]);
}
const out=new Map(),num={monster:0,corpse:0,object:0};let points=0;
for(const [category,file] of [['monster',monster],['corpse',corpse],['object',object]]){
 const text=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n');if(!text.includes('CC BY 4.0')||!text.includes('local supplemental={'))throw Error('bad input '+file);
 for(const line of text.split('local supplemental={')[1].split('\n}',1)[0].split('\n').filter(s=>s.trim())){
  const q=line.match(/^ \[(\d+)\]=\{(.*)\},$/);if(!q)throw Error('invalid source row '+line);
  const re=/\[(\d+)\]=\{"(item|monster)",(\d+),(\d+),\{((?:\{\d+,[\d.]+,[\d.]+\},?)+)\},nil,(\d+)\}/g,ms=[...q[2].matchAll(re)];
  if(!ms.length||ms.map(o=>o[0]).join(',')!==q[2])throw Error('source grammar '+q[1]);
  for(const m of ms){
   if(m[2]!== (category==='monster'?'monster':'item') || +m[3]<1||+m[4]<1||+m[6]<1)throw Error('bad identity');
   const key=q[1]+':'+m[1];if(existing.has(key))continue;
   const ps=Array.from(m[5].matchAll(/\{(\d+),([\d.]+),([\d.]+)\}/g));if(!ps.length||ps.some(z=>+z[1]<1400||+z[2]<=0||+z[2]>=1||+z[3]<=0||+z[3]>=1))throw Error('bad coordinate');
   existing.add(key);if(!out.has(+q[1]))out.set(+q[1],[]);out.get(+q[1]).push([+m[1],m[0]]);num[category]++;points+=ps.length;
  }
 }
}
const body=[start,'-- Additional exact quest-objective player approaches from build-paired historical observations.',
'-- Data: Efficient Games (https://efficient.games), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).',
'-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/data/wowf',
'-- Normalized records and hash-pinned inputs: tools/nqtdb-extended-walk-source-lock.json.',
'do','local supplemental={',...[...out].sort((a,b)=>a[0]-b[0]).map(([q,a])=>' ['+q+']={'+a.sort((a,b)=>a[0]-b[0]).map(a=>a[1]).join(',')+'},'),'}',
'for q,rs in pairs(supplemental) do',' local prev=db.ExactDuplicateApproaches[q]',' if not prev then db.ExactDuplicateApproaches[q]=rs else',
'  for index,r in pairs(rs) do if not prev[index] then prev[index]=r end end',' end','end','end',end,''].join('\n');
if(output)fs.writeFileSync(output,body);else{const updated=(db.trimEnd()+'\n'+body).replace(/\n/g,nl);if(updated!==raw)fs.writeFileSync(file,updated)}
console.log(JSON.stringify({quests:out.size,rows:num,points}));

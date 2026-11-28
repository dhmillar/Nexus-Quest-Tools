"use strict";
// Supplemental truncated ALT fields use independently sampled dry-graph anchors.
// Missing component cells have saturated distance, not zero. No new edges.
const fs=require('node:fs'),path=require('node:path');
const {decode}=require('./build-nqtdb-dry-components.cjs');
const {regionMask,find,axis}=require('./build-nqtdb-landmark-pilot.cjs');
function augment(root,file){
const marker='-- NQTDB: Short-detour bounds';const old=fs.readFileSync(file,'utf8').split(marker)[0].trimEnd();
const w=1,raw=fs.readFileSync(path.join(root,'NQTDBRouteWorld1.lua'),'utf8'),grid=decode(w,raw),idx=fs.readFileSync(path.join(root,'NQTDBDryComponents.lua'),'utf8'),g=regionMask(grid,1,idx);
const tx=+raw.match(/\btx=(-?\d+)/)[1],ty=+raw.match(/\bty=(-?\d+)/)[1];g.groups=Math.ceil(g.width/8);
const anchorXY=[[-724.7,467.1],[-1024.9,420.4],[-847.2,127.8],[-676,352.4]],quantum=2000,cap=832,enc="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const enc2=n=>enc[n>>6]+enc[n&63], rows=new Map;
for(let j=0;j<anchorXY.length;++j){
 const [wx,wy]=anchorXY[j], x=Math.floor(wx/(1600/3)*grid.C-tx*grid.C),y=Math.floor(wy/(1600/3)*grid.C-ty*grid.C),a=x*g.width+y;
 if(g.labels[a]!==g.id)throw Error('unverified anchor');
 const ds=find(g,a),minmax=new Map;
 for(let i=0;i<ds.length;i++)if(g.labels[i]===g.id){
   if(ds[i]===0xffffffff)throw Error('unreachable signed component member');
   const k=axis(i,g),lo=Math.min(cap,Math.floor(ds[i]/quantum)),hi=Math.min(cap,Math.ceil(ds[i]/quantum));
   let r=minmax.get(k);if(!r){r=[lo,hi];minmax.set(k,r)}else{r[0]=Math.min(r[0],lo);r[1]=Math.max(r[1],hi)}
 }
 for(const [k,[lo,hi]] of minmax)if(lo!==cap){if(!rows.has(k))rows.set(k,Array(2*anchorXY.length).fill(cap));const r=rows.get(k);r[2*j]=lo;r[2*j+1]=hi;}
}
const out=[old,marker,'do','local l=AT.NQTDB.DryLandmarks[1]',`l.extra={n=${anchorXY.length},quantum=${quantum},cap=${cap},centerX=${Math.floor(-850/(1600/3)*grid.C-tx*grid.C)},centerY=${Math.floor(350/(1600/3)*grid.C-ty*grid.C)},radius=128,runs={`];
// UTF-8-safe fixed width strings; contiguous represented regions are packed into a single run per x-band.
const keys=[...rows.keys()].sort((a,b)=>a-b);let prev=-99,start,s='';
const bands=new Map;function flush(){if(s){const b=Math.floor((start-1)/g.groups);if(!bands.has(b))bands.set(b,[]);bands.get(b).push(`${start},"${s}"`);}s=''}
for(const k of keys){if(k!==prev+1||Math.floor((k-1)/g.groups)!==Math.floor((prev-1)/g.groups)){flush();start=k;}s+=rows.get(k).map(enc2).join('');prev=k;}
flush();for(const [b,pairs] of bands)out.push(` [${b}]={${pairs.join(',')}},`);out.push('}}','end','');fs.writeFileSync(file,out.join('\n'));console.log({component:g.id,regions:rows.size,added:out.slice(1).join('\n').length});
}
module.exports={augment};
if(require.main===module){const root=process.argv[2]||'NQT';augment(root,process.argv[3]||path.join(root,'NQTDBDryLandmarks.lua'));}

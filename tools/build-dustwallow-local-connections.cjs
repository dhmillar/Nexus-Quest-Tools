"use strict";
const fs=require('fs'),p=require('path'),h=require('crypto');
const [proof,source,addon]=process.argv.slice(2);
const hash=b=>h.createHash('sha256').update(b).digest('hex'),locked=fs.readFileSync(proof,'utf8').replace(/\r\n/g,'\n'),d=JSON.parse(locked),index=JSON.parse(fs.readFileSync(p.join(source,'index.json')));
if(hash(locked)!=='e0f8eb3304e973840ab1eabe25b8852263a48be86c49cb3a081e7bbf5857a4af'||d.world!==1||d.build!==index.build)throw Error('certification source changed');
if(index.build!=='1.60.1.71139'||index.product!=='wowf')throw Error('not exact build');
const T=1600/3,N=67,U=T/N,F=T/256,m=Math.round;
const allowed=[0,1,2,3,4,5,6,7];
const lines=['-- BEGIN NQTDB verified local terrain contours (generated)',
'-- Outdoor foot-only contours with reciprocal standard walking links on the exact 71139 client mesh.',
'-- Absolutely no swim, jump, slope-only, transport, layered, fatigue or cost-less links.',
'db.LocalDryContours={ [1]={build="71139",rows={'];
for(const i of allowed){
 const r=d.res[i],a=r.ground.legs,vertices=[],known=new Set();
 for(const [k,col,z] of a){
  if(!known.has(k)){known.add(k);if(hash(fs.readFileSync(p.join(source,'tiles/1/'+k+'.nav.gz')))!==d.tiles[k])throw Error('bake hash '+k)}
  const [u,v]=k.split('_').map(Number),x=(32-v)*T-((col>>8)+.5)*F,y=(32-u)*T-((col&255)+.5)*F;
  if(!Number.isFinite(x)||!Number.isFinite(y)||!Number.isFinite(z))throw Error('projection');
  vertices.push([x,y]);
 }
 if(vertices.length<15||vertices.length>160)throw Error('crossing shape');
 if(a.length!==r.ground.count||Math.abs((vertices.length-1)*F-r.ground.yards)>.001)throw Error('path length');
 // Collapse collinear interiors only; project every turn, including exact
 // fine/coarse endcaps. Never replace a staircase with a diagonal shortcut.
 const emit=[];
 for(let j=0;j<vertices.length;j++){
  const pt=vertices[j],P=vertices[j-1],Q=vertices[j+1];
  if(!P||!Q||Math.abs((pt[0]-P[0])*(Q[1]-pt[1])-(pt[1]-P[1])*(Q[0]-pt[0]))>.01)emit.push(pt);
 }
 lines.push(" {"+[...r.start.map(x=>Math.floor(x/U)),...r.target.map(x=>Math.floor(x/U)),
 "{"+emit.map(x=>"{"+x.map(v=>v.toFixed(7)).join(",")+"}").join(",")+"}"].join(",")+"},");
}
lines.push("}} }","-- END NQTDB verified local terrain contours","");
const raw=fs.readFileSync(addon,"utf8"),nl=raw.includes("\r\n")?"\r\n":"\n";
const begin=lines[0],end=lines[lines.length-2],a=raw.indexOf(begin),b=raw.indexOf(end);
if((a>=0)!=(b>a))throw Error("incomplete contour block");
fs.writeFileSync(addon,a>=0?raw.slice(0,a)+lines.slice(0,-1).join(nl)+raw.slice(b+end.length):raw.trimEnd()+nl+nl+lines.join(nl));

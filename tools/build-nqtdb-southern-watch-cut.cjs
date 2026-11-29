"use strict";
// Reproduce the exact Southern Watch reachability cut from the signed dry world.
// Usage: node SCRIPT ADDON_DIRECTORY
const fs=require('node:fs'),h=require('node:crypto'),p=require('node:path');
const [addon]=process.argv.slice(2),dry=p.join(addon,'NQTDBRouteWorld0.lua'),db=p.join(addon,'NQTDB.lua');
const ADT=1600/3,N=67,U=ADT/N,raw=fs.readFileSync(dry,'utf8');
const marker='-- Southern Watch precomputed reachability (data follows exact signed tile topology)',named='topologyProof="',stale=(raw.split(named)[1]||'').split('"',1)[0];
const original=raw.split(marker)[0].replace(/\r\n/g,'\n');
const checksum=h.createHash('sha256').update(original).digest('hex');
if(checksum!=='e4b6778b4deaed30575a8d05c24e5b9b9cea38113f7ab1512725bd845b2adca2'||stale&&stale!==checksum)throw Error('cut requires exact world topology');
const src=raw.split(marker)[0],alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/',C=new Map;
const D={};for(const k of ['tx','ty','ny','nx'])D[k]=+src.match(new RegExp('\\b'+k+'=(-?\\d+)'))[1];
for(const m of src.matchAll(/^ \[(\d+)\]="([A-Za-z0-9+/]+)",\r?$/gm)){
 const data=m[2],M=new Uint8Array(N*N),H=new Int16Array(N*N),F=new Uint8Array(N*N);
 let cell=0,ht=0,i=0;
 const q=()=>alphabet.indexOf(data[i++]);
 while(i<data.length){
  const a=q(),b=q(),c=q();
  if(!a){cell+=b*64+c;continue}
  if(c===63){const u=q()*4096+q()*64+q();ht=u%2?-(u+1)/2:u/2}else ht+=c-31;
  M[cell]=(a-1)*64+b;H[cell]=(ht-(ht&3))/2;F[cell++]=ht&3;
 }
 if(cell!==N*N)throw Error('coarse decode');
 C.set(+m[1],[M,H,F]);
}
function coarseCell(a,b){
 const X=a-D.tx*N,Y=b-D.ty*N,m=C.get(Math.floor(X/N)*D.ny+Math.floor(Y/N)+1),o=X%N*N+Y%N;
 return m?[m[0][o],m[1][o],m[2][o]]:[0,0,0];
}
// Offline only. Same world-space footprint/reciprocal graph as the production solver.
const T=ADT,X0=D.tx*N,Y0=D.ty*N,W=D.ny*N,H=D.nx*N;
const A=[[-8978,-3871,-8822,-3597]];
const ox=[1,-1,0,0,1,1,-1,-1],oy=[0,0,1,-1,1,-1,1,-1];
const seen=new Uint8Array(W*H),B=new Map;for(const r of A)for(let x=Math.floor((r[0]-16)/T);x<=Math.floor((r[2]+16)/T);x++)for(let y=Math.floor((r[1]-16)/T);y<=Math.floor((r[3]+16)/T);y++){const k=x*256+y,a=B.get(k)||[];a.push(r);B.set(k,a)}
function hit(a,b,c,d){
 const rows=B.get(Math.floor(a/T)*256+Math.floor(b/T));if(!rows)return false;
 for(const [x,y,X,Y]of rows){
  if(Math.max(a,c)<x||Math.min(a,c)>X||Math.max(b,d)<y||Math.min(b,d)>Y)continue;
  const ab=a===c?[0,1]:[(x-a)/(c-a),(X-a)/(c-a)],cd=b===d?[0,1]:[(y-b)/(d-b),(Y-b)/(d-b)];
  if(Math.max(0,Math.min(...ab),Math.min(...cd))<=Math.min(1,Math.max(...ab),Math.max(...cd)))return true;
 }
 return false;
}
const q=new Int32Array(W*H);
function explore(x,y,id){
 x=Math.floor(x/U);y=Math.floor(y/U);const sx=x-X0,sy=y-Y0,at=sx*W+sy;
 if(!coarseCell(x,y)[0]||hit((x+.5)*U,(y+.5)*U,(x+.5)*U,(y+.5)*U))return 0;
 if(seen[at])return -seen[at];
 q[0]=at;seen[at]=id;let end=1;
 for(let i=0;i<end;i++){
  const k=q[i],x=Math.floor(k/W)+X0,y=k%W+Y0,m=coarseCell(x,y)[0],a=(x+.5)*U,b=(y+.5)*U;
  for(let d=0;d<8;d++)if(m&(1<<d)){
   const X=x+ox[d],Y=y+oy[d],sx=X-X0,sy=Y-Y0,at=sx*W+sy; const n=coarseCell(X,Y)[0];
   if(n&&!(n&(1<<[1,0,3,2,7,6,5,4][d])))throw Error("nonreciprocal signed route edge");
   if(sx<0||sy<0||sx>=H||sy>=W||seen[at]||!coarseCell(X,Y)[0]||hit(a,b,(X+.5)*U,(Y+.5)*U))continue;
   seen[at]=id;q[end++]=at;
  }
 }
 return end;
}
const out=[];
const cases=[[-8378.1,-3718.4],[-8385.5,-3710.2],[-8353.5,-3419.4],[-8327.7,-3414.7]];
for(let a=0;a<cases.length;a++){const n=explore(...cases[a],a+1);if(n>0&&n<45000)out.push({id:a+1,size:n,keys:Array.from(q.slice(0,n)).sort((a,b)=>a-b)})}

const P={W,H,hazards:A,faction:'Horde',out};
const r=P.out[0];if(P.out.length!==1||r.keys.length!==6958||P.hazards.length!==1||P.hazards[0].join()!=='-8978,-3871,-8822,-3597'||P.faction!=='Horde')throw Error('pinned closed set');
const rows=new Map;
for(const k of r.keys){const x=Math.floor(k/P.W),y=k%P.W,rs=rows.get(x)||[];
 if(rs.length&&rs[rs.length-1]+1===y)rs[rs.length-1]=y;else rs.push(y,y);rows.set(x,rs)}
const key=stale||checksum,nl=raw.includes('\r\n')?'\r\n':'\n';
if(!stale){if(raw.includes(marker))throw Error("duplicate topology witness");fs.writeFileSync(dry,raw.trimEnd()+nl+marker+nl+'AT.NQTDB.RouteWorlds[0].'+named+key+'"'+nl)}
const s=fs.readFileSync(db,'utf8'),eol=s.includes('\r\n')?'\r\n':'\n';
const start='-- BEGIN NQTDB Southern Watch reachability cut (generated)',end='-- END NQTDB Southern Watch reachability cut';
const payload=[start,'-- Signed dry graph flood-fill: one complete closed component after removing just the verified Southern Watch footprint.',
'-- 6,958 cells. Domains outside this component are not asserted to be connected.',
'db.SouthernWatchDryCut={proof="'+key+'",nx='+P.H+',ny='+P.W+',rows={',
 ...[...rows].map(([x,ys])=>' ['+x+']={'+ys.join(',')+'},'),'}}',end].join(eol);
const a=s.indexOf(start),b=s.indexOf(end);
if((a>=0)!==(b>a))throw Error('unmatched section');
fs.writeFileSync(db,a>=0?s.slice(0,a)+payload+s.slice(b+end.length):s.trimEnd()+eol+eol+payload+eol);
console.log(rows.size,r.keys.length,key);

const fs=require('node:fs'),path=require('node:path');
const {decode}=require('./build-nqtdb-dry-components.cjs');
const [base,current]=process.argv.slice(2), abc='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
const idx=root=>fs.readFileSync(root,'utf8');
const ixA=idx(path.join(current,'baseline-components.lua')),ixB=idx(path.join(current,'NQT','NQTDBDryComponents.lua'));
function labels(d,ix,w){
 const out=[], t=ix.split(' ['+w+']={')[1].split('\n },')[0], count=new Map();
 for(const m of t.matchAll(/^  \[(\d+)\]="([^"]+)"/gm)){
  const s=m[2], row=new Uint32Array(d.C*d.C),v=n=>abc.indexOf(s[n]);
  let i=0;
  for(let j=0;j<s.length;j+=5){
   const num=v(j)*64+v(j+1),id=v(j+2)*4096+v(j+3)*64+v(j+4);
   row.fill(id,i,(i+=num)); if(id)count.set(id,(count.get(id)||0)+num);
  }
  if(i!==row.length)throw Error('label count');
  out[+m[1]-1]=row;
 }
 return [out,count];
}
function flags(w,content,C){
 const tiles=[];
 for(const m of content.matchAll(/^ \[(\d+)\]=(.*?),\r?$/gms)){
  const id=+m[1]-1,f=new Uint8Array(C*C);f.fill(255);
  if(w===2991){
   const s=[...m[2].matchAll(/\\(\d{3})/g)].map(x=>+x[1]);
   for(let j=0;j<f.length;j++)if(s[j*3])f[j]=s[j*3+1]&3;
  }else{
   const s=m[2].slice(1,-1),u=k=>abc.indexOf(s[k]);let i=0,height=0;
   for(let j=0;j<s.length;){
    const a=u(j++),b=u(j++),c=u(j++);
    if(a===0){i+=b*64+c;continue}
    if(c===63){const x=u(j++)*4096+u(j++)*64+u(j++);height=x%2===0?x/2:-(x+1)/2}
    else height+=c-31;
    f[i++]=height&3;
   }
  }
  tiles[id]=f;
 }
 return tiles;
}
function go(w){
 const f=w===2991?'NQTDBRouteTiles.lua':'NQTDBRouteWorld'+w+'.lua';
 const before=fs.readFileSync(path.join(base,f),'utf8'), after=fs.readFileSync(path.join(current,'NQT',f),'utf8');
 const a=decode(w,before),b=decode(w,after),n=a.C;
 if(a.nx!==b.nx||a.ny!==b.ny)throw Error('dimensions');
 const [A,sizes]=labels(a,ixA,w),[B]=labels(b,ixB,w);
 const beforeFlag=flags(w,before,n),afterFlag=flags(w,after,n);
 const origin=key=>+after.match(new RegExp('\\b'+key+'=(-?\\d+)'))[1];
 const rx=origin('tx'),ry=origin('ty');
 const dx=[1,-1,0,0,1,1,-1,-1],dy=[0,0,1,-1,1,-1,1,-1];
 function address(X,Y){if(X<0||Y<0||X>=a.nx*n||Y>=a.ny*n)return [];return [Math.floor(X/n)*a.ny+Math.floor(Y/n),X%n*n+Y%n];}
 function safeAround(X,Y,former,present){
  for(let r=0;r<=12;r++)for(let dx=-r;dx<=r;dx++)for(let dy=-r;dy<=r;dy++){
   if(Math.max(Math.abs(dx),Math.abs(dy))!==r)continue;
   const [t,i]=address(X+dx,Y+dy);
   if(A[t]?.[i]===former&&B[t]?.[i]===present&&beforeFlag[t]?.[i]===0&&afterFlag[t]?.[i]===0)return [X+dx,Y+dy];
  }
 }
 const into=new Map(), joins=new Map();
 let addedEdges=0,removedEdges=0,addedNodes=0,removedNodes=0;
 for(let t=0;t<b.tiles.length;t++){
  const p=a.tiles[t],q=b.tiles[t];if(!p&&!q)continue;
  for(let i=0;i<n*n;i++){
   const old=p?.[i]||0, now=q?.[i]||0, former=A[t]?.[i]||0, present=B[t]?.[i]||0;
   if(!old&&!now)continue;
   if(!old)addedNodes++;
   if(!now)removedNodes++;
   if(former&&present){if(!into.has(present))into.set(present,new Set());into.get(present).add(former)}
   const diff=old^now;
   if(!diff)continue;
   const x=Math.floor(t/a.ny)*n+Math.floor(i/n), y=(t%a.ny)*n+i%n;
   for(let d=0;d<8;d++)if(diff&(1<<d)){
    if(old&(1<<d)){removedEdges++;continue}
    addedEdges++;
    if(!former || !present)continue;
    const X=x+dx[d],Y=y+dy[d];
    const [tt,ii]=address(X,Y), other=A[tt]?.[ii]||0;
    if(!other||former>=other||present!==B[tt]?.[ii])continue;
    const k=former+':'+other;if(joins.has(k))continue;
    const toWorld=(ax,ay)=>[(rx+(ax+.5)/n)*(1600/3),(ry+(ay+.5)/n)*(1600/3)];
    const from=safeAround(x,y,former,present),to=safeAround(X,Y,other,present);
    joins.set(k,{prev:[former,other],size:[sizes.get(former),sizes.get(other)],present,
      start:from&&toWorld(...from),end:to&&toWorld(...to),near:[x,y,X,Y]});
   }
  }
 }
 return {world:w,addedNodes,removedNodes,addedEdges,removedEdges,directRejoins:joins.size,
   mergedNewComponents:[...into.values()].filter(s=>s.size>1).length,
   candidates:[...joins.values()].filter(j=>j.start&&j.end).sort((a,b)=>Math.min(...b.size)-Math.min(...a.size)).slice(0,40)};
}
for(const w of [0,1,2991])console.log(JSON.stringify(go(w)));

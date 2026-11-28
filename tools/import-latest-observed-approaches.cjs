"use strict";
const fs=require("fs"),crypto=require("crypto");
const [positionSource,gameSource,destination]=process.argv.slice(2);
function pinned(f,h){
 const raw=fs.readFileSync(f);
 if(crypto.createHash("sha256").update(raw).digest("hex")!==h)throw Error("wrong revision: "+f);
 return JSON.parse(raw);
}
const obs=pinned(positionSource,"d36dc859d52a5aa2f4b4aadd5bad0f8da7968e768549706281ba9c868afcf165");
const game=pinned(gameSource,"a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47");
const wants=[[261,1,11561,30,"monster"],[484,1,3397,6,"item"],[2641,1,8526,1,"item"],
 [7830,1,19025,1,"item"],[93224,1,254432,5,"item"],[98197,1,279821,6,"item"],[98197,2,279822,30,"item"]];
const grouped={};
for(const [q,i,id,n,type] of wants){
 const x=obs.quests[q]?.[i],r=game.quests[q]?.objectives, w=r?.[i-1];
 if(!x||x.type!==type||x.required!==n||x.gains<2||w?.type!==type||w.objectId!==id||w.amount!==n||
    w.storageIndex!==i-1||r.filter(v=>v.type===type&&v.amount===n).length!==1)throw Error("wrong current objective: "+q+"/"+i);
 const bin=new Map;
 for(const p of x.positions??[]){
  if(![0,1,2991].includes(p.instance)||!Number.isSafeInteger(p.uiMap)||p.uiMap<1400||p.uiMap>6000||
      !(p.mapX>0&&p.mapX<1&&p.mapY>0&&p.mapY<1))continue;
  const k=[p.uiMap,Math.floor(p.mapX*50),Math.floor(p.mapY*50)].join(":");
  if(!bin.has(k)&&bin.size<10)bin.set(k,[p.uiMap,p.mapX,p.mapY]);
 }
 if(!bin.size)throw Error("no distinct outdoor approach: "+q+"/"+i);
 (grouped[q]??={})[i]='{"'+type+'",'+id+','+n+',{'+[...bin.values()].map(p=>"{"+p.join(",")+"}").join(",")+'}}';
}
const first="-- BEGIN NQT latest observed objective approaches",last="-- END NQT latest observed objective approaches";
const text=fs.readFileSync(destination,"utf8"),nl=text.includes("\r\n")?"\r\n":"\n";
const a=text.indexOf(first),z=text.indexOf(last);
if((a<0)!=(z<0)||z<a)throw Error("malformed supplement");
const base=a<0?text:text.slice(0,a)+text.slice(z+last.length+nl.length);
const s=base.indexOf("db.ObjectiveSpots={"),t=base.indexOf(nl+"}",s);
if(s<0||t<0)throw Error("objective table missing");
const output=[first,"-- Exact 1.60.1.71139 quest/objective/position witnesses, Efficient Games CC BY 4.0.",
 "-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139"];
for(const [q,rows] of Object.entries(grouped)){
 if(new RegExp("^\\s*\\["+q+"\\]\\s*=","m").test(base.slice(s,t)))throw Error("duplicate / externally added quest "+q);
 output.push(" ["+q+"]={"+Object.entries(rows).map(([i,rec])=>"["+i+"]="+rec).join(",")+"},");
}
output.push(last);
fs.writeFileSync(destination,base.slice(0,t)+nl+output.join(nl)+base.slice(t));
console.log("Verified quest objective approaches: "+wants.length);

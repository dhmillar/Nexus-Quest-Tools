"use strict";
const fs=require("node:fs"),crypto=require("node:crypto");
const [positions,quests,destination]=process.argv.slice(2);
const parse=(file,pin)=>{const raw=fs.readFileSync(file);if(crypto.createHash("sha256").update(raw).digest("hex")!==pin)throw Error("changed source "+file);return JSON.parse(raw);};
const o=parse(positions,"d36dc859d52a5aa2f4b4aadd5bad0f8da7968e768549706281ba9c868afcf165").quests[94489][1];
const q=parse(quests,"a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47").quests[94489];
const w=q.objectives[0];
if(q.title!=="The Wounds of Betrayal"||w.id!==468886||w.objectId!==257964||w.text!=="Injured Druids healed"||w.amount!==7||w.type!=="monster"||
 q.objectives.filter(r=>r.type==="monster"&&r.amount===7).length!==1||o.required!==7||o.type!=="monster"||o.gains<2) throw Error("ambiguous current objective");
const coords=new Set(o.positions.map(p=>{
 if(p.instance!==2991||p.uiMap!==2521||!(p.mapX>0&&p.mapX<1&&p.mapY>0&&p.mapY<1))throw Error("unexpected observed map");
 return "{"+[p.uiMap,p.mapX,p.mapY].join(",")+"}";
}));
if(coords.size!==7)throw Error("unexpected witnesses");
const row=' [94489]={[1]={"monster",257964,7,{'+[...coords].join(",")+'}}},';
const original=fs.readFileSync(destination,"utf8"), nl=original.includes("\r\n")?"\r\n":"\n", folded=original.replace(/\r\n/g,"\n");
const table="db.ExactDuplicateApproaches={\n";
const i=folded.indexOf(table);
if(i<0)throw Error("identity-required destination missing");
if(folded.includes(row))return;
if(folded.slice(i,folded.indexOf("\n}",i)).includes("[94489]"))throw Error("duplicate");
const marker=" -- 94489: exact observed heals (Efficient Games 1.60.1.71139, CC BY 4.0); matched by typed identity, not storage order.";
const result=folded.replace(table,table+marker+"\n"+row+"\n");
fs.writeFileSync(destination,result.replace(/\n/g,nl));
console.log("Seven identity-bound approach samples for 94489");


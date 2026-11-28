"use strict";
const fs=require("fs"),crypto=require("crypto");
const [source,game,dest]=process.argv.slice(2);
const pinned=(file,sha)=>{const bytes=fs.readFileSync(file);if(crypto.createHash("sha256").update(bytes).digest("hex")!==sha)throw Error("unexpected data revision");return JSON.parse(bytes);};
const data=pinned(source,"acfb10d39426310506802b45b8003f76c4fabf42126c7922f72b1f8328e5fae7");
const quests=pinned(game,"a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47").quests;
const ids={261:1182,279:1242,1053:3980,1382:5396,1385:5396,1598:459,2924:6169,92834:252475,92860:252475,93089:252476,93835:253590,93224:5396,94369:252475,96085:262031,98197:2086,98815:2094};
// Independent current Forever quest records corroborate Alliance and exact named starter.
const factionProof={93089:{side:1,npc:252476,name:"Talaanis Shadowsong"},93835:{side:1,npc:253590,name:"Valennia Stormfist"}};
const text=fs.readFileSync(dest,"utf8"), nl=text.includes("\r\n")?"\r\n":"\n";
const first="-- BEGIN NQT latest verified offer supplement",last="-- END NQT latest verified offer supplement";
const start=text.indexOf(first),end=text.indexOf(last);
if((start<0)!=(end<0)||end<start)throw Error("malformed supplement");
const base=start<0?text:text.slice(0,start)+text.slice(end+last.length+nl.length);
const a=base.indexOf("AT.LevelGuideMoreOffers={");
const z=base.indexOf(nl+"}",a);
if(a<0||z<0)throw Error("expected guide offer table");
const rows=[first,"-- Exact NPC offer witnesses, Efficient Games Forever 1.60.1.71139, CC BY 4.0.",
 "-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139",
 "-- Verify matching client title, faction, coordinate and independent entity identity."];
for(const [q,npc] of Object.entries(ids)){
 const r=data.npcs[npc],quest=quests[q],proof=factionProof[q];
 const side=({Alliance:1,Horde:2})[r?.side]??(proof?.npc===Number(npc)&&proof?.name===r?.name?proof.side:undefined);
 const p=r?.positions?.[0];
 const actors=[...Object.entries(data.npcs),...Object.entries(data.objects??{})].filter(([_,n])=>n.offers?.[q]);
 if(!quest||quest.title!==r?.offers?.[q]?.title||quest.startItemId||!side||!p||!r.sources||actors.length!==1||
    r.positions.some(o=>o.uiMap!==p.uiMap||o.instance!==p.instance||Math.hypot(o.mapX-p.mapX,o.mapY-p.mapY)>.015)||
    ![0,1,2991].includes(p.instance)||p.uiMap<1400||p.uiMap>6000||p.mapX<=0||p.mapX>=1||p.mapY<=0||p.mapY>=1||
    !r.name||r.name.length>100||/[\x00-\x1f;|\[\]]/.test(r.name)||
    new RegExp("^\\s*\\["+q+"\\]\\s*=","m").test(base.slice(a,z)))throw Error("conflicting offer or duplicate: "+q);
 rows.push(" ["+q+"]={{"+[p.uiMap,p.mapX,p.mapY,side,npc,JSON.stringify(r.name),0].join(",")+"}},");
}
rows.push(last);
const body=base.slice(0,z)+nl+rows.join(nl)+base.slice(z);
fs.writeFileSync(dest,body);
console.log("verified offers",Object.keys(ids).length);



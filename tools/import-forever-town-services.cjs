"use strict";
// Import reproducible Forever interaction evidence, not guessed Classic pins.
// node tools/import-forever-town-services.cjs <npcs-dir> <vendors-dir> <trainers-dir> <creatures/data/wowf> [--write]
const fs=require("node:fs"),path=require("node:path");
const [npcDir,vendorDir,trainerDir,profilesDir,mode]=process.argv.slice(2);
if(!profilesDir)throw Error("Expected NPC, vendor, trainer, and creature profile directories");
const capital={1453:["Stormwind",1,1976],1454:["Orgrimmar",2,3296],1455:["Ironforge",1,5595],1456:["Thunder Bluff",2,3084],1457:["Darnassus",1],1458:["Undercity",2,5624]};
const side={Alliance:1,Horde:2,Neutral:0};
const cityLink={3838:[[1438,1457,"flight"]],12136:[[1411,1454,"transit"]],9564:[[1411,1454,"transit"]],3150:[[1420,1458,"transit"]],9566:[[1420,1458,"transit"]]};
const roles={Auctioneer:"auction",BlackMarketAuctioneer:"blackmarket",Banker:"bank",CharacterBanker:"bank",GuildBanker:"guildbank",StableMaster:"stable",TaxiNode:"flight",Binder:"innkeeper",MailInfo:"mailbox",Registrar:"guild",GuildTabardVendor:"guild",Transmogrifier:"transmog",SpiritHealer:"spirithealer"};
const classes=["Demon Hunter","Death Knight","Druid","Hunter","Mage","Monk","Paladin","Priest","Rogue","Shaman","Warlock","Warrior","Evoker"];
const profs=["Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","First Aid","Fishing","Herbalism","Inscription","Jewelcrafting","Leatherworking","Mining","Skinning","Tailoring"];
const specialTrainers={2492:"portal",5957:"portal",5958:"portal",2879:"pet",3702:"pet",258930:"pet",4773:"riding",7953:"riding",2818:"Cooking"};
const roleGroup=(s,names)=>names.find(x=>new RegExp("\\b"+x+"\\b","i").test(s));
// The NPC subtitle can name the occupation rather than the skill.
const tradeAlias=[["Alchemy",/\balchemist\b/i],["Blacksmithing",/\bblacksmith\b/i],
 ["Enchanting",/\benchanter\b/i],["Engineering",/\bengineer\b/i],["Leatherworking",/\bleatherworker\b/i],
 ["Tailoring",/\btailor\b/i],["Herbalism",/\bherbalist\b/i],["Mining",/\bminer\b/i],["Skinning",/\bskinner\b/i]];
const tradeTitle=s=>tradeAlias.find(([,re])=>re.test(s))?.[0];
const food=/\b(food(?: and drinks?| & drinks?)?|meat vendor|bread (vendor|merchant)|cheese vendor|potable|baker|butcher|drink vendor|fruit vendor|bartender|cook|vintner|brewer|waitress|mushroom (vendor|merchant)|fish(?:ing)? (vendor|merchant))\b/i;
const general=/\b(general (goods|supplies|provisions)|provisions vendor)\b/i;
const specialization=[
 ["Recipes and Spices",/\b(cooking supplier|cooking supplies|chef)\b/i],["Reagents",/\breagents?\b/i],["Ammo",/\b(ammunition|ammo|gunsmith|guns? merchant)\b/i],
 ["Bows and Arrows",/\b(bowyer|fletcher|bows?|arrows?|quivers?)\b/i],["Fishing Supplies",/\bfishing (supplies|supplier)\b/i],
 ["Weapons",/\b(weapons?|weaponsmith|axecrafter|macecrafter|wand|sword|dagger|staff|staves)\b/i],
 ["Armor",/\b(armor|armour|armorer|armorsmith|shield|shieldcrafter|clothier|mail armor)\b/i],
 ["Trade Supplies",/\b(trade (supplies|supplier|goods)|crafting supplies|tradesman|tradeswoman)\b/i],
 ["Bags",/\b(bags?|bagmaker)\b/i],["Poisons",/\bpoisons?\b/i],["Pets",/\b(pet supplies|companion vendor|snake vendor|prairie dog vendor)\b/i],
 ["Reputation and PvP",/\b(quartermaster|supply officer)\b/i],["Cooking Supplies",/\b(cookery supplies|cooking supplies)\b/i],
 ["Alchemy Supplies",/\b(alchemy supplies|potions?)\b/i],["Blacksmithing Supplies",/\b(blacksmithing suppl(?:ies|ier)|blacksmith)\b/i],
 ["Enchanting Supplies",/\benchanting supplies\b/i],["Engineering Supplies",/\bengineering suppl(?:ies|ier)\b/i],
 ["Tailoring Supplies",/\b(tailoring supplies|cloth supplies)\b/i],["Mining Supplies",/\bmining suppl(?:ies|ier)\b/i],
 ["Leatherworking Supplies",/\bleatherworking supplies\b/i],["Herbalism Supplies",/\bherbalism suppl(?:ies|ier)\b/i]
];
const guardRoot=[
 ["profession",/^(a )?profession trainer$/],["class",/^(a )?class trainer$/],["battlemaster",/^(the )?battlemaster$/],
 ["weapon",/^(the )?(weapon master|weapons? trainer)$/],["officer",/^(the )?officers' lounge$/],["stable",/^(the )?stable master$/],
 ["transit",/^(the )?(zeppelin master|deeprun tram)$/],["bank",/^(the )?bank( of (stormwind|ironforge))?$/],
 ["auction",/^(the )?auction house$/],["mailbox",/^(the )?mailbox$/],["innkeeper",/^(the )?inn$/],
 ["guild",/^(the )?guild master$/],["flight",/^(the )?(gryphon master|wind rider master|hippogryph master|bat handler)$/],
 ["barber",/^(the )?barbershop$/],["harbor",/^stormwind harbor$/],["transmog",/^(the )?transmogrifier$/]
];
const validName=x=>typeof x==="string"&&x.length>0&&x.length<=120&&!/[\x00-\x1f|;]/.test(x)&&!/^\?+$/.test(x);
const valid=p=>p&&[0,1,2991].includes(p.instance)&&Number.isSafeInteger(p.uiMap)&&p.uiMap>=1400&&p.uiMap<10000&&p.mapX>0&&p.mapX<1&&p.mapY>0&&p.mapY<1&&Number.isFinite(p.worldX)&&Number.isFinite(p.worldY);
const distance=(a,b)=>a.instance===b.instance?Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY):Infinity;
const load=(dir,file,build,dataset)=>{
 const j=JSON.parse(fs.readFileSync(path.join(dir,file),"utf8"));
 if(j.meta?.product!=="wowf"||j.meta?.license!=="CC BY 4.0"||j.meta?.dataset!==dataset||j.meta?.clientBuild!==build)throw Error("Unexpected source "+file);
 return j;
};
const profiles=new Map(),badBody=new Set();
for(const b of fs.readdirSync(profilesDir).sort()){
 const file=b+"/creature_details.enUS.json";if(!fs.existsSync(path.join(profilesDir,file)))continue;
 const d=load(profilesDir,file,b,"creature_details");
 if(d.meta.locale!=="enUS")throw Error("Expected explicit enUS profile");
 for(const [id,p]of Object.entries(d.creatures??{})){
  if(Number.isSafeInteger(p.flags?.[0])&&(p.flags[0]&0x02000000)!==0||p.displays?.length&&p.displays.every(r=>[1126,11686,52318].includes(r.displayId)))badBody.add(id);
  if(validName(p.name))profiles.set(id,{name:p.name,title:validName(p.title)?p.title:profiles.get(id)?.title??""});
 }
}
const knownSide=new Map(),seen=[],guard=new Map(),builds=[],shopEvidence=new Set(),rejectedShops=new Set();
// Exact creature-template ID names from the pinned Classic enUS reference
// (CMaNGOS classic-db, see ClassicDB.LICENSE.md). Only canonical display
// names are substituted; positions/services come from observed Forever rows.
const enUSByID={4172:"Anadyia",4175:"Vinasia",4234:"Andrus"};
for(const f of fs.readdirSync(npcDir).filter(x=>/^1\.60\.1\.\d+-npcs\.json$/.test(x)).sort()){
 const b=f.split("-")[0]; builds.push(b);
 const n=load(npcDir,f,b,"npcs");
 const v=load(vendorDir,b+"-vendors.json",b,"vendors");
 const t=load(trainerDir,b+"-trainers.json",b,"trainers");
 for(const [id,npc] of Object.entries(n.npcs??{})){
  const faction=side[npc.side];
  if(faction!==undefined)(knownSide.get(id)??knownSide.set(id,new Set()).get(id)).add(faction);
  const pts=npc.positions?.filter(valid)??[];
  if(!pts.length)continue;
  const observedRoles=new Set(npc.interactions??[]);
  let profile=profiles.get(id);
  const name=profile?.name??enUSByID[id]??npc.name,title=profile?.title??"", rawGroups=Object.values(npc.options??{}).map(r=>r.name).filter(validName);
  if(!validName(name)||/^(?:basket|crate|chest|sack|barrel|package|bottle|box) (?:of|with)\b/i.test(name)||badBody.has(id))continue;
  for(const city of new Set(pts.map(p=>p.uiMap))){
   if(capital[city]?.[2]!==Number(id))continue;
   const g=guard.get(city)??guard.set(city,new Map()).get(city);
   for(const [key,row] of Object.entries(npc.options??{})){
    if(!validName(row.name)||! /[a-z]/i.test(row.name)||!/^[-a-z '\\p{L}]+$/iu.test(row.name))continue;
    const str=row.name.toLowerCase(), root=guardRoot.find(([,re])=>re.test(str));
    const klass=classes.find(a=>a.toLowerCase()===str), prof=profs.find(a=>a.toLowerCase()===str);
    const role=root?.[0]??(klass?"class":prof?"profession":null);
    if(role){
     const sub=klass||prof,group=sub|| (role==="transit"?(str.includes("tram")?"Deeprun Tram":"Zeppelin"):undefined);
     g.set(Number(key),{role,label:row.name,group,sub:!!sub,b});
    }
   }
  }
  const common={id:Number(id),name,faction,b,kind:"npc"};
  function add(role,group,positions=pts){
   for(const p of positions){
    const city=capital[p.uiMap]?p.uiMap:cityLink[id]?.find(([m,_,r])=>m===p.uiMap&&r===role)?.[1];
    seen.push({...common,p,role,group,city});
   }
  }
  for(const k of observedRoles)if(roles[k])add(roles[k],k==="BlackMarketAuctioneer"?"Black Market":undefined);
  if(/(?:^|[ ,])barber$/i.test(title))add("barber");
  if(/\bguild master$|\bguild registrar$/i.test(title)&&rawGroups.some(s=>/form a guild|guild crest/i.test(s)))add("guild");
  if(/\bbattle ?master\b/i.test(title))add("battlemaster");
  if(/\bzeppelin master$/i.test(title))add("transit","Zeppelin");
  // Known exact role subtitle plus a positioned Forever interaction remains
  // useful when nobody opened that service window in the collected build.
  if(profile&&(/\btrainer\b/i.test(title)||observedRoles.has("Trainer"))&&!/\b(poison|demon) trainer\b/i.test(title)){
   const special=specialTrainers[id];
   if(special&&["portal","pet","riding","weapon"].includes(special))add(special);
   else if(/\bweapon (master|trainer)\b/i.test(title))add("weapon");
   else if(/\bportal trainer\b/i.test(title))add("portal");
   else if(/\bpet trainer\b/i.test(title))add("pet");
   else if(/\briding (trainer|instructor)\b/i.test(title))add("riding");
   else if(roleGroup(title,classes))add("class",roleGroup(title,classes));
   else if(roleGroup(title,profs)||tradeTitle(title))add("profession",roleGroup(title,profs)||tradeTitle(title));
  }
  // A captured native merchant interaction already establishes the role;
  // an inventory snapshot is additional evidence, not a prerequisite.
  const vendor=v.vendors?.[id];
  if(observedRoles.has("Merchant")&&vendor){
   shopEvidence.add(id);
   const samples=(vendor.positions??[]).filter(p=>valid(p)&&pts.some(o=>o.uiMap===p.uiMap&&distance(o,p)<=30));
   const sale=Object.values(vendor.entries??{}).some(e=>e.itemId>0&&e.sources>0&&(Object.values(e.costs??{}).some(c=>c>0)||e.costItems?.length));
   if(samples.length&&vendor.visits>0&&(sale||vendor.repairs===true)){
    const shop=title+" "+name;
    const group=specialization.find(([,re])=>re.test(title))?.[0];
    add("vendor",group,samples);
    if(vendor.repairs===true)add("repair",undefined,samples);
    if(food.test(shop)&&group!=="Recipes and Spices")add("food",undefined,samples);
    if(general.test(title))add("general",undefined,samples);
    if(/\binnkeeper\b/i.test(shop))add("innkeeper",undefined,samples);
   }else rejectedShops.add(id);
  }
  if(observedRoles.has("Merchant")&&profile&&(!vendor||!vendor.visits)
      &&(faction!==undefined||pts.every(p=>capital[p.uiMap]))) {
   add("vendor",specialization.find(([,re])=>re.test(title))?.[0]);
   if(food.test(title+" "+name)&&!/cooking (supplier|supplies)/i.test(title))add("food");
   if(general.test(title))add("general");
   if(/\binnkeeper\b/i.test(title+" "+name))add("innkeeper");
  }
  const trainer=t.trainers?.[id];
  if(observedRoles.has("Trainer")&&trainer){
   const services=Object.values(trainer.services??{}).filter(s=>s.spellId>0&&s.sources>0);
   const samples=(trainer.positions??[]).filter(p=>valid(p)&&pts.some(o=>o.uiMap===p.uiMap&&distance(o,p)<=30));
   if(services.length&&samples.length){
    const hint=specialTrainers[id]??(/weapon (master|trainer)/i.test(title)?"weapon":null);
    if(["portal","pet","riding","weapon"].includes(hint))add(hint,undefined,samples);
    else{
     const category=roleGroup(title,profs)??tradeTitle(title)??roleGroup(hint??"",profs)??(new Set(services.map(r=>r.skill).filter(s=>profs.includes(s))).size===1?services.map(r=>r.skill).find(s=>profs.includes(s)):undefined);
     const group=roleGroup(title,classes);
     if(category||trainer.tradeskill===true)add("profession",category,samples);
     else if(trainer.trainerType===0&&trainer.tradeskill===false)add("class",group,samples);
    }
   }
  }
 }
 for(const [id,o] of Object.entries(n.objects??{}))for(const p of o.positions?.filter(valid)??[]){
  const city=capital[p.uiMap]?p.uiMap:undefined;
  if(o.interactions?.includes("MailInfo"))seen.push({id:Number(id),p,role:"mailbox",name:"Mailbox",city,b,kind:"object"});
  if(o.interactions?.includes("GuildBanker"))seen.push({id:Number(id),p,role:"guildbank",name:"Guild Vault",city,b,kind:"object"});
 }
}
if(builds.length<12||guard.size<5||seen.length<1000)throw Error("Incomplete source set");
const bins=new Map();
for(const r of seen.reverse()){
 const key=[r.kind,r.id,r.p.uiMap,r.role].join(":");
 const list=bins.get(key)??bins.set(key,[]).get(key);
 const close=list.find(x=>distance(x.p,r.p)<55);
 if(close){if(!close.group&&r.group)close.group=r.group;continue}
 list.push(r);
}
const rows=[...bins.values()].flat().sort((a,b)=>a.p.uiMap-b.p.uiMap||a.id-b.id||a.role.localeCompare(b.role)||a.p.mapX-b.p.mapX);
for(const r of rows){
 const k=knownSide.get(String(r.id));
 const values=k?[...k]:[];
 // When the service evidence doesn't declare a faction, a faction-capital
 // service remains city-faction only. Else preserve unspecified as 0.
 if(r.faction===undefined)r.faction=values.length===1?values[0]:r.city?capital[r.city][1]:0;
}
const start="-- BEGIN NQT town service destinations (generated)";
const stop="-- END NQT town service destinations";
const L=[start,"-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.",
 "-- https://creativecommons.org/licenses/by/4.0/ ; https://github.com/JIVESCORP/eg-link-output-wowf/tree/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf",
 "-- Adapted from observed Forever NPC, merchant and trainer windows through build "+builds.at(-1)+".",
 "-- Coordinates describe actual observed interactions, not exact NPC spawn locations. 0 means no faction restriction documented.",
 "-- Some flight and zeppelin services sit on the adjacent zone map; city marks the authorized capital association.",
 "AT.TownServiceData={"];
const quote=JSON.stringify;
for(const r of rows){
 const p=r.p,a=["map="+p.uiMap,"id="+r.id,"name="+quote(r.name),"role="+quote(r.role),"x="+p.mapX,"y="+p.mapY,"faction="+r.faction];
 if(r.city)a.push("city="+r.city);
 if(r.group)a.push("group="+quote(r.group));
 if(r.kind==="object")a.push("object=true");
 L.push(" {"+a.join(",")+"},");
}
L.push("}", "AT.TownGuardMenu={");
for(const [city,g] of [...guard].sort((a,b)=>a[0]-b[0])){
 L.push(" ["+city+"]={");
 for(const [id,r] of [...g].sort((a,b)=>Number(a[1].sub)-Number(b[1].sub)||b[0]-a[0])){
  const a=["role="+quote(r.role),"label="+quote(r.label)];
  if(r.group)a.push("group="+quote(r.group));
  if(r.sub)a.push("submenu=true");
  L.push("  {"+a.join(",")+"},");
 }
 L.push(" },");
}
L.push("}",stop);
const shops=rows.filter(r=>r.role==="vendor"), flights=rows.filter(r=>r.role==="flight");
const hubs=[...new Map(flights.map(r=>[r.id+":"+r.p.uiMap,r])).values()];
const gap=hubs.filter(f=>!shops.some(s=>(f.faction===0||s.faction===0||s.faction===f.faction)&&distance(f.p,s.p)<=250));
const report={
 builds:builds.length,rows:rows.length,maps:new Set(rows.map(r=>r.p.uiMap)).size,
 merchantIds:new Set(shops.map(r=>r.id)).size,openedShopIds:shopEvidence.size,observedFlightLocations:hubs.length,
 flightLocationsWithNearbyObservedShop:hubs.length-gap.length,
 flightLocationsWithoutNearbyObservedShop:gap.map(r=>[r.p.uiMap,r.name]),
 shopCoordinatesWithoutDirectProof:[...shopEvidence].filter(id=>!shops.some(r=>r.id===Number(id))),
 cities:Object.entries(capital).map(([map,c])=>{const service=rows.filter(r=>r.city===Number(map)),menu=[...(guard.get(Number(map))?.values()??[])];return{
  map:Number(map),name:c[0],services:service.length,observedTopLevelOptions:menu.filter(x=>!x.sub).length,
  observedSubmenuOptions:menu.filter(x=>x.sub).length,
  unavailableObservedMenuOptions:menu.filter(g=>!service.some(r=>r.role===g.role&&(!g.group||r.group===g.group))).map(g=>g.label)
 };})
};
if(mode==="--write"){
 const file=path.join(__dirname,"../NQT/ForeverTownPins.lua"),prior=fs.readFileSync(file,"utf8"),eol=prior.includes("\r\n")?"\r\n":"\n";
 const old=prior.replace(/\r\n/g,"\n"),a=old.indexOf(start),b=old.indexOf(stop);
 if((a<0)!==(b<0)||a>=0&&b<a)throw Error("Broken generated boundaries");
 const result=a<0?old.trimEnd()+"\n\n"+L.join("\n")+"\n":old.slice(0,a)+L.join("\n")+old.slice(b+stop.length);
 fs.writeFileSync(file,result.replace(/\n/g,eol));
}
console.log(JSON.stringify(report,null,2));


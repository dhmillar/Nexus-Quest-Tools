const fs=require("node:fs"),p=require("node:path");
const fixture=JSON.parse(fs.readFileSync(p.join(__dirname,"../audits/level-guide-itinerary-fixtures.json")));
const root=process.argv[2]||"NQT";
const nativeRoot=process.argv[3]; if(!nativeRoot) throw Error("usage: node tools/check-level-guide-itinerary.cjs NQT NATIVE_71139_JSON");
const native=JSON.parse(fs.readFileSync(nativeRoot)).quests;
const assert=(v,msg)=>{if(!v)throw Error(msg)};
const catalog=fs.readFileSync(p.join(root,"LevelGuideData.lua"),"utf8");
const starts=fs.readFileSync(p.join(root,"LevelGuideGivers.lua"),"utf8").split("AT.LevelGuideItemStarts")[0];
const ends=fs.readFileSync(p.join(root,"ForeverTownPins.lua"),"utf8");
const db=fs.readFileSync(p.join(root,"NQTDB.lua"),"utf8");
const prerequisites=db.split("db.RecordedStartPrerequisites={")[1].split("\n}")[0].replace(/\r/g,"");
let nodes=0,cases=0,edgeCount=0,nextHints=0;
function sourceSet(txt,q,kind){
 const re=kind==="end" ? new RegExp("^ \\["+q+"\\]=\\{\\s*([^]*?)^ \\},","m"):new RegExp("^ \\["+q+"\\]=\\{(.*)$","m");
 return re.exec(txt)?.[1]||"";
}
for(const s of fixture.scenarios){
 const by=new Map(s.nodes.map(n=>[n.quest,n]));
 for(const n of s.nodes){
  nodes++;
  const q=native[n.quest];
  assert(q?.title===n.title&&q.minLevel===n.minLevel&&q.level===n.questLevel,"native title/level "+n.quest);
  assert(catalog.includes(" ["+n.quest+"]={"+n.minLevel+","+n.questLevel+","),"catalog level "+n.quest);
  if(n.nextHint){assert(q.nextQuestId===n.nextHint,"native next hint "+n.quest);nextHints++}
  if(n.objective){
   const [id,actor,num]=n.objective;
   assert(q.objectives.some(o=>o.id===id&&o.objectId===actor&&o.amount===num),"objective "+n.quest);
  }
  if(n.questItem)assert(q.startItemId===n.questItem&&db.includes("["+n.quest+"]={{"+n.questItem+","+n.itemSpell+"}"),"quest tool "+n.quest);
  if(n.verifiedActor)assert(db.includes("["+n.quest+"]={{"+n.objective[0]+","+n.verifiedActor+",")&&db.includes(","+n.objective[1]+"}}"),"friendly role "+n.quest);
  if(n.giver){const [m,actor,side]=n.giver;
   assert(new RegExp("\\{"+m+",[^,]+,[^,]+,"+side+","+actor+",").test(sourceSet(starts,n.quest,"start")),"giver "+n.quest);
  }
  if(n.handIn){const [m,actor,side]=n.handIn;
   assert(new RegExp("\\{"+m+",[^,]+,[^,]+,1,"+actor+","+side+",").test(sourceSet(ends,n.quest,"end")),"hand in "+n.quest);
  }
 }
 for(const [pre,post] of s.guaranteedHardEdges) {
   assert(by.has(pre)&&by.has(post)&&prerequisites.includes("["+post+"]={"+pre+"}"),"hard prerequisite "+pre+"->"+post);edgeCount++;
 }
 for(const c of s.cases){
  cases++;
  const t=c.state,f=c.first;
  for(const k of ["held","ready","offered","complete"])assert(t[k].every(id=>by.has(id)),"fixture references unknown "+k);
  assert(t.ready.every(id=>t.held.includes(id)),"ready must be held");
  assert((c.futureOnly||[]).every(id=>!t.held.includes(id)&&!t.offered.includes(id)&&!t.complete.includes(id)),"future only cannot be live");
  assert((c.locked||[]).every(p=>s.guaranteedHardEdges.some(([pre,post])=>p===post&&!t.complete.includes(pre))),"locked without known gate");
  if(f){
   assert(by.has(f.quest),"unknown first action");
   const n=by.get(f.quest);
   if(f.action==="accept")assert(t.offered.includes(f.quest)&&!t.held.includes(f.quest)&&f.target===n.giver[1],"accept needs live offer at giver");
   else if(f.action==="turn_in")assert(t.ready.includes(f.quest)&&f.target===(n.handIn?.[1]||n.movingFinisher),"turn-in needs ready and verifiable identity");
   else assert(t.held.includes(f.quest)&&!t.ready.includes(f.quest),"objective needs held unfinished quest");
  }
 }
}
console.log(JSON.stringify({scenarios:fixture.scenarios.length,nodes,cases,hardEdges:edgeCount,sequenceHints:nextHints}));

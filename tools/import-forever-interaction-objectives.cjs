const fs=require('fs');
const input=fs.readFileSync(process.argv[2],'utf8').replace(/\r\n/g,'\n');
const q=JSON.parse(input);
const crypto=require('crypto');
if(crypto.createHash('sha256').update(input).digest('hex')!=='a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47'||q.meta?.license!=='CC BY 4.0'||q.meta?.clientBuild!=='1.60.1.71139'||q.meta?.locale!=='enUS'||q.meta?.dataset!=='quests')throw Error('Unexpected source');
const names=new Map(), counts=new Map();for(const a of fs.readFileSync('NQT/QuestMobData.lua','utf8').matchAll(/^\s*\[(\d+)\]=\{("(?:\\.|[^"\\])*"),\d+,\d+,[^\r\n]*\}/gm)){const name=JSON.parse(a[2]); names.set(+a[1],name);counts.set(name.toLowerCase(),(counts.get(name.toLowerCase())??0)+1);}
const guide=fs.readFileSync('NQT/LevelGuideData.lua','utf8');let seen=0,found=0;
const out=['-- BEGIN NQTDB exact interaction objectives (generated)','-- From Efficient Games build 1.60.1.71139 quest-cache facts (CC BY 4.0).','-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json','-- https://efficient.games | https://creativecommons.org/licenses/by/4.0/','-- Exact quest objective ID, creature ID, canonical English objective label, and optional validated credit ID plus optional action.','db.ExactInteractionObjectives={'];
// These live objective counters name a non-hostile character despite
// the native cache marking the objective as 'monster'. Require an exact
// quest, objective and NPC identity and the literal interaction text.
const interactionCounter=new Map([
 ['81745:448737:221210','Rescue Kroll Mountainshade'],
 ['81747:448739:221216','Rescue Elenora Marshwalker'],
 ['81783:448818:221270','Rescue Alyssian Windcaller'],
 ['81784:448819:221268','Rescue Doran Dreambough'],
 ['81851:448890:221336','Rescue Serlina Starbright'],
 ['81852:448891:221337','Rescue Veanna Cloudsleeper'],
 ['81872:448933:221395','Rescue Mellias Earthtender'],
 ['81873:448934:221398','Rescue Nerene Brooksinger'],
 ['81874:448935:221399','Rescue Jamniss Treemender'],
 ['81765:448780:221575','Speak with Elrick and learn more'],
 ['8945:381321:16031','Ysida freed'],
 ['5727:480284:3216','Gauge Neeru Fireblade\'s reaction'],
 ['99435:480182:12580','Reginald\'s March'],
 ['5621:382626:12429','Heal and fortify Sentinel Shaya'],
 ['8746:384764:15664','Find Metzen the Reindeer and rescue him'],
 ['8762:381589:15664','Find Metzen the Reindeer and rescue him'],
 ['79495:446337:15664','Find Metzen the Reindeer and rescue him'],
 ['5624:382847:12423','Heal and fortify Guard Roberts'],
 ['5625:382849:12427','Heal and fortify Mountaineer Dolf'],
 ['5648:382607:12430',"Heal and fortify Grunt Kor'ja"],
 ['5650:383114:12428','Heal and fortify Deathguard Kel'],
 ['90902:461780:259377','Injured Deathguard healed'],
 ['95196:470209:260146','Speak with Sully'],
]);
const creditAliases=new Map([['93058:466020:254825',{label:'Gelkis Captive rescued',actor:254825,action:'exact'}],['93567:466751:255777',{label:"Veteran's story told",actor:265375,action:'exact'}],['93044:466600:254930',{label:'Speak with Mulara',actor:253713}],['86813:457454:236987',{label:'Panacea administered',actor:235909,action:'heal'}],["94489:468886:257964",{label:'Injured Druids healed',actor:257964,action:'heal'}],["4921:382932:10668",{label:"Find Mankrik's Wife",actor:10668,action:'corpse'}],["94489:468803:258130",{label:'Find Jorel Windsinger',actor:258130,action:'corpse'}],['79940:446848:11080',{label:'Speak with Katherine and Learn More',actor:5492}],['79963:446894:218007',{label:'Heal Aeonas',actor:217996,action:'heal'}],['95432:470581:260417',{label:'Ogre Miners recruited',actor:260995,action:'recruit'}],['94907:470203:271293',{label:'Twilight Thrall captured',actor:258652,action:'capture'}],['95163:470096:266883',{label:'Young Paletusk returned',actor:258331,action:'capture'}],['96674:473857:265988',{label:'Escaped Sheep',actor:265962,action:'capture'}],['2118:381874:11836',{label:'Rabid Thistle Bear captured',actor:2164,action:'capture'}],['6661:383359:13017',{label:'Rats captured',actor:13016,action:'capture'}],['93016:465957:253623',{label:'Speak with Mordent Evenshade', actor:253471}],['79946:446962:218238',{label:'Learn more about Aeonas from Katherine', actor:5492}],['95125:469964:259966',{label:'Watch Ott craft the blade', actor:3539}],['96322:472838:264707',{label:'Decide What to do with Felflick', actor:263757}],['96622:473759:265899',{label:'Poultice Delivered to Enho', actor:265862}],['96622:473760:265900',{label:'Poultice Delivered to Maruke', actor:265895}],['4185:476332:269760',{label:'Advice from Lady Prestor', actor:1749}]]);
for(const [id,r] of Object.entries(q.quests)){
 const l=guide.match(new RegExp('^ *\\['+id+'\\]=\\{[^\\n]+','m'))?.[0];
 if(!l?.includes(','+JSON.stringify(r.title)+',{')||/^(Your First |An Epic Ride$)/.test(r.title))continue;
 const a=[];
 for(const o of r.objectives??[]){
  const key=[id,o.id,o.objectId].join(':');
  const alias=creditAliases.get(key);
  const actor=alias&&alias.label===o.text?alias.actor:o.objectId;
  const counter=o.type==='monster'&&(interactionCounter.get(key)===o.text||alias&&alias.label===o.text);
  if((!counter&&(o.type!=='talkTo'||o.amount!==1))||!Number.isSafeInteger(o.id)||!Number.isSafeInteger(o.objectId)||!o.text||/[|\x00-\x1f]/.test(o.text))continue;
  seen++;
  const n=names.get(actor);if(!n||(counts.get(n.toLowerCase())!==1&&alias?.action!=='exact')||/^(?:Dead |Corpse )/i.test(n))continue;
  if(r.objectives.filter(x=>x.text?.toLowerCase()===o.text.toLowerCase()).length!==1)continue;
  a.push('{'+[o.id,actor,JSON.stringify(o.text),...(actor!==o.objectId||alias?.action?[o.objectId]:[]),...(alias?.action?[JSON.stringify(alias.action)]:[])].join(',')+'}');found++;
 }
 if(a.length)out.push(' ['+id+']={'+a.join(',')+'},');
}
out.push('}','-- END NQTDB exact interaction objectives','');
const dest='NQT/NQTDB.lua', prior=fs.readFileSync(dest,'utf8');
const begin=prior.indexOf(out[0]), finish=prior.indexOf(out.at(-2),begin);
if(begin<0||finish<begin)throw Error("Expected an existing generated interaction block");
const until=finish+out.at(-2).length;
const newline=prior.slice(begin,until).includes("\r\n")?"\r\n":"\n";
const result=prior.slice(0,begin)+out.slice(0,-1).join(newline)+prior.slice(until);
fs.writeFileSync(dest,result);
console.log({seen,found});















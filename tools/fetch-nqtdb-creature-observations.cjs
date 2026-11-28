"use strict";
// Reproducible read of the explicitly pinned public observation archive. Never modifies the addon.
const fs=require('node:fs'),p=require('node:path'),crypto=require('node:crypto');
const rev='c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33',repo='JIVESCORP/eg-link-output-wowf';
const [dir,tree]=process.argv.slice(2);if(!dir||!tree)throw Error('CACHE_DIR VERIFIED_GIT_TREE_JSON');
const j=JSON.parse(fs.readFileSync(tree));if(j.sha!==rev||j.truncated)throw Error('unverified git tree');
const rows=j.tree.filter(r=>/^data\/wowf\/1\.60\.1\.\d+\/creatures\.json$/.test(r.path)).sort((a,b)=>a.path.localeCompare(b.path));
if(rows.length!==17)throw Error('unexpected number of sources');fs.mkdirSync(dir,{recursive:true});
const digest=b=>crypto.createHash('sha1').update('blob '+b.length+'\0').update(b).digest('hex');
async function one(r){
 const build=r.path.split('/')[2],f=p.join(dir,build+'-creatures.json');
 const b=fs.existsSync(f)?fs.readFileSync(f):await (async()=>{const response=await fetch('https://raw.githubusercontent.com/'+repo+'/'+rev+'/'+r.path);if(!response.ok)throw Error('HTTP '+response.status+' '+r.path);return Buffer.from(await response.arrayBuffer())})();
 if(b.length!==r.size||digest(b)!==r.sha)throw Error('archived content identity mismatch '+build);
 const m=JSON.parse(b).meta;if(m.clientBuild!==build||m.product!=='wowf'||m.license!=='CC BY 4.0'||m.dataset!=='creatures'||m.schemaVersion!==1)throw Error('wrong metadata '+build);
 if(!fs.existsSync(f))fs.writeFileSync(f,b);console.log(build,b.length);
}
(async()=>{let next=0;await Promise.all(Array.from({length:2},async()=>{while(next<rows.length)await one(rows[next++])}))})().catch(err=>{console.error(err.message);process.exitCode=1});

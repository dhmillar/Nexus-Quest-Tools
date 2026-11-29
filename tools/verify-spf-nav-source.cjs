const fs=require("fs"),crypto=require("crypto"),path=require("path");
const [dir, version = "1.50.1"] = process.argv.slice(2);
if (!dir || !["1.50.1", "1.51.1"].includes(version)) throw Error("usage: verify-spf-nav-source.cjs NAV_DIR [1.50.1|1.51.1]");
const rows=fs.readFileSync(path.join(__dirname,"spf-"+version+"-nav-blobs.tsv"),"utf8").trim().split(/\r?\n/).map(row=>row.split("\t"));
if (rows.some(([file,hash])=>!/^Nav\/Nav(?:0|1|2991)(?:_\d+)?\.lua$/.test(file) || !/^[0-9a-f]{40}$/.test(hash)) || new Set(rows.map(([f])=>f)).size!==rows.length) throw Error("invalid pinned blob manifest");
const ref=Object.fromEntries(rows);

let failed=[];
const names=fs.readdirSync(dir).filter(f=>/^Nav(?:0|1|2991)(?:_\d+)?\.lua$/.test(f));
if(names.length!==Object.keys(ref).length || Object.keys(ref).some(p=>!names.includes(path.basename(p))))throw Error("source file set mismatch");
for(const f of fs.readdirSync(dir).filter(f=>/^Nav(?:0|1|2991)(?:_\d+)?\.lua$/.test(f))){
 const orig=fs.readFileSync(path.join(dir,f),"utf8").replace(/\r\n/g,"\n");
 const trim=orig.replace(/^local ForeverCoreHostChunk = function\(\.\.\.\) /,"").replace(/\nend local _, ForeverCoreHostNs = [^\n]*\n*$/,"\n");
 const hash=b=>crypto.createHash("sha1").update("blob "+Buffer.byteLength(b)+"\0").update(b).digest("hex");
 const options=[trim,trim.trimEnd()+"\n",trim.trimEnd(),trim.trimEnd()+"\n\n",orig];
 if(!options.some(x=>hash(x)===ref["Nav/"+f]))failed.push(f);
}
console.log(JSON.stringify({files:names.length,verified:names.length-failed.length,unverified:failed}));
if(failed.length)process.exit(1);


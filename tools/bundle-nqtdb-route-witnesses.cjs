"use strict";
// Merge numeric route-witness blocks in NQTDB.lua; no TOC change or runtime file is required.
const fs=require('node:fs'),p=require('node:path');
const [addon,kill,hand,loot,objectLoot]=process.argv.slice(2);
if(!addon||!kill||!hand)throw Error('usage: addon historical-kill.lua stationary-handin.lua');
const file=p.join(addon,'NQTDB.lua'),old=fs.readFileSync(file,'utf8'),crlf=old.includes('\r\n');let text=old.replace(/\r\n/g,'\n');
if(!text.includes('db.ExactDuplicateApproaches={')||!text.includes('local db={}')||!text.includes('AT.NQTDB=db'))throw Error('unexpected base');
for(const [src,key,marker] of [[kill,'historical monster approaches','local supplemental={'],[hand,'stationary hand-in approaches','AT.NQTDB.StationaryHandInApproaches={'],...(loot?[[loot,'corroborated corpse item approaches','local supplemental={']]:[]),...(objectLoot?[[objectLoot,'corroborated object item approaches','local supplemental={']]:[])]){
 const raw=fs.readFileSync(src,'utf8').replace(/\r\n/g,'\n'), n=raw.indexOf(marker),hdr=raw.indexOf('local _,AT=...');
 if(n<0||hdr<0||hdr>=n)throw Error('unexpected generated source '+src);
 const begin='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
 let body=raw.slice(n).trimEnd();if(key==='stationary hand-in approaches')body=body.replace('AT.NQTDB.StationaryHandInApproaches={','db.StationaryHandInApproaches={');
 const block=begin+'\n'+raw.slice(0,hdr)+'do\n'+body+'\nend\n'+end+'\n';
 const i=text.indexOf(begin+'\n'),j=text.indexOf(end);
 if(i===-1&&j===-1){text=text.replace(/\n*$/,'\n')+block;continue}
 if(i<0||j<i||text.indexOf(begin+'\n',i+1)!==-1||text.indexOf(end,j+1)!==-1)throw Error('duplicate or damaged '+key);
 text=text.slice(0,i)+block+text.slice(j+end.length).replace(/^\n/,'');
}
if(crlf) text=text.replace(/\n/g,'\r\n');if(text!==old)fs.writeFileSync(file,text);


'use strict';
const fs=require('node:fs'),path=require('node:path');
const assert=require('node:assert/strict');
const {pack,unpackStyle,sheet,styles,buildStyles}=require('../content/styles.cjs');
const file=path.join(__dirname,'../index.html'),html=fs.readFileSync(file,'utf8');
assert.equal(buildStyles(html),html,'Rebuild the UI using node content/db.cjs build');
let source=0,packed=0,pictures=0;
for(const name of styles){
 const {encoded,bytes,assets,css}=sheet(name);
 assert.equal(unpackStyle(encoded,bytes),css);
 assert(!/https?:\/\//i.test(css.replace(/\/\*[\s\S]*?\*\//g,'')),'External link in '+name);
 source+=bytes;packed+=encoded.length;pictures+=Object.keys(assets).length;
}
assert(packed<.65*source);
for(const str of ['','а','Фонарь'.repeat(20),'abcd'.repeat(29900),Array.from({length:69000},(_,i)=>String.fromCharCode(i%2000+300)).join('')]){
 const raw=Buffer.from(str);
 assert.equal(unpackStyle(pack(raw).toString('base64'),raw.length),str);
}
assert.throws(()=>unpackStyle('AAAA',10));
console.log('Offline CSS round trip OK',{source,packed,pictures});

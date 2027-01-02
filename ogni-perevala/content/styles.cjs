'use strict';
// LZ4 block format. The build looks for matches in the preceding 64 KiB.
// See https://github.com/lz4/lz4/blob/dev/doc/lz4_Block_format.md
const fs=require('node:fs'),path=require('node:path');
const dir=path.join(__dirname,'..','ui');
const styles=['board','merchant','adventure','pocket','journey','surface'];
const kinds={woff2:'font/woff2',png:'image/png',webp:'image/webp'};
function pack(data){
 const output=[],tails=new Map(),previous=new Int32Array(data.length);
 const size=n=>{for(n-=15;n>=255;n-=255)output.push(255);if(n>=0)output.push(n)};
 let start=0,at=0;
 function sequence(to,length,offset){
  const n=to-start;
  output.push(Math.min(n,15)*16+Math.min(15,Math.max(0,length-4)));
  size(n);
  for(;start<to;start++)output.push(data[start]);
  if(!length)return;
  output.push(offset&255,offset>>>8);size(length-4);start+=length;
 }
 function index(i){
  const key=data.readUInt32LE(i);
  previous[i]=tails.get(key)??-1;tails.set(key,i);
 }
 while(at<=data.length-12){
  index(at);
  let length=0,distance=0,tries=48;
  for(let j=previous[at];j>=0&&at-j<=65535&&tries--;j=previous[j]){
   let k=4;
   while(at+k<data.length-5&&data[j+k]===data[at+k])k++;
   if(k>length){length=k;distance=at-j}
   if(length>=512)break;
  }
  if(!length){at++;continue}
  sequence(at,length,distance);
  for(at++;at<start;at++)index(at);
 }
 sequence(data.length,0,0);
 return Buffer.from(output);
}
// Also embedded in the game. Decodes one trusted, fixed-size style block synchronously.
function unpackStyle(encoded,size){
 const src=atob(encoded),out=new Uint8Array(size);
 let i=0,p=0;
 const byte=()=>src.charCodeAt(i++);
 function length(n){
  if(n===15){let x;do{x=byte();n+=x}while(x===255)}
  return n;
 }
 while(i<src.length){
  const token=byte(),n=length(token>>4);
  for(let k=0;k<n;k++)out[p++]=byte();
  if(i>=src.length)break;
  const offset=byte()+256*byte(),m=length(token&15)+4;
  if(!offset||offset>p||p+m>size)throw Error('Invalid style block');
  for(let k=0;k<m;k++){out[p]=out[p-offset];p++}
 }
 if(p!==size||i!==src.length)throw Error('Incomplete style block');
 return new TextDecoder().decode(out);
}
function applyStyle(encoded,size,assets){
 document.currentScript.previousElementSibling.textContent=unpackStyle(encoded,size).replace(/@asset:([\w.-]+)/g,(_,k)=>assets[k]);
}
function sheet(name){
 const file=path.join(dir,name+'.css');
 const css=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n');
 const assets={};
 for(const [,key] of css.matchAll(/@asset:([\w.-]+)/g)){
  const mime=kinds[path.extname(key).slice(1)];
  if(!mime||!Object.hasOwn(kinds,path.extname(key).slice(1)))throw Error('Unsupported asset '+key);
  assets[key]='data:'+mime+';base64,'+fs.readFileSync(path.join(dir,'assets',key)).toString('base64');
 }
 const buf=Buffer.from(css),encoded=pack(buf).toString('base64');
 if(unpackStyle(encoded,buf.length)!==css)throw Error('Style round trip failed for '+name);
 return {css,encoded,bytes:buf.length,assets};
}
function buildStyles(html){
 const eol=html.includes('\r\n')?'\r\n':'\n';
 const code=[unpackStyle,applyStyle].map(fn=>fn.toString().replace(/\r?\n/g,eol)).join(eol);
 for(const name of styles){
  const tag='<!-- UI:'+name+' -->',parts=html.split(tag);
  if(parts.length!==3)throw Error('Expected two '+tag+' markers');
  const {encoded,bytes,assets}=sheet(name);
  html=parts[0]+tag+'<style></style><script>'+eol+(name===styles[0]?code+eol:'')+
   "applyStyle('"+encoded+"',"+bytes+','+JSON.stringify(assets)+');'+eol+'</script>'+tag+parts[2];
 }
 return html;
}
module.exports={pack,unpackStyle,styles,sheet,buildStyles};

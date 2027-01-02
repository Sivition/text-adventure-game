'use strict';
// Editable sources. Only whitelisted data may cross a marker into the offline HTML.
const path=require('node:path');
const {shape,own,number,words,ensure,load,unique,code}=require('./fields.cjs');
const files=['orders','tales','archives','dialogues','lessons','topics','quests','scenes','campaign'];
const spells=['lantern','spark','stitch','dew','hush','wind'];
const originalOrders='healer wagon boats bell winter_store mine_ledger river_signal watch_repair ferry_register mine_lamps river_pilings watch_beacon'.split(' ');
const originalTales='scales bell shoe map bitter chair bench helmet grain tree stone knock bees letter well'.split(' ');
function readLibrary(){
 return Object.fromEntries(files.map(k=>[k,load(path.join(__dirname,'base',k+'.json'))]));
}
// Editing and test tools never execute the HTML to recover a book.
const {pack,unpackStyle}=require('./styles.cjs');
const bookTag='/* DATA:book */';
function readBook(html){
 const parts=html.split(bookTag);
 ensure(parts.length===3,'index.html','нужна пара меток DATA:book');
 const row=parts[1].match(/^JSON\.parse\(unpackStyle\('([A-Za-z0-9+/=]+)',(\d{1,8})\)\)$/);
 ensure(row&&+row[2]<=8*1024*1024,'index.html','неверный блок игровых текстов');
 return JSON.parse(unpackStyle(row[1],+row[2]));
}
function replaceData(html,name,tag,expr){
 const parts=html.split(tag);
 ensure(parts.length===3,name,'не найдена пара меток в HTML');
 return parts[0]+tag+expr+tag+parts[2];
}
function fillLibrary(html,library,extra){
 const text=JSON.stringify({...library,extra}),raw=Buffer.from(text);
 const zipped=pack(raw).toString('base64');
 html=replaceData(html,'base',bookTag,"JSON.parse(unpackStyle('"+zipped+"',"+raw.length+"))");
 ensure(JSON.stringify(readBook(html))===text,'base','ошибка при распаковке игровых текстов');
 for(const k of files)html=replaceData(html,k,'/* DATA:'+k+' */','roadBook.'+k);
 return replaceData(html,'catalog','/* CONTENT:JSON */','roadBook.extra');
}
function validateLibrary(lib,jobs){
 shape(lib,'base',files);
 for(const key of files.filter(k=>!['scenes','campaign'].includes(k))){
  ensure(Array.isArray(lib[key])&&lib[key].length,'base/'+key+'.json','нужен непустой массив');
 }
 const plot=lib.campaign;
 shape(plot,'campaign',['solo','duo','council','allies','camp']);
 const campLines=['call','guest','beacon','trade','founders','home'];
 shape(plot.camp,'campaign.camp',campLines);
 for(const k of campLines)words(plot.camp[k],'campaign.camp.'+k,270);
 for(const [key,count] of Object.entries({solo:4,duo:4,council:3,allies:2})){
  const rows=plot[key],base='campaign.'+key;
  ensure(Array.isArray(rows)&&rows.length===count,base,'нужно записей — '+count);
  rows.forEach((v,i)=>{
   const p=base+'['+i+']';
   if(count<4)return words(v,p,260);
   shape(v,p,i===3?['hook','hint']:['hook','hint','second','firstResult','secondResult']);
   for(const k of Object.keys(v))words(v[k],p+'.'+k,k==='second'?52:260);
  });
 }
 // IDs referenced from old saves must still identify the same person or town.
 for(const [j,id] of originalTales.entries())ensure(lib.tales.some(x=>x?.id===id&&x.job===j),'tales.'+id,'сохраните исходный ID и профессию '+j);
 for(const [i,id] of originalOrders.entries())ensure(lib.orders.some(x=>x?.id===id&&x.city===i%4),'orders.'+id,'сохраните исходный ID и номер города '+i%4);
 for(const [i,job] of jobs.entries()){
  ensure(lib.dialogues.some(x=>x?.job===i&&x.flirt&&x.reply),'dialogues.'+job,'нужен хотя бы один полный диалог');
 }
 for(const rune of spells)ensure(lib.lessons.some(x=>x?.rune===rune),'lessons.'+rune,'нужен базовый урок');
 for(let i=0;i<4;i++)ensure(lib.archives.some(x=>x?.region===i),'archives.'+i,'нужна запись об округе');
 const a=lib.scenes,w='scenes.',venues=['dance','walk','fire'];
 shape(a,'scenes',['dates','endings','witnesses','inn','mentor','advice']);
 shape(a.dates,w+'dates',venues);
 const texts=new Set();
 const line=(t,where)=>{words(t,where,260);unique(texts,t,where)};
 for(const id of venues){
  const scene=a.dates[id],key=w+'dates.'+id;
  shape(scene,key,['name','offer','beats']);
  words(scene.name,key+'.name',38);line(scene.offer,key+'.offer');
  ensure(Array.isArray(scene.beats)&&scene.beats.length>=1&&scene.beats.length<=16,key,'от 1 до 16 сцен');
  scene.beats.forEach((v,i)=>line(v,key+'.beats['+i+']'));
 }
 for(const [group,keys] of Object.entries({
  endings:[...venues,'hold','pause','stay'],inn:['welcome','done','work','room'],
  mentor:['first','again','hello','wit','bold','glass','study','laugh','limit','view','lesson','returning','stay','leave','warm','friends','memory'],advice:['listen','charm','scout']
 })){
  shape(a[group],w+group,keys);
  for(const key of keys)line(a[group][key],w+group+'.'+key);
 }
 ensure(Array.isArray(a.witnesses)&&a.witnesses.length===4,w+'witnesses','нужны четыре округа');
 a.witnesses.forEach((r,i)=>{
  const p=w+'witnesses['+i+']';
  shape(r,p,['material','low','high']);number(r.material,p+'.material',0,2);
  line(r.low,p+'.low');line(r.high,p+'.high');
 });
}
function conversationChecks(jobs,texts){
 const voices=new Set(),lessons=new Set();
 return {
  dialogues(row,w){
   shape(row,w,['id','job','greeting','road'],['flirt','reply']);
   number(row.job,w+'.job',0,jobs.length-1);
   code(row.id,w+'.id');unique(voices,row.id,w+'.id');
   ensure(own(row,'flirt')===own(row,'reply'),w,'flirt и reply задаются только вместе');
   for(const k of ['greeting','road','flirt','reply'])if(own(row,k)){
    words(row[k],w+'.'+k,k==='road'?180:125);unique(texts,row[k],w+'.'+k);
   }
  },
  lessons(row,w){
   shape(row,w,['id','rune','ask','choices','right','hint','reply']);
   code(row.id,w+'.id');unique(lessons,row.id,w+'.id');
   ensure(spells.includes(row.rune),w+'.rune','выберите '+spells.join(', '));
   ensure(Array.isArray(row.choices)&&row.choices.length===2,w+'.choices','ровно два ответа');
   number(row.right,w+'.right',0,1);
   const options=new Set();
   row.choices.forEach((v,i)=>{words(v,w+'.choices['+i+']',80);unique(options,v,w+'.choices')});
   for(const k of ['ask','hint','reply'])words(row[k],w+'.'+k,220);
   unique(texts,row.ask,w+'.ask');
  }
 };
}
module.exports={readLibrary,readBook,validateLibrary,fillLibrary,conversationChecks,spells,files};

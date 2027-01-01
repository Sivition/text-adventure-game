'use strict';
// Packages are data. Never load a model response with require(), eval() or a shell.
const fs=require('node:fs');
const types=['materials','recipes','orders','archives','encounters','tales'];
const icons='≋⌁◆●✿✦⚙▥∞◈◇✚♨';
const stations=['bench','settlement','forge','fire'];
const tag='/* CONTENT:JSON */';
const limit=Math.floor(1016790*1.10); // same budget as tests/relief.cjs
function ensure(ok,where,why){
 if(!ok)throw Error(where+' — '+why);
}
function read(file){
 return new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(fs.readFileSync(file));
}
function parse(text){
 // JSON.parse otherwise silently drops an earlier field with the same name.
 text=text.replace(/^\uFEFF/,'');
 let obj;
 try{obj=JSON.parse(text)}catch(e){throw Error('Нужен чистый JSON без Markdown. '+e.message)}
 const keys=[];
 for(const m of text.matchAll(/"(?:\\.|[^"\\])*"|[{}]/g)){
  if(m[0]==='{')keys.push(new Set());
  else if(m[0]==='}')keys.pop();
  else if(/^\s*:/.test(text.slice(m.index+m[0].length))){
   const key=JSON.parse(m[0]);
   ensure(!keys.at(-1).has(key),key,'повтор поля JSON');
   keys.at(-1).add(key);
  }
 }
 return obj;
}
function load(file){
 try{return parse(read(file))}catch(e){throw Error(file+' — '+e.message)}
}
const object=v=>!!v&&typeof v==='object'&&!Array.isArray(v);
const own=(o,k)=>Object.hasOwn(o,k);
function shape(value,where,required=[],optional=[]){
 ensure(object(value),where,'нужен объект');
 for(const k of required)ensure(own(value,k),where+'.'+k,'нет обязательного поля');
 for(const k of Object.keys(value))ensure(required.includes(k)||optional.includes(k),where+'.'+k,'лишнее поле');
}
function number(v,where,min,max){
 ensure(Number.isSafeInteger(v)&&v>=min&&v<=max,where,'нужно целое число от '+min+' до '+max);
}
function words(v,where,max){
 ensure(typeof v==='string'&&v===v.trim()&&/[а-яё]/i.test(v)&&v.length<=max,where,'нужен русский текст до '+max+' знаков без пробелов по краям');
 ensure(!v.includes(tag)&&!/[<>\p{Cc}\p{Cf}\p{Cs}\u2028\u2029\uFFFD]|\?{3}|(?:[РС][\u0400-\u04ff]){4}/u.test(v),where,'разметка, управляющие знаки или повреждённый текст');
}
function unique(set,v,where){
 const key=v.toLowerCase().replace(/ё/g,'е').replace(/\s+/g,' ');
 ensure(!set.has(key),where,'повтор «'+v+'»');
 set.add(key);
}
function code(v,where){
 ensure(typeof v==='string'&&/^[a-z][a-z0-9_]{1,39}$/.test(v)&&!(v in Object.prototype)&&!['prototype','food','water','__proto__'].includes(v),where,'нужен свободный ID из 2–40 знаков a-z, 0-9 и _, первый знак — буква');
}
// Only the existing literal tables, before any additions. A code expression fails closed.
function base(html){
 function table(name){
  const prefix='const '+name+'=';
  const start=html.indexOf('\n'+prefix)+1;
  ensure(start>0,name,'не найден исходный справочник');
  const src=html.slice(start+prefix.length);
  const end=src[0]==='['?']':'}';
  const first=src.split(/\r?\n/,1)[0].replace(/;$/,'');
  const last=src.indexOf('\n'+end);
  ensure(first.endsWith(end)||last>=0,name,'не найден конец справочника');
  const raw=(first.endsWith(end)?first:src.slice(0,last+2)).replace(/^\s*\/\/[^\n]*/gm,'');
  return JSON.parse(raw.replace(/'([^'\\]*)'|"(?:(?:\\.)|[^"\\])*"|([a-zA-Z_]\w*)\s*:|\.\d+/g,
   (token,str,key)=>str!==undefined?JSON.stringify(str):key?JSON.stringify(key)+':':token[0]==='.'?'0'+token:token));
 }
 return {items:table('craftItems'),weights:table('craftWeights'),prices:table('craftItemPrices'),
  tools:table('craftToolNames'),skills:table('survivalSkillNames'),recipes:table('craftRecipes'),
  orders:table('starter'),archives:table('districtArchives'),events:table('encounters'),
  jobs:table('jobs'),tales:table('fireside')};
}
function signature(r){
 const pairs=m=>Object.entries(m).sort(([a],[b])=>a.localeCompare(b));
 return JSON.stringify([pairs(r.need),pairs(r.out),r.tool,r.station]);
}
function compile(html,packs){
 const stock=base(html),ids=new Set(Object.keys(stock.items)),reachable=new Set(ids);
 const itemNames=new Set(),recipeNames=new Set(),recipeIds=new Set(),questIds=new Set(),titles=new Set(),texts=new Set();
 const signatures=new Set(stock.recipes.map(signature));
 const data=Object.fromEntries(types.map(k=>[k,[]]));
 for(const n of Object.values(stock.items))unique(itemNames,n,'craftItems');
 for(const r of stock.recipes){unique(recipeIds,r.id,'craftRecipes');unique(recipeNames,r.name,'craftRecipes')}
 for(const q of stock.orders){unique(questIds,q.id,'starter');unique(titles,q.title,'starter')}
 for(const a of stock.archives.flat()){unique(titles,a.title,'districtArchives');unique(texts,a.text,'districtArchives')}
 for(const [text] of Object.values(stock.events))unique(texts,text,'encounters');
 const taleIds=new Set();
 for(const story of stock.tales){
  unique(taleIds,story.id,'fireside');unique(titles,story.title,'fireside');unique(texts,story.opening,'fireside');
 }
 const weights={...stock.weights},names={...stock.items};
 for(const [file,pack] of packs){
  shape(pack,file,[],types);
  ensure(Object.keys(pack).length,file,'пустой пакет');
  for(const key of types)if(own(pack,key)){
   const list=pack[key];
   ensure(Array.isArray(list)&&list.length>=1&&list.length<=100,file+'.'+key,'нужен массив из 1–100 записей');
  }
  const pending=[];
  function quantities(map,w){
   ensure(object(map)&&Object.keys(map).length,w,'нужен непустой словарь ID и количеств');
   let kg=0;
   for(const [id,n] of Object.entries(map)){
    ensure(ids.has(id),w+'.'+id,'неизвестный предмет');
    number(n,w+'.'+id,1,20);kg+=weights[id]*n;
   }
   return kg;
  }
  function recipe(r,w){
   shape(r,w,['id','name','desc','need','out','skill','level'],['tool','station']);
   code(r.id,w+'.id');unique(recipeIds,r.id,w+'.id');
   words(r.name,w+'.name',60);unique(recipeNames,r.name,w+'.name');words(r.desc,w+'.desc',220);
   ensure(stock.skills.includes(r.skill),w+'.skill','навык из списка '+stock.skills.join(', '));
   number(r.level,w+'.level',0,5);
   if(own(r,'station'))ensure(stations.includes(r.station),w+'.station','варианты '+stations.join(', '));
   if(own(r,'tool'))ensure(typeof r.tool==='string'&&own(stock.tools,r.tool),w+'.tool','нужен инструмент '+Object.keys(stock.tools).join(', '));
   const tool=weights[r.tool]||0;
   for(const k of ['need','out']){
    const kg=quantities(r[k],w+'.'+k);
    ensure(kg+tool<=18.000001,w+'.'+k,'вместе с инструментом превышает 18 кг');
    ensure(!r.tool||!own(r[k],r.tool),w+'.'+k,'инструмент нельзя расходовать или создавать в том же рецепте');
   }
   ensure(!Object.keys(r.need).some(id=>own(r.out,id)),w,'один предмет на входе и на выходе');
   ensure(!signatures.has(signature(r)),w,'такой способ изготовления уже есть');
   signatures.add(signature(r));pending.push([r,w]);
  }
  for(const [i,m] of (pack.materials||[]).entries()){
   const w=file+'.materials['+i+']';
   shape(m,w,['id','name','weight','price','icon','need']);code(m.id,w+'.id');
   ensure(m.id.length<=35,w+'.id','не более 35 знаков для материала');
   ensure(!ids.has(m.id),w+'.id','занятый ID '+m.id);
   words(m.name,w+'.name',40);unique(itemNames,m.name,w+'.name');
   number(m.price,w+'.price',1,20);
   ensure(Number.isFinite(m.weight)&&m.weight>=.01&&m.weight<=18,w+'.weight','вес 0.01–18 кг');
   ensure(typeof m.icon==='string'&&[...icons].includes(m.icon),w+'.icon','один символ из '+icons);
   ids.add(m.id);weights[m.id]=m.weight;names[m.id]=m.name;
  }
  for(const [i,m] of (pack.materials||[]).entries()){
   const w=file+'.materials['+i+']';
   recipe({id:'make_'+m.id,name:m.name,desc:'Изготовить материал для ремесла и обмена.',need:m.need,out:{[m.id]:1},skill:'Ремесло',level:0},w);
   data.materials.push({id:m.id,name:m.name,icon:m.icon,weight:m.weight,price:m.price});
   data.recipes.push(pending.at(-1)[0]);
  }
  for(const [i,r] of (pack.recipes||[]).entries()){
   recipe(r,file+'.recipes['+i+']');data.recipes.push(r);
  }
  // Existing materials are obtainable. Unlock new ones in dependency order.
  for(let n=-1;n!==reachable.size;){
   n=reachable.size;
   for(const [r] of pending)if(Object.keys(r.need).every(id=>reachable.has(id)))
    for(const id of Object.keys(r.out))reachable.add(id);
  }
  for(const [r,w] of pending)for(const id of Object.keys(r.need))ensure(reachable.has(id),w+'.need.'+id,'нет пути получения из доступных материалов');
  for(const [i,q] of (pack.orders||[]).entries()){
   const w=file+'.orders['+i+']';
   shape(q,w,['id','title','city','intro','item','qty','pay','result']);
   code(q.id,w+'.id');unique(questIds,q.id,w+'.id');
   words(q.title,w+'.title',70);unique(titles,q.title,w+'.title');
   for(const k of ['intro','result'])words(q[k],w+'.'+k,350);
   number(q.city,w+'.city',0,3);number(q.item,w+'.item',0,2);number(q.qty,w+'.qty',1,20);number(q.pay,w+'.pay',1,200);
   ensure(q.qty*[3,5,1][q.item]<=18,w+'.qty','груз превышает 18 кг');
   data.orders.push(q);
  }
  for(const [i,a] of (pack.archives||[]).entries()){
   const w=file+'.archives['+i+']';
   shape(a,w,['region','title','text']);number(a.region,w+'.region',0,3);
   words(a.title,w+'.title',70);unique(titles,a.title,w+'.title');
   words(a.text,w+'.text',350);unique(texts,a.text,w+'.text');data.archives.push(a);
  }
  for(const [i,t] of (pack.tales||[]).entries()){
   const w=file+'.tales['+i+']';
   shape(t,w,['id','job','title','opening','offer','secret','ending']);
   code(t.id,w+'.id');unique(taleIds,t.id,w+'.id');number(t.job,w+'.job',0,stock.jobs.length-1);
   words(t.title,w+'.title',55);unique(titles,t.title,w+'.title');
   for(const k of ['opening','secret','ending'])words(t[k],w+'.'+k,220);
   words(t.offer,w+'.offer',100);unique(texts,t.opening,w+'.opening');
   data.tales.push(t);
  }
  for(const [i,e] of (pack.encounters||[]).entries()){
   const w=file+'.encounters['+i+']';
   shape(e,w,['kind','text']);
   ensure(typeof e.kind==='string'&&own(stock.events,e.kind),w+'.kind','неизвестная встреча');
   words(e.text,w+'.text',250);unique(texts,e.text,w+'.text');data.encounters.push(e);
  }
 }
 const parts=html.split(tag);
 ensure(parts.length===3,'index.html','нужна ровно одна пара меток CONTENT:JSON');
 const json=JSON.stringify(data).replace(/</g,'\\u003c');
 const output=parts[0]+tag+json+tag+parts[2];
 ensure(Buffer.byteLength(output)<=limit,'index.html','превышен бюджет '+limit+' байт. Уменьшите пакет.');
 return {output,data,names,stock};
}
module.exports={types,icons,stations,read,parse,load,compile,limit};

'use strict';
const assert=require('node:assert/strict');
const path=require('node:path');
const {current,verify,prompt}=require('../content/db.cjs');
const {compile,load,parse,types}=require('../content/catalog.cjs');
const c=current();
verify(c);
const sample=load(path.join(__dirname,'../content/example.json'));
const fixture=pack=>compile(c.html,[['example.json',pack]]);
const example=fixture(sample);
assert.equal(example.data.recipes.length,2);
assert.deepEqual(example.data.tales,sample.tales);
assert.throws(()=>compile(c.html,[['a',sample],['b',{tales:sample.tales}]]),/повтор/);
assert.equal(example.data.recipes[0].out.willow_cord,1);
assert.equal(compile(example.output,[['example.json',sample]]).output,example.output);
assert.equal(compile(example.output,c.batches).output,c.html);
for(const type of types){
 const task=prompt(c,type,1);
 const row=parse(task.trimEnd().split('\n').at(-1));
 assert.deepEqual(Object.keys(row),[type]);
 fixture(row);
}
assert.throws(()=>parse('{"qty":1,"\\u0071ty":2}'),/повтор поля/);
assert.throws(()=>parse('Пакет: {}'),/чистый JSON/);
assert.throws(()=>fixture({}),/пустой/);
assert.throws(()=>fixture({items:[]}),/лишнее/);
assert.throws(()=>fixture({orders:[sample.orders[0],sample.orders[0]]}),/повтор/);
for(const [type,change,reason] of [
 ['orders',{id:'healer'},/повтор/],
 ['orders',{city:4},/city/],
 ['orders',{pay:'5'},/pay/],
 ['orders',{qty:4},/18 кг/],
 ['orders',{title:'Сломано ???'},/повреждённый/],
 ['archives',{text:'Это </script>'},/разметка/],
 ['tales',{id:'scales'},/повтор/],
 ['tales',{job:15},/job/],
 ['tales',{offer:'А'.repeat(101)},/offer/],
 ['tales',{secret:'<b>Секрет</b>'},/разметка/],
 ['tales',{ending:''},/ending/],
 ['tales',{opening:c.stock.tales[0].opening},/повтор/],
 ['tales',{award:42},/лишнее поле/],
 ['encounters',{kind:'boss'},/kind/],
 ['encounters',{text:'А/* CONTENT:JSON */'},/разметка/],
 ['materials',{id:'constructor'},/ID/],
 ['materials',{id:'branch'},/занятый/],
 ['materials',{icon:'<b>'},/icon/],
 ['materials',{weight:0},/weight/],
 ['recipes',{need:{}},/непустой/],
 ['recipes',{need:{fake:1}},/неизвестный/],
 ['recipes',{out:{trap:0}},/целое/],
 ['recipes',{out:{branch:2}},/входе/],
 ['recipes',{need:{fiber:3},out:{rope:1}},/уже есть/],
 ['recipes',{tool:'fiber'},/tool/],
 ['recipes',{station:'palace'},/station/],
 ['recipes',{skill:'Алхимия'},/skill/]
]){
 const pack=structuredClone(sample);
 Object.assign(pack[type][0],change);
 assert.throws(()=>fixture(pack),reason);
}
const item=sample.materials[0];
assert.throws(()=>fixture({materials:[
 {...item,need:{bark:1}},{...item,id:'bark',name:'Кора',need:{willow_cord:1}}
]}),/нет пути/);
console.log('Catalog OK · prompts, data checks, deterministic build, accepted packages',c.batches.length);

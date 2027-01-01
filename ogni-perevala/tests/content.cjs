'use strict';
const assert=require('node:assert/strict');
const path=require('node:path');
const {current,verify,prompt}=require('../content/db.cjs');
const {compile,load,parse,types}=require('../content/catalog.cjs');
const {readLibrary,readBook}=require('../content/library.cjs');
const c=current();
verify(c);
const sample=load(path.join(__dirname,'../content/example.json'));
const fixture=pack=>compile(c.html,[['example.json',pack]]);
const example=fixture(sample);
assert.deepEqual(readBook(c.html),{...readLibrary(),extra:c.data});
assert.deepEqual(readBook(example.output),{...readLibrary(),extra:example.data});
assert.throws(()=>readBook(c.html.replace('/* DATA:book */','')),/меток/);
assert.throws(()=>readBook(c.html.replace('/* DATA:book */JSON.parse','/* DATA:book */print')),/блок/);
assert.throws(()=>readBook(c.html.replace(/(\/\* DATA:book \*\/JSON\.parse\(unpackStyle\('[^']+',)\d+/,'$199999999')),/блок/);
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
 ['topics',{after:'thread'},/after/],
 ['topics',{after:'last_cup'},/after/],
 ['topics',{choices:[]},/choices/],
 ['topics',{opening:'Тут {неизвестно}.'},/подстановку/],
 ['topics',{choices:sample.topics[0].choices.map(x=>({...x,need:'trust'}))},/условия/],
 ['topics',{choices:sample.topics[0].choices.map(x=>({...x,id:'same'}))},/повтор/],
 ['quests',{pick:'unknown'},/pick/],
 ['quests',{item:'spear'},/item/],
 ['quests',{item:'pawn'},/item/],
 ['quests',{item:'stone',qty:10},/qty/],
 ['quests',{pay:400},/pay/],
 ['quests',{job:2},/after/],
 ['quests',{id:'mouse_house'},/повтор/],
 ['quests',{after:'unavailable'},/after/],
 ['quests',{afterQuest:'no_such_quest',after:undefined},/afterQuest|after/],
 ['quests',{goal:'watch'},/item|qty/],
 ['quests',{outcome:'gift'},/outcome/],
 ['quests',{gift:sample.quests[0].paid},/gift/],
 ['dialogues',{id:'town_0'},/повтор/],
 ['dialogues',{job:99},/job/],
 ['dialogues',{greeting:'<script>Текст'},/разметка/],
 ['dialogues',{flirt:'Нам по пути? /* DATA:tales */'},/разметка/],
 ['lessons',{ask:c.stock.lessons[0].ask},/повтор/],
 ['lessons',{choices:['Да','да']},/повтор/],
 ['lessons',{rune:'ice'},/rune/],
 ['lessons',{right:2},/right/],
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
const plain=structuredClone(sample.dialogues[0]);
delete plain.flirt;assert.throws(()=>fixture({dialogues:[plain]}),/вместе/);
delete plain.reply;fixture({dialogues:[plain]});
for(const [type,target,field] of [['dialogues','5','job'],['tales','14','job'],['lessons','wind','rune']]){
 const draft=parse(prompt(c,type,1,target).trimEnd().split('\n').at(-1));
 assert.equal(String(draft[type][0][field]),target);
 assert(c.stock[type].some(x=>x.id===draft[type][0].id));
}
for(const [edit,expected] of [
 [x=>x.dialogues.pop(),/dialogues/],
 [x=>x.topics.find(q=>q.id==='cup').pick='missing',/pick/],
 [x=>x.topics.find(q=>q.id==='cup').after='cup',/after/],
 [x=>x.quests.find(q=>q.id==='lantern_call').afterQuest='lantern_call',/afterQuest/],
 [x=>x.quests.find(q=>q.id==='lantern_call').outcome='unknown',/outcome/],
 [x=>x.quests.find(q=>q.id==='lantern_call').goal='unreachable',/goal/],
 [x=>x.campaign.solo[1].hint='???',/hint/],
 [x=>x.tales[0].id='changed',/scales/],
 [x=>x.orders[0].city=3,/healer/],
 [x=>x.lessons.shift(),/lantern/],
 [x=>x.scenes.dates.walk.beats=[],/dates.walk/],
 [x=>x.scenes.inn.work='<script>Текст',/разметка/],
 [x=>x.archives.splice(0,3),/archives/]
]){
 const lib=readLibrary();edit(lib);assert.throws(()=>compile(c.html,[],lib),expected);
}
assert.throws(()=>compile(c.html.replace('/* DATA:tales */',''),[]),/меток/);
assert.throws(()=>fixture({quests:sample.quests}),/after/);
fixture({materials:sample.materials,topics:sample.topics,quests:[{...sample.quests[0],item:'willow_cord'}]});
for(const k of ['topics','quests']){
 const row=parse(prompt(c,k,2,'4').trimEnd().split('\n').at(-1));assert.equal(row[k][0].job,4);fixture(row);
}
// Several packs can feed the same conversation index, without adding scripts.
const batch=Array.from({length:60},(_,i)=>({id:'extra_'+i,job:i%15,greeting:'Добрый вечер, гость '+i+'.',road:'В трактире у ворот осталось мест — '+i+'.'}));
assert.equal(fixture({dialogues:batch}).data.dialogues.length,batch.length);
const item=sample.materials[0];
assert.throws(()=>fixture({materials:[
 {...item,need:{bark:1}},{...item,id:'bark',name:'Кора',need:{willow_cord:1}}
]}),/нет пути/);
console.log('Catalog OK · prompts, data checks, deterministic build, accepted packages',c.batches.length);

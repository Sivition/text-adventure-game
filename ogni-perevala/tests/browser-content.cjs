'use strict';
// Play on the temporary fixture. The real HTML and player saves are never touched.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const {pathToFileURL}=require('node:url');
const {current}=require('../content/db.cjs');
const {compile,load}=require('../content/catalog.cjs');
module.exports=async({call,run,dir})=>{
 const profile=await run(`(()=>{
  fresh(424242);s.hero.ready=true;survival().resources.fiber=5;
  delete survival().resources.willow_cord;
  return JSON.stringify(s);
 })()`);
 const fixture=path.join(dir,'sample-index.html');
 const pack=load(path.join(__dirname,'../content/example.json'));
 fs.writeFileSync(fixture,compile(current().html,[['example.json',pack]]).output);
 await call('Page.navigate',{url:pathToFileURL(fixture).href});
 for(let i=0;i<100;i++){
  if(await run("typeof extraCatalog!=='undefined'&&location.href.endsWith('/sample-index.html')&&typeof s==='object'"))break;
  await new Promise(resolve=>setTimeout(resolve,30));
 }
 const result=await run(`(()=>{
  s=JSON.parse(${JSON.stringify(profile)});upgrade();settle();equip();cast();titleHide();render();
  const k=survival(),r=k.resources;
  const legacy=validSaveForLoad(s)&&r.fiber===5&&r.willow_cord===0;
  r.branch=3;k.lifeSkills['Охота']=1;
  const original=rand;
  try{rand=()=>0;exploreRecipe('make_willow_cord');makeCraft('make_willow_cord')}finally{rand=original}
  const made=r.willow_cord===1&&r.branch===2&&r.fiber===3;
  inventoryGroup='materials';inventorySelected='willow_cord';inventory();
  const shown=modal.innerText.includes('Ивовый шнур')&&modal.innerText.includes('0.25');
  modal.close();k.recipes.push('woven_snare');makeCraft('woven_snare');modal.close();
  const used=r.willow_cord===0&&r.trap===1;
  s.p=s.cities[0].p;s.bag[1]=1;const gold=s.gold;
  deliver(0,'pier_scale');deliver(0,'pier_scale');
  const quest=s.gold===gold+6&&s.bag[1]===0&&s.completed.filter(x=>x==='pier_scale').length===1;
  s.extra=[{...extraCatalog.orders[0],title:'Моё поручение'}];
  const custom=validatePack(s.extra).length===1&&orders().filter(q=>q.id==='pier_scale').length===1&&orders().find(q=>q.id==='pier_scale').title==='Моё поручение';
  s.day=4;
  const archive=districtArchive({region:2}).title==='Лодка на крыше';
  s.p=near(s.p).find(p=>free(p));s.trek.encounter={kind:'cart',p:s.p};
  let text=false;for(let i=1;i<30;i++){s.day=i;if(eventPanel().includes('в канаве')){text=true;break}}
  const coins=s.gold;respond(true);
  const effect=s.gold===coins+4;
  makeCraft('make_willow_cord');modal.close();
  // Choose a real merchant whose stable variation is the sample.
  const town=s.places.find(t=>t.list.includes(0)&&worldHash(t.p,839)%2===1);
  if(!town)throw Error('Missing fixture merchant');
  s.p=town.p;enter();
  const j=town.folk.findIndex(n=>n.job===0),n=town.folk[j],stock=npcGoods(j),purse=s.gold;
  s.local=rooms(town).find(r=>r.id===n.at).loc;
  npcSell(j,'willow_cord');
  const sold=r.willow_cord===0&&stock.visible.willow_cord===1&&s.gold===purse+1;
  chat(j,true);residentTale(j);
  const story=extraCatalog.tales[0];
  const tale=modal.innerText.includes(story.title)&&modal.innerText.includes(story.offer)&&modal.innerText.includes(story.opening);
  answerTale(j,'listen');
  const memory=s.trek.tales[n.uid].id===story.id;
  flushSave();
  const saved=JSON.parse(localStorage.getItem(storage));
  const line=extraCatalog.dialogues[0];s.hero.age=24;modal.close();s.time=0;
  let greeted=false,replied=false;
  for(let day=1;day<=2;day++){
   s.day=day;
   if(dialogueFor(n,town).id!==line.id)continue;
   s.trek.spoken={};s.trek.residentContacts={};n.met=0;npcInventory(j);
   greeted=modal.innerText.includes(line.greeting);
   chat(j,true);
   const cold=modal.innerText.includes(line.road)&&!modal.querySelector('[data-flirt]');
   const was=s.day,name=n.name,trust=n.trust;
   s.day+=2;n.name='Соль Цветок';s.hero.gender='male';n.trust=4;s.trek.meetings[n.uid]=3;s.trek.spoken[n.uid]=s.day;
   s.trek.tales[n.uid].ending='keep';s.trek.replies={[n.uid]:{home:{pick:'warmth',day:was}}};npcInventory(j);
   replied=cold&&modal.innerText.includes(line.flirt)&&modal.innerText.includes(line.reply);
   s.day=was;n.name=name;n.trust=trust;s.trek.meetings[n.uid]=1;s.trek.spoken[n.uid]=was;
  }
  const topic=extraCatalog.topics[0],favorRow=extraCatalog.quests[0];
  s.trek.socialTalents={insight:1};talk(j,topic.id);
  const expanded=modal.innerText.includes(topic.title)&&modal.innerText.includes(topic.choices[1].say);
  sayTo(j,topic.id,topic.choices[1].id);
  const unlock=modal.innerText.includes(favorRow.title);
  favor(j,favorRow.id,'accept');
  survival().resources.berries=1;
  const sum=s.gold;
  favor(j,favorRow.id,'paid');favor(j,favorRow.id,'paid');
  const branch=modal.innerText.includes(favorRow.paid)&&s.gold===sum+favorRow.pay&&survival().resources.berries===0&&validSaveForLoad(s);
  const question=extraCatalog.lessons[0];
  const lessonSeed=Array.from({length:64},(_,i)=>i+1).find(i=>{s.seed=i;return lessonFor('spark').id===question.id});
  if(!lessonSeed)throw Error('Missing lesson fixture');
  modal.close();fresh(lessonSeed);s.hero.ready=true;s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===3).loc;
  runeLesson('spark');const asked=modal.innerText.includes(question.ask);
  answerLesson('spark',1-question.right);const hint=modal.innerText.includes(question.hint)&&!s.trek.magic;
  answerLesson('spark',question.right);
  const learned=modal.innerText.includes(question.reply)&&s.trek.magic?.known?.spark===0;
  return {legacy,made,shown,used,quest,custom,archive,text,effect,sold,tale,memory,greeted,replied,expanded,unlock,branch,asked,hint,learned,
   save:validSaveForLoad(saved)&&saved.trek.tales[n.uid].id===story.id&&saved.trek.camp.resources.trap===1&&saved.trek.camp.recipes.includes('make_willow_cord')};
 })()`);
 for(const [name,ok] of Object.entries(result))assert(ok,name+' '+JSON.stringify(result));
 console.log('Offline sample pack OK',result);
};

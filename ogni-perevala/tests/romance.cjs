'use strict';
const assert=require('node:assert/strict');
module.exports=async({run,click,check,view,shot,start})=>{
 const nextTo="s.local=rooms(current()).find(r=>r.id===current().folk[0].at).loc;render();";
 const meet="s.hero.age=24;s.hero.gender='male';s.p=s.places.find(t=>localLady(t.folk[0])&&t.list.includes(0)).p;enter();"+nextTo+"npcInventory(0);";
 const morning="modal.close();advanceWorld(128-s.time);"+nextTo+"npcInventory(0);";
 const chatClick=()=>click('.resident-answers [onclick^="chat("]');
 await view(1280,800);await run(start+";"+meet+"0");
 await chatClick();
 await check('First chat and direct command gate',()=>{
  const texts=new Set(residentLines.flatMap(x=>[x.greeting,x.flirt,x.reply].filter(Boolean))),n=current().folk[0];
  const before=s.time;privateTalk(0,'warm','walk','hold');chat(0,true);
  return {all:texts.size>=jobs.length*3,locked:!modal.querySelector('[data-flirt]')&&!s.trek.rendezvous,once:s.time===before&&s.trek.meetings[n.uid]===1,trade:!!$('npc-trade')};
 });
 await click('#panel [data-talk]');await click('[data-topic=home]');await click('[data-say=warmth]');
 assert(await run("!!modal.querySelector('[data-topic=knock]')&&!modal.querySelector('[data-topic=pillow]')"));
 await click('[data-topic=knock]');await click('[data-say=guest]');await click('[data-topic=cup]');await click('[data-say=half]');
 await shot('three-levels');
 await run("talk(0,'home');0");await click('[data-favor=kindle]');await click('#panel [onclick*="accept"]');
 await run("survival().resources.fiber=1;favor(0,'kindle','gift');npcInventory(0);0");
 assert(await run("!courting(0)"));
 await run(morning+"0");await chatClick();
 await check('Different answers close the old branch but preserve promises',()=>{
  const n=current().folk[0];sayTo(0,'home','joke');const changed=!!modal.querySelector('[data-topic=pillow]');
  const inaccessible=!offered(n,talkTopics.find(x=>x.id==='cup'));
  const prev=modal.innerHTML;talk(0,'cup');
  return {changed,inaccessible,noSkip:prev===modal.innerHTML,early:!courting(0),promise:hasFavor(n,favors.find(q=>q.id==='kindle'))};
 });
 await run(morning+"0");await chatClick();
 await check('Three days plus a meaningful reply, help and trust',()=>{
  const n=current().folk[0],t=s.trek;
  const job=t.favors;delete t.favors;const deed=!courting(0);t.favors=job;
  const answers=t.replies;delete t.replies;const words=!courting(0);t.replies=answers;
  return {deed,words,quip:modal.innerText.includes(dialogueFor(n).flirt),meet:!!modal.querySelector('[data-flirt=tease]')&&t.meetings[n.uid]===3};
 });
 await shot('flirt');
 const portrait=await run("Number(modal.querySelector('[data-face]').dataset.face)");
 await click('[data-flirt=tease]');await click('[data-date=dance]');await shot('dance');
 const picture=await run("(async()=>{const e=modal.querySelector('.painted-face'),src=getComputedStyle(e,'::before').backgroundImage.slice(5,-2),i=new Image();i.src=src;await i.decode();return [Number(e.dataset.face),i.naturalWidth,i.naturalHeight]})()");
 assert.deepEqual(picture,[portrait,640,480]);
 await check('No shortcut to a kiss or a private evening',()=>{
  const before=s.time;
  privateTalk(0,'tease','dance','kiss');privateTalk(0,'warm','fire','stay');
  return {locked:!s.trek.rendezvous&&s.time===before,visible:!modal.querySelector('[data-touch=kiss]')};
 });
 const before=await run('[left(),s.gold,s.rep,s.trek.tired,current().folk[0].trust,s.news.length]');
 await click('[data-touch=hold]');
 before[0]-=4;
 assert.deepEqual(await run("privateTalk(0,'tease','dance','kiss');[left(),s.gold,s.rep,s.trek.tired,current().folk[0].trust,s.news.length]"),before);
 await check('Save, legacy, malformed data and private journal',()=>{
  const copy=JSON.parse(JSON.stringify(s)),uid=current().folk[0].uid,m=copy.trek.rendezvous[uid];
  const saved=m.route==='dance'&&m.touch==='hold'&&m.count===1&&validSaveForLoad(copy);
  const old=structuredClone(copy);delete old.trek.meetings;delete old.hero.gender;
  const legacy=validSaveForLoad(old);
  old.hero.gender='x';const invalid=!validSaveForLoad(old);
  copy.trek.meetings[uid]=4;const dates=!validSaveForLoad(copy);copy.trek.meetings[uid]=3;
  const bad=[{route:'wrong'},{count:4},{day:0},{touch:'stay'},{touch:'invalid'},{route:'fire'},{count:'1'}].every(p=>{
   copy.trek.rendezvous[uid]={...m,...p};return !validSaveForLoad(copy);
  });
  flushSave();s=JSON.parse(localStorage.getItem(storage));cast();chronicle();
  return {saved,legacy,invalid,dates,bad,private:modal.innerText.includes(rendezvousEnds.hold)};
 });
 await run('settings();0');await click('#romance-pref');
 await check('Personal toggle and journal',()=>{
  const valid=validSaveForLoad(s);npcInventory(0);
  return {valid,off:!!s.trek.hideRomance,concealed:!romanceJournal()&&!modal.querySelector('.firespark'),contact:!!taleLink(0)};
 });
 await run('settings();0');await click('#romance-pref');await view(320,568);
 await run(morning+"arrive(0);0");await click('[data-flirt=warm]');
 assert(await run("!modal.querySelector('[data-date=fire]')"));
 await click('[data-date=walk]');await shot('invite-small');await click('[data-touch=kiss]');
 await run(morning+"0");await click('[data-flirt=warm]');await click('[data-date=fire]');await shot('hearth');await click('[data-touch=stay]');
 await check('Third date by the fire',()=>{
  const m=s.trek.rendezvous[current().folk[0].uid];
  return {memory:m.day===5&&m.count===3&&m.touch==='stay',consent:modal.innerText.includes(rendezvousEnds.stay),valid:validSaveForLoad(s)};
 });
 await run('npcInventory(0);0');await click('[data-flirt=friends]');await click('#choice-cancel');
 assert(await run("!!modal.querySelector('[data-flirt=friends]')"));
 await click('[data-flirt=friends]');await click('#choice-accept');
 await check('Friendship keeps conversation open',()=>{
  const n=current().folk[0],m=s.trek.rendezvous[n.uid];npcInventory(0);
  return {friends:m.route==='friends',normal:!!taleLink(0)&&!!$('npc-trade'),quiet:!flirtInline(0)&&!romanceJournal(),save:validSaveForLoad(s)};
 });
 const prove="s.day=3;{const n=current().folk[0],uid=n.uid;n.trust=4;s.trek.meetings={[uid]:3};s.trek.spoken={[uid]:3};s.trek.residentContacts={[uid]:true};s.trek.replies={[uid]:{home:{pick:'joke',day:2}}};s.trek.tales={[uid]:{id:firesideStory(n).id,day:1,pick:'listen',ending:'keep'}}}";
 await run(start+";"+meet+prove+";npcInventory(0);0");
 await check('Age, gender, trust, time, place, AP, route and sign-off',()=>{
  const n=current().folk[0],p=s.local,day=s.time,trust=n.trust,name=n.name;
  const guarded=()=>{privateTalk(0,'warm','walk','hold');return !flirtInline(0)&&!s.trek.rendezvous};
  s.hero.age=17;const youngHero=guarded();s.hero.age=18;n.age=17;const youngNpc=guarded();n.age=18;
  s.hero.gender='female';const female=guarded()&&!!talkPartner(0);s.hero.gender='male';
  n.name='Мирон Стриж';const male=guarded()&&!!talkPartner(0);n.name=name;
  s.local=136;const elsewhere=guarded();s.local=p;
  n.trust=0;const cold=!courting(0);n.trust=trust;
  s.time=96;const night=guarded();s.time=31;privateTalk(0,'warm','walk','hold');
  const short=!s.trek.rendezvous;s.time=day;
  for(const [a,b] of [['fire','stay'],['walk','stay'],['dance','bad'],['bogus','kiss']])privateTalk(0,'warm',a,b);
  const intact=!s.trek.rendezvous&&s.time===day;
  privateTalk(0,'warm','walk','pause');
  return {youngHero,youngNpc,female,male,elsewhere,cold,night,short,intact,adult:s.trek.rendezvous[n.uid].touch==='pause'};
 });
 await run(start+";s.hero.age=24;s.hero.gender='male';0");
 await check('A woman can decline without punishment',()=>{
  const shy=(t,n,j)=>j>0&&localLady(n)&&worldHash(t.p,197+n.job)%5===0;
  const t=s.places.find(t=>t.folk.some((n,j)=>shy(t,n,j)));
  const j=t.folk.findIndex((n,j)=>shy(t,n,j)),n=t.folk[j],id=n.uid;
  s.p=t.p;enter();s.local=rooms(t).find(r=>r.id===n.at).loc;chat(j,true);
  s.day=3;n.trust=4;s.trek.spoken[id]=3;s.trek.meetings[id]=3;s.trek.replies={[id]:{home:{pick:'joke',day:2}}};
  s.trek.tales={[id]:{id:firesideStory(n).id,day:1,pick:'listen',ending:'keep'}};
  const before=[n.trust,s.time,s.rep,s.gold].join();
  privateTalk(j,'warm');
  return {declined:s.trek.rendezvous[id].route==='friends',free:before===[n.trust,s.time,s.rep,s.gold].join(),safe:!flirtInline(j)};
 });
 for(const mode of ['coop','race']){
  await run(start+";startPairDraft('"+mode+"');for(let i=0;i<2;i++){s.hero.ready=true;s.hero.age=26;readyPair()}takeTurn();"+meet+prove+";privateTalk(0,'tease','walk','hold');toggleFlirt();modal.close();pass();takeTurn();"+meet+"0");
  await check('Separate relationships '+mode,()=>{
   const uid=current().folk[0].uid,other=s.duo.other.trek;
   const independent=other.hideRomance&&other.rendezvous[uid].touch==='hold'&&!s.trek.rendezvous&&!s.trek.hideRomance&&!romanceJournal();
   chat(0,true);privateTalk(0,'warm','walk','pause');
   const blocked=!s.trek.rendezvous&&other.rendezvous[uid].touch==='hold';
   const copy=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(copy);
   copy.duo.other.trek.rendezvous[uid].touch='unknown';
   return {independent,blocked,valid,malformed:!validSaveForLoad(copy)};
  });
 }
};

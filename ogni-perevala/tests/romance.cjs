// Real clicks in both conversation surfaces, followed by isolated guards and save checks.
const assert=require('node:assert/strict');
module.exports=async({run,click,check,view,shot,start})=>{
 const nextTo="s.local=rooms(current()).find(r=>r.id===current().folk[0].at).loc;render();";
 const meet="s.hero.age=24;s.p=s.places[0].p;enter();"+nextTo+"npcInventory(0);";
 await view(1280,800);
 await run(start+";"+meet+"0");
 await click('.resident-answers [onclick^="chat("]');
 await check('Direct replies for each trade',()=>{
  const texts=new Set(residentLines.flatMap(x=>[x.greeting,x.flirt,x.reply].filter(Boolean))),n=current().folk[0];
  return {all:texts.size>=jobs.length*3,quip:modal.innerText.includes(dialogueFor(n).flirt),respond:!!modal.querySelector('[data-flirt=tease]'),stillTrade:!!$('npc-trade')};
 });
 await shot('flirt');
 await click('[data-flirt=tease]');
 await check('First invitation',()=>({fireLater:!modal.querySelector('[data-date=fire]'),walk:!!modal.querySelector('[data-date=walk]')}));
 await click('[data-date=dance]');
 await shot('dance');
 const before=await run('[left(),s.gold,s.rep,s.trek.tired,current().folk[0].trust,s.news.length]');
 await click('[data-touch=kiss]');
 const after=await run("privateTalk(0,'tease','dance','kiss');[left(),s.gold,s.rep,s.trek.tired,current().folk[0].trust,s.news.length]");
 before[0]-=4;
 assert.deepEqual(after,before,'Costs once, with no public record or reward');
 await check('Persistent private scene',()=>{
  const copy=JSON.parse(JSON.stringify(s)),uid=current().folk[0].uid,m=copy.trek.rendezvous[uid];
  const saved=m.route==='dance'&&m.touch==='kiss'&&m.count===1&&validSaveForLoad(copy);
  const old=JSON.parse(JSON.stringify(copy));delete old.trek.rendezvous;
  const bad=[{route:'wrong'},{count:3},{day:0},{touch:'stay'},{touch:'invalid'},{route:'fire'},{count:'1'}].every(p=>{
   copy.trek.rendezvous[uid]={...m,...p};return !validSaveForLoad(copy);
  });
  flushSave();s=JSON.parse(localStorage.getItem(storage));cast();chronicle();
  return {saved,legacy:validSaveForLoad(old),bad,private:modal.innerText.includes(rendezvousEnds.dance)};
 });
 await run('settings();0');await click('#romance-pref');
 await check('Preference and private journal',()=>{
  const valid=validSaveForLoad(s);npcInventory(0);
  return {valid,off:!!s.trek.hideRomance,concealed:!romanceJournal()&&!modal.querySelector('.firespark'),contact:!!taleLink(0)};
 });
 await run('settings();0');await click('#romance-pref');
 await view(320,568);
 await run("modal.close();advanceWorld(128-s.time);"+nextTo+"arrive(0);0");
 await click('[data-flirt=warm]');
 await shot('invite-small');
 await click('[data-date=fire]');
 await shot('hearth');
 await click('[data-touch=stay]');
 await check('Follow-up by the fire',()=>{
  const m=s.trek.rendezvous[current().folk[0].uid];
  return {memory:m.day===2&&m.count===2&&m.touch==='stay',consent:modal.innerText.includes(rendezvousEnds.stay),valid:validSaveForLoad(s)};
 });
 await run('npcInventory(0);0');await click('[data-flirt=friends]');await click('#choice-cancel');
 assert(await run("!!modal.querySelector('[data-flirt=friends]')"));
 await click('[data-flirt=friends]');await click('#choice-accept');
 await check('Friendship keeps conversation open',()=>{
  const n=current().folk[0],m=s.trek.rendezvous[n.uid];npcInventory(0);
  return {friends:m.route==='friends',normal:!!taleLink(0)&&!!$('npc-trade'),quiet:!flirtInline(0)&&!romanceJournal(),save:validSaveForLoad(s)};
 });
 await run(start+";"+meet+"chat(0,true);0");
 await check('Age, trust, time, place, AP, route and sign-off',()=>{
  const n=current().folk[0],p=s.local,day=s.time,trust=n.trust;
  const guarded=()=>{privateTalk(0,'warm','walk','hold');return !flirtInline(0)&&!s.trek.rendezvous};
  s.hero.age=17;const youngHero=guarded();s.hero.age=18;n.age=17;const youngNpc=guarded();n.age=18;
  s.local=136;const elsewhere=guarded();s.local=p;
  n.trust=0;const cold=guarded();n.trust=trust;
  s.time=96;const night=guarded();s.time=31;privateTalk(0,'warm','walk','kiss');
  const short=!s.trek.rendezvous;s.time=day;
  for(const [a,b] of [['fire','stay'],['walk','stay'],['dance','bad'],['bogus','kiss']])privateTalk(0,'warm',a,b);
  const intact=!s.trek.rendezvous&&s.time===day;
  privateTalk(0,'warm','walk','pause');
  return {youngHero,youngNpc,elsewhere,cold,night,short,intact,adult:s.trek.rendezvous[n.uid].touch==='pause'};
 });
 await run(start+";s.hero.age=24;0");
 await check('Resident can decline without punishment',()=>{
  const t=s.places.find(t=>t.folk.some((n,j)=>j>0&&worldHash(t.p,197+n.job)%5===0));
  const j=t.folk.findIndex((n,j)=>j>0&&worldHash(t.p,197+n.job)%5===0),n=t.folk[j];
  s.p=t.p;enter();s.local=rooms(t).find(r=>r.id===n.at).loc;chat(j,true);
  const before=[n.trust,s.time,s.rep,s.gold].join();
  privateTalk(j,'warm');
  return {declined:s.trek.rendezvous[n.uid].route==='friends',free:before===[n.trust,s.time,s.rep,s.gold].join(),safe:!flirtInline(j)};
 });
 for(const mode of ['coop','race']){
  await run(start+";startPairDraft('"+mode+"');for(let i=0;i<2;i++){s.hero.ready=true;s.hero.age=26;readyPair()}takeTurn();"+meet+"chat(0,true);privateTalk(0,'tease','walk','hold');toggleFlirt();modal.close();pass();takeTurn();"+meet+"0");
  await check('Separate relationships '+mode,()=>{
   const uid=current().folk[0].uid,other=s.duo.other.trek;
   const independent=other.hideRomance&&other.rendezvous[uid].touch==='hold'&&!s.trek.rendezvous&&!s.trek.hideRomance&&!romanceJournal();
   chat(0,true);privateTalk(0,'warm','walk','pause');
   const both=s.trek.rendezvous[uid].touch==='pause'&&other.rendezvous[uid].touch==='hold';
   const copy=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(copy);
   copy.duo.other.trek.rendezvous[uid].touch='unknown';
   return {independent,both,valid,malformed:!validSaveForLoad(copy)};
  });
 }
};

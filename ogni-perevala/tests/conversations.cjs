'use strict';
const assert=require('node:assert/strict');
module.exports=async({run,click,check,view,shot,start})=>{
 const nextTo="s.local=rooms(current()).find(r=>r.id===current().folk[0].at).loc;render();";
 const meet="s.p=s.places[0].p;enter();"+nextTo+"npcInventory(0);";
 await view(1280,800);
 await run(start+";s.hero.age=24;"+meet+"0");
 assert(await run("!modal.querySelector('[data-talk]')"));
 await click('#panel .resident-answers [onclick^="chat("]');
 await click('#panel .resident-answers [data-talk]');
 await shot('talks');
 await click('#panel [data-topic=oak]');
 await check('Trust gate and locked request',()=>{
  const cost=s.time;
  favor(0,'mouse_house','accept');sayTo(0,'oak','rent');
  return {disabled:modal.querySelector('[data-say=rent]').disabled,clean:!s.trek.favors&&!s.trek.replies,time:s.time===cost};
 });
 await click('#panel [data-say=roof]');
 await shot('remember');
 await click('#panel [data-favor=mouse_house]');
 await click('#panel [onclick*="accept"]');
 await click('#panel [onclick="office()"]');
 await shot('promises');
 await check('Offer in assignment log',()=>{
  const q=favors.find(x=>x.id==='mouse_house'),n=current().folk[0];
  const before=modal.innerText,hasEntry=before.includes(q.title)&&before.includes(n.name)&&before.includes(venues[n.at][0]);
  const m=s.trek.favors[q.id],now=s.time;
  sayTo(0,'oak','rent');favor(0,q.id,'paid');
  const short=!m.end&&now===s.time&&s.trek.replies[n.uid].oak.pick==='roof';
  survival().resources.branch=2;
  s.time=31;favor(0,q.id,'paid');s.time=now;
  const enough=survival().resources.branch===2&&!m.end;
  const p=s.local;s.local=136;favor(0,q.id,'gift');s.local=p;
  return {hasEntry,short,enough,notRemote:!m.end&&m.uid===n.uid,persistent:validSaveForLoad(JSON.parse(JSON.stringify(s)))};
 });
 await click('#panel .assignment-book [onclick^="favor("]');
 await view(320,568);await shot('favor-small');
 const values=await run('[s.gold,s.rep,heroProgress().xp,s.time]');
 await click('#panel [onclick*="paid"]');
 assert.deepEqual(await run("favor(0,'mouse_house','gift');[s.gold,s.rep,heroProgress().xp,s.time,survival().resources.branch]"),[values[0]+5,values[1],values[2]+5,values[3]+4,0]);
 await check('Resident job settles once and persists',()=>{
  const n=current().folk[0],job=favors.find(x=>x.id==='mouse_house');
  const done=!!favorLog(true).includes(job.paid)&&!favorLog().includes(job.title);
  flushSave();const copy=JSON.parse(localStorage.getItem(storage));
  const ok=validSaveForLoad(copy);s=structuredClone(copy);cast();
  const old=structuredClone(copy);delete old.trek.replies;delete old.trek.favors;
  const bad=['bad-uid','bad-day','bad-end','bad-pick'].every(type=>{
   const test=structuredClone(copy),m=test.trek.favors.mouse_house;
   if(type==='bad-uid')m.uid='stranger';
   if(type==='bad-day')m.day=test.day+1;
   if(type==='bad-end')m.end='bonus';
   if(type==='bad-pick')test.trek.replies[n.uid].oak.pick='</script>';
   return !validSaveForLoad(test);
  });
  return {done,ok,bad,legacy:validSaveForLoad(old),loaded:!!favorLog(true).includes(job.paid)};
 });
 await run("modal.close();advanceWorld(128-s.time);"+nextTo+"talk(0,'oak');0");
 await shot('tomorrow');
 assert(await run("modal.innerText.includes(talkTopics.find(x=>x.id==='oak').choices[0].again)"));
 await click('#panel [onclick="talk(0)"]');
 await click('#panel [data-topic=home]');
 await check('Topic context and insight',()=>{
  const readable=modal.innerText.includes(s.hero.name),locked=modal.querySelector('[data-say=read]').disabled;
  s.trek.socialTalents={insight:1};talk(0,'home');
  return {readable,locked,unlocked:!modal.querySelector('[data-say=read]').disabled,sequence:!offered(current().folk[0],talkTopics.find(x=>x.id==='seat'))};
 });
 await click('#panel [data-say=warmth]');
 await click('#panel [data-topic=seat]');
 await check('Follow-up, charisma, scouting, place and time',()=>{
  const locked=modal.querySelector('[data-say=company]').disabled;
  s.trek.socialTalents.charisma=1;talk(0,'seat');
  const free=!modal.querySelector('[data-say=company]').disabled;
  talk(0,'whistle');const unscouted=modal.querySelector('[data-say=trail]').disabled;
  s.trek.scoutedDistricts={[s.p]:true};talk(0,'whistle');const scouted=!modal.querySelector('[data-say=trail]').disabled;
  const name=modal.innerText.includes(current().name);s.time=96;sayTo(0,'whistle','trail');
  return {locked,free,unscouted,scouted,name,night:!s.trek.replies[current().folk[0].uid].whistle};
 });
 await view(390,844);
 await run(start+";s.p=s.places[0].p;enter();(()=>{const t=current(),n=t.folk.find(n=>n.job===5);n.at=5;s.local=rooms(t).find(r=>r.id===5).loc;render();innVisit()})();0");
 await click('#panel .inn-actions [onclick^="npcInventory("]');
 await click('#panel .resident-answers [onclick^="chat("]');
 await click('#panel [data-talk]');await shot('inn-topics');
 assert(await run("!!modal.querySelector('[data-topic=last_cup]')&&!!modal.querySelector('[data-favor=pie]')"));
 for(const mode of ['coop','race']){
  const help=meet+"chat(0,true);sayTo(0,'home','warmth');favor(0,'kindle','accept');survival().resources.fiber=1;";
  await run(start+";startPairDraft('"+mode+"');for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}takeTurn();"+help+"favor(0,'kindle','gift');modal.close();pass();takeTurn();0");
  assert(await run("!s.trek.favors&&!s.trek.replies&&!favorLog(true)"));
  await run(help+"favor(0,'kindle','paid');0");
  await check('Individual tasks '+mode,()=>{
   const saved=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(saved),a=s.trek,b=s.duo.other.trek;
   saved.duo.other.trek.favors.kindle.day=10;
   return {valid,other:!validSaveForLoad(saved),gift:b.favors.kindle.end==='gift'&&s.duo.other.rep===1,cash:a.favors.kindle.end==='paid'&&s.rep===0,
    consumed:a.camp.resources.fiber===0&&b.camp.resources.fiber===0,personal:a.replies!==b.replies};
  });
 }
};

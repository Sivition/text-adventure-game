'use strict';
const assert=require('node:assert/strict');
module.exports=async({call,run,click,check,view,shot,start,frame})=>{
 await view(1366,768);
 await run(start+";motionMode='reduced';syncMotionPreference();s.roadOdds=0;s.chance=0;render();0");
 await shot('trail');
 await click('#mission .quest-track');
 await shot('trail-log');
 await check('Objective and a way out',()=>({
  chapter:modal.innerText.includes(quest()[1]),city:modal.innerText.includes(s.cities[0].name),
  tabs:modal.querySelectorAll('[data-quest-page]').length>=3,start:!s.stage&&!!trailMarker
 }));
 await click('[data-quest-page=work]');
 assert(await run("modal.innerText.includes('Кошель')"));
 await click('[data-quest-page=main]');
 const from=await run('s.p');
 await click('#panel [onclick="pinStory()"]');
 assert.deepEqual(await run('[s.p,s.navTarget===quest()[0],s.time]'),[from,true,0]);
 const distance=await run('storyRoute().distance');
 for(let i=0;i<distance;i++){
  const p=await run("(()=>{const q=storyRoute().first,[x,y]=hexXY(q),r=board.getBoundingClientRect(),k=Math.min(r.width/mapWidth,r.height/mapHeight);return {x:r.left+r.width/2+(x+16-mapWidth/2+cameraShiftX)*k,y:r.top+r.height/2+(y+16-mapHeight/2+cameraShiftY)*k,q}})()");
  for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,button:'left',clickCount:1,x:p.x,y:p.y});
  for(let n=0;n<40&&!await run('!anim&&s.p==='+p.q);n++)await frame();
  assert.equal(await run('s.p'),p.q);
 }
 assert(await run("s.p===quest()[0]&&$('field-guide-action').innerText.includes('Мельниц')"));
 await click('#field-guide-action');
 await shot('trail-mill');
 await click('#panel [onclick="investigate(1)"]');
 await check('Rescue witness without double award',()=>{
  const money=s.gold,rep=s.rep,time=s.time;
  investigate(1);
  const old=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(old);
  old.casefile[2]=1;
  const future=!validSaveForLoad(old);
  delete old.casefile;
  return {stage:s.stage===1,allies:storyAllies()===1&&s.rep===1,same:s.gold===money&&rep===s.rep&&s.time===time,valid,future,legacy:validSaveForLoad(old)};
 });
 await click('#panel [onclick="pinStory()"]');
 await view(390,844);
 for(const id of [1,2]){
  await run("s.p=quest()[0];render();openSceneBuilding();0");
  await click(id===2?'#panel [onclick="investigate()"]':'#panel [onclick="investigate(1)"]');
  await click('#panel [onclick="pinStory()"]');
 }
 await run("s.p=quest()[0];render();office();0");
 await shot('trail-proof');
 assert(await run("s.stage===3&&s.history.length===3&&storyAllies()===2&&modal.querySelectorAll('.quest-notes li').length===3"));
 await run("openSceneBuilding();resolveStory('council');0");
 assert(await run("s.stage===3&&modal.querySelector('[onclick*=council]').disabled"));
 await run("s.bag[2]=1;render();openSceneBuilding();0");
 await shot('trail-council');
 await click('#panel [onclick*=council]');
 await check('Council and aftermath',()=>{
  const g=s.gold,r=s.rep;
  decide(true);decide('council');
  return {end:s.stage===4&&s.end.includes(campaign.council[s.motive]),paid:g===18&&s.gold===g&&s.rep===r&&r===4,spent:s.bag[2]===0,once:s.history.at(-1)===s.end&&s.history.length===4,valid:validSaveForLoad(JSON.parse(JSON.stringify(s)))};
 });
 for(const type of ['race','coop']){
  await run(start+";startPairDraft('"+type+"');for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}takeTurn();s.p=quest()[0];render();openSceneBuilding();0");
  await click('#panel [onclick="investigate(1)"]');
  await run('modal.close();pass();takeTurn();office();0');
  await check('Clues after actual pass '+type,()=>{
   const saved=JSON.parse(JSON.stringify(s)),count=coop()?1:0;
   return {other:s.duo.turn===1,story:s.stage===count&&s.history.length===count,choices:storyAllies()===count,ui:modal.querySelectorAll('.quest-notes li').length===count,valid:validSaveForLoad(saved)};
  });
  await run("modal.close();s.p=quest()[0];investigate(1);if(s.stage===2){s.p=quest()[0];investigate()}else{s.p=quest()[0];investigate(1);s.p=quest()[0];investigate()}s.p=quest()[0];s.duo.other.p=s.p;render();openSceneBuilding();0");
  await click('#panel [onclick*="resolveGate"][onclick*=home]');
  if(type==='coop'){
   assert(await run('!!s.duo.proposal&&!s.finished&&!$("choice-sheet").open'));
   await click('#panel [onclick="pass()"]');await click('#take-turn');
   await run('openSceneBuilding();0');
   await click('#panel [onclick*="resolveGate"][onclick*=home]');
  }
  await click('#choice-accept');
  assert(await run("s.finished&&s.end.includes(campaign.allies[0])&&validSaveForLoad(JSON.parse(JSON.stringify(s)))"));
 }
 console.log('Expedition, council, allies, private clues and shared proposal OK');
};

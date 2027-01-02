// Optional Chrome integration check: run with `node tests/browser-talents.cjs`.
const assert=require('node:assert/strict');
const {spawn}=require('node:child_process');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
const chromePath=process.env.CHROME_PATH||'C:/Program Files/Google/Chrome/Application/chrome.exe';
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'ogni-talents-'));
const chrome=spawn(chromePath,['--headless','--disable-gpu','--remote-debugging-port=0','--user-data-dir='+dir,'about:blank'],{stdio:['ignore','ignore','pipe']});
let done=false;
chrome.stderr.on('data',async function listener(chunk){
 const match=String(chunk).match(/DevTools listening on (ws:\/\/[^/]+)\//);
 if(!match||done)return;done=true;chrome.stderr.off('data',listener);
 try{
  const [page]=await (await fetch(match[1].replace('ws:','http:')+'/json/list')).json();
  const ws=new WebSocket(page.webSocketDebuggerUrl),pending=new Map();let id=0;
  const runtimeErrors=[],externalRequests=[];
  const ux=process.argv.includes('--ux');
  const content=process.argv.includes('--content');
  const systems=process.argv.includes('--systems');
  const relief=ux||content||systems||process.argv.includes('--relief');
  ws.onmessage=e=>{
   const r=JSON.parse(e.data);
   if(r.method==='Network.requestWillBeSent'&&/^https?:/.test(r.params.request.url))externalRequests.push(r.params.request.url);
   if(r.method==='Runtime.exceptionThrown'){
    const error=r.params.exceptionDetails;
    runtimeErrors.push(error.exception?.description||error.text);
   }
   if(r.id&&pending.has(r.id)){pending.get(r.id)(r);pending.delete(r.id)}
  };
  await new Promise(resolve=>ws.onopen=resolve);
  const call=(method,params={})=>new Promise(resolve=>{pending.set(++id,resolve);ws.send(JSON.stringify({id,method,params}))});
  const run=async expression=>{const r=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.result.exceptionDetails)throw Error(r.result.exceptionDetails.exception?.description||r.result.exceptionDetails.text);return r.result.result.value};
  await call('Runtime.enable');
  if(relief){
   await call('Network.enable');
   await call('Network.setBlockedURLs',{urls:['http://*','https://*']});
  }
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof fresh')==='function')break;await new Promise(r=>setTimeout(r,50))}
  if(content){
   await require('./browser-content.cjs')({call,run,dir});
   assert.deepEqual(runtimeErrors,[]);
   assert.deepEqual(externalRequests,[]);
   ws.close();
   return;
  }
  if(ux||systems){
   await require(systems?'./systems.cjs':'./ux.cjs')({call,run});
   assert.deepEqual(runtimeErrors,[]);
   assert.deepEqual(externalRequests,[]);
   ws.close();
   return;
  }
  const worlds=await run(`[1,42,424242,99999999,42].map(seed=>{
   fresh(seed);
   return {seed:s.seed,cells:s.land.length,objects:s.tile.length,cities:s.cities.map(city=>city.p),
    inhabitants:s.npcs.length,map:JSON.stringify([s.land,s.tile,s.sites]),valid:validSaveForLoad(JSON.parse(JSON.stringify(s)))};
  })`);
  assert.deepEqual(worlds.at(-1),worlds[1],'the same seed must recreate the same world');
  assert.equal(new Set(worlds.map(world=>world.map)).size,4,'different seeds must yield different maps');
  for(const world of worlds){
   assert.equal(world.cells,875);
   assert.equal(world.objects,875);
   assert.equal(world.inhabitants,8);
   assert.equal(new Set(world.cities).size,4);
   assert(world.cities.every(p=>Number.isInteger(p)&&p>=0&&p<world.cells));
   assert(world.valid,'generated world must be valid after JSON serialization');
  }
  console.log('browser seed generation OK');
  const result=await run(`(()=>{
   const check=(ok,message)=>{if(!ok)throw Error(message)};
   localStorage.clear();fresh(42084);s.hero.ready=true;
   delete s.trek.fieldTalents;
   check(validSaveForLoad(s),'legacy single rejected');
   s.trek.points=6;
   studyFieldTalent('builder');studyFieldTalent('builder');studyFieldTalent('builder');
   check(fieldTalentRank('builder')===2&&campBuildStamina(4)===2&&s.trek.points===4,'builder rank or limit');
   studyFieldTalent('toolcare');studyFieldTalent('guard');
   check(craftToolWear()===3&&guardStaminaCost()===2,'field action effects');
   studySocialTalent('insight');manage(0);check(s.trek.points===0&&s.trek.skills[0]===1,'old rank or points');
   studyFieldTalent('guard');check(fieldTalentRank('guard')===1,'purchase without points');
   const single=JSON.parse(JSON.stringify(s));check(validSaveForLoad(single),'single save rejected');
   s=single;check(fieldTalentRank('builder')===2&&socialRank('insight')===1&&s.trek.skills[0]===1,'single reload lost ranks');
   fresh(42085);s.hero.ready=true;s.hero.name='Первый';
   s.duo={mode:'coop',turn:0,spent:0,setup:false,other:JSON.parse(JSON.stringify(personal())),clues:[0,0],bridge:-1,proposal:null};
   s.duo.other.hero.name='Второй';delete s.trek.fieldTalents;delete s.duo.other.trek.fieldTalents;
   check(validSaveForLoad(s),'legacy pair rejected');
   s.trek.points=2;studyFieldTalent('guard');
   swap();check(s.hero.name==='Второй'&&fieldTalentRank('guard')===0,'second inherited first rank');
   s.trek.points=2;studyFieldTalent('toolcare');studySocialTalent('charisma');
   const pair=JSON.parse(JSON.stringify(s));check(validSaveForLoad(pair),'pair save rejected');
   s=pair;check(fieldTalentRank('toolcare')===1&&socialRank('charisma')===1,'second reload lost ranks');
   swap();check(s.hero.name==='Первый'&&fieldTalentRank('guard')===1&&fieldTalentRank('toolcare')===0,'first reload lost ranks');
   check(guardStaminaCost()===2&&craftToolWear()===4,'first action effects leaked');
   flushSave();
   return {single:single.trek.fieldTalents,pairFirst:s.trek.fieldTalents,pairSecond:s.duo.other.trek.fieldTalents};
  })()`);
  assert.equal(result.single.builder,2);assert.equal(result.pairFirst.guard,1);assert.equal(result.pairSecond.toolcare,1);
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof fieldTalentRank')==='function')break;await new Promise(r=>setTimeout(r,50))}
  assert.deepEqual(await run('[s.hero.name,fieldTalentRank("guard"),s.duo.other.trek.fieldTalents.toolcare]'),['Первый',1,1]);
  for(const [width,height] of [[1280,800],[390,844]]){
   await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false});
   const menu=await run(`(()=>{
    titleShow();const actions=[...document.querySelectorAll('#title-actions button')].map(b=>b.textContent.trim());
    titleContinue();const continued=$('title-screen').hidden;takeTurn();
    titleShow();newJourneyMenu();const offered=modal.textContent.includes('Один герой');
    titleNewGame();const warned=modal.textContent.includes('Начать без сохранения текущего');
    newJourneyMenu();const cancelled=s.hero.name==='Первый'&&s.duo.turn===0;
    modal.close();storyBegin();const backFromStory=[...document.querySelectorAll('#title-actions button')].some(b=>b.textContent.includes('Назад в меню'));
    titleShow();startPairDraft('coop');creator();const backFromCreator=[...modal.querySelectorAll('button')].some(b=>b.textContent.includes('Назад'));
    cancelPair();const pairCancelled=s.hero.name==='Первый'&&s.duo.turn===0&&!s.duo.setup;
    titleShow();
    return {actions,continued,offered,warned,cancelled,backFromStory,backFromCreator,pairCancelled,overflow:document.documentElement.scrollWidth>innerWidth};
   })()`);
   assert(menu.actions.includes('Продолжить поход')&&menu.actions.includes('Новый поход')&&menu.actions.includes('Сохранения'));
   for(const key of ['continued','offered','warned','cancelled','backFromStory','backFromCreator','pairCancelled'])assert(menu[key],width+' '+key);
   assert(!menu.overflow,width+' horizontal overflow');
   console.log('browser menu OK',width,height,JSON.stringify(menu));
  }
  const saves=await run(`(async()=>{
   const sheet=$('choice-sheet'),yes=$('choice-accept'),no=$('choice-cancel');
   const before=JSON.stringify(s);saveLibrary();
   const hasSlots=modal.querySelectorAll('.save-slot').length===3;
   writeCheckpoint();if(sheet.open)yes.click();const checkpoint=readCheckpoint();
   const input=$('load');input.dataset.kind='save';
   const upload=async content=>{const transfer=new DataTransfer();transfer.items.add(new File([content],'journey.json',{type:'application/json'}));input.files=transfer.files;await input.onchange()};
   await upload('{');const invalidKept=JSON.stringify(s)===before&&sheet.open&&yes.hidden&&$('choice-text').textContent.includes('JSON');
   no.click();s.gold+=7;const changed=JSON.stringify(s);
   await upload(JSON.stringify(checkpoint));
   const warned=sheet.open&&!yes.hidden&&document.activeElement===no;
   no.click();const cancelled=!sheet.open&&JSON.stringify(s)===changed&&modal.open;
   loadCheckpoint();yes.click();const restored=s.gold===checkpoint.gold&&!!$('take-turn');
   takeTurn();s.gold+=2;saveLibrary();
   await upload(JSON.stringify(checkpoint));yes.click();const imported=s.gold===checkpoint.gold&&!!$('take-turn');
   takeTurn();
   return {hasSlots,invalidKept,warned,cancelled,restored,imported};
  })()`);
  for(const [key,value] of Object.entries(saves))assert(value,'save flow '+key);
  console.log('browser saves OK',JSON.stringify(saves));
  await call('Emulation.setDeviceMetricsOverride',{width:844,height:390,deviceScaleFactor:1,mobile:false});
  const town=await run(`(async()=>{
   fresh(42086);s.hero.ready=true;s.p=s.places[0].p;
   condition().stamina=100;enter();
   const overview=modal.querySelectorAll('.town-building').length;
   const faces=venues.map((_,id)=>townBuildingArtwork(current(),{id}));
   const distinctFaces=faces.length===16&&new Set(faces).size===faces.length&&faces.every(x=>x.startsWith('<svg'));
   const landmarks=['mill','marketBuilding','hallBuilding','forgeBuilding','archiveBuilding','healerBuilding','gateBuilding'].map(name=>envArtwork(name));
   const uniqueLandmarks=new Set(landmarks).size===landmarks.length;
   let passed=0,cost=0;
   for(const target of rooms(current()).filter(r=>r.id!==15)){
    condition().stamina=100;const start=s.local,stamina=condition().stamina;
    visitTownBuilding(target.id);
    for(let i=0;i<120&&(route.length||anim);i++)await new Promise(r=>setTimeout(r,25));
    const arrived=s.local===target.loc,opened=modal.open;
    cost+=stamina-condition().stamina;
    if(!arrived||!opened)break;
    passed++;if(modal.open)modal.close();townOverview();
   }
   const returned=modal.querySelectorAll('.town-building').length===overview;
   return {overview,passed,cost,returned,distinctFaces,uniqueLandmarks,visibleMap:board.parentElement.getBoundingClientRect().top<innerHeight};
  })()`);
  assert(town.overview>=3&&town.passed===town.overview-1&&town.cost>0&&town.returned&&town.distinctFaces&&town.uniqueLandmarks&&town.visibleMap,'town navigation '+JSON.stringify(town));
  console.log('browser town OK',JSON.stringify(town));
  const buildings=await run(`(()=>{
   const setup=id=>{fresh(42087);s.hero.ready=true;s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===id).loc;condition().stamina=100;modal.close();arrive();};
   setup(1);s.discovered=s.places.slice(0,3).map(t=>t.p);const hallButton=modal.textContent.includes('ОХ');service();const hall=!!current().report;
   setup(2);s.bag=[3,3,1];const forgeButton=modal.textContent.includes('ОХ');service();const forge=s.gold>8&&s.bag[0]===2&&s.bag[1]===2;
   setup(4);s.trek.wound=1;condition().injuries=['test'];const beforeGold=s.gold;heal();const healer=s.gold===beforeGold-2&&s.trek.wound===0;
   setup(3);const archiveButton=modal.querySelector('#interior')!==null&&modal.textContent.includes('ОХ');service();const archive=s.local===null&&Number.isInteger(s.navTarget);
   fresh(42088);s.hero.ready=true;s.p=s.cities[0].p+2;s.tile[s.p]=17;s.bag=[3,2,1];openSceneBuilding();const millButton=modal.textContent.includes('2 леса, 1 руда');transact('mill');const mill=s.flags.includes(s.p)&&s.orders===1;
   return {hallButton,hall,forgeButton,forge,healer,archiveButton,archive,millButton,mill};
  })()`);
  for(const [key,value] of Object.entries(buildings))assert(value,'building '+key);
  console.log('browser buildings OK',JSON.stringify(buildings));
  const survey=await run(`(()=>{
   fresh(42089);s.hero.ready=true;s.local=null;const cost=surveyCost();
   const before=s.time;environment();const offered=modal.textContent.includes('Обследовать местность');
   surveyCell();const record=kit().fieldSurvey[s.p],stone=groundHere().stone;
   const spent=s.time-before;
   surveyCell();const repeat=s.time===before+cost&&groundHere().stone===stone;
   const copy=JSON.parse(JSON.stringify(s));s=copy;
   const restored=kit().fieldSurvey[s.p].searched&&groundHere().stone===stone;
   const original=s.p;s.p=s.cities[0].p+3;s.tile[s.p]=18;revealCellSource();const marsh=surveySource()==='marsh';
   s.p=original;const streamCell=Array.from({length:875},(_,p)=>p).find(p=>!s.sites[p]&&worldHash(p,821)%3===0&&worldHash(p,823)%5!==0);
   s.p=streamCell;s.tile[s.p]=0;revealCellSource();const stream=surveySource()==='stream';
   return {offered,cost,spent,stone,repeat,restored,marsh,stream,source:record.source||'none'};
  })()`);
  assert(survey.offered&&survey.spent===survey.cost&&survey.stone>0&&survey.repeat&&survey.restored&&survey.marsh&&survey.stream,'survey '+JSON.stringify(survey));
  console.log('browser survey OK',JSON.stringify(survey));
  const loot=await run(`(()=>{
   fresh(42090);s.hero.ready=true;s.local=null;
   const cells=Array.from({length:875},(_,p)=>p).filter(p=>!s.sites[p]&&baseWorldObjects(p).some(o=>o.id==='crate'));
   const full=cells.filter(p=>{s.p=p;return !!getObject('crate').data.items.fiber});
   const rate=full.length/cells.length;
   const cell=full[0];
   s.p=cell;const crate=getObject('crate');survival().lifeSkills['Собирательство']=2;const item=Object.keys(crate.data.items)[0];
   const before=survival().resources[item]||0;
   openObject('crate');const closed=modal.querySelectorAll('.env-object-item').length===0;
   objectTake(item);const locked=(survival().resources[item]||0)===before;
   inspectObject('crate');const opened=crate.data.inspected&&modal.querySelectorAll('.env-object-item').length>0;
   objectTake(item);const taken=(survival().resources[item]||0)===before+1;
   const found=s.trek.discoveryXP===4;
   inspectObject('crate');const once=s.trek.discoveryXP===4;
   const remaining=crate.data.items[item];const snapshot=JSON.parse(JSON.stringify(s));s=snapshot;
   const persistent=getObject('crate').data.items[item]===remaining;
   return {closed,locked,opened,taken,persistent,found,once,mixed:rate>.3&&rate<.7};
  })()`);
  for(const [key,value] of Object.entries(loot))assert(value,'loot '+key);
  await new Promise(resolve=>setTimeout(resolve,450));
  const hit=await run(`(()=>{openObject('crate');const r=modal.querySelector('.env-object-item').getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2,rect:[r.x,r.y,r.width,r.height]}})()`);
  await new Promise(resolve=>setTimeout(resolve,450));
  await call('Input.dispatchMouseEvent',{type:'mouseMoved',x:hit.x,y:hit.y});
  const hover=await run(`(()=>{const r=modal.querySelector('.env-object-item').getBoundingClientRect();return [r.x,r.y,r.width,r.height]})()`);
  assert.deepEqual(hover,hit.rect,'loot hit area moves on hover');
  console.log('browser loot OK',JSON.stringify(loot));
  const items=await run(`(()=>{
   fresh(42091);s.hero.ready=true;
   const ids=Object.keys(craftItems),complete=ids.every(id=>craftWeights[id]>0&&craftIcons[id]&&craftItemPrices[id]>0&&craftItemGuide[id]?.every(Boolean));
   const categories=ids.every(id=>Object.values(inventoryGroups).some(group=>group.includes(id)));
   const uniqueRecipes=new Set(craftRecipes.map(r=>r.id)).size===craftRecipes.length;
   const k=survival();k.resources.scrap=2;k.resources.stone=1;k.lifeSkills['Ремесло']=1;k.recipes.push('pot');k.fieldBenches[fieldBenchKey()]=true;
   makeCraft('pot');const crafted=k.resources.pot===1&&k.resources.scrap===0;
   setInventoryGroup('gear');inventorySelect('pot');const described=modal.textContent.includes('Кипятить сырую воду')&&modal.textContent.includes('цена 5 мон.');
   const clothing=cfg.gear[2][0]==='Тёплый плащ'&&cfg.gear[2][1]>0;
   return {count:ids.length,complete,categories,uniqueRecipes,crafted,described,clothing};
  })()`);
  assert(items.count>=22&&items.complete&&items.categories&&items.uniqueRecipes&&items.crafted&&items.described&&items.clothing,'item catalog '+JSON.stringify(items));
  console.log('browser items OK',JSON.stringify(items));
  const pack=await run(`(()=>{
   fresh(42092);s.hero.ready=true;const k=survival(),ground=groundHere(),stash=stashHere();
   ground.stone=1;k.resources.wood=20;
   const full=!roomFor('stone');takeGround('stone',()=>{});
   const groundKept=ground.stone===1&&k.resources.stone===0;
   k.resources.wood=0;takeGround('stone',()=>{});
   const picked=ground.stone===0&&k.resources.stone===1;
   stashPut('stone');const stored=stash.stone===1&&k.resources.stone===0;
   k.resources.wood=20;stashTake('stone');const stashKept=stash.stone===1&&k.resources.stone===0;
   k.resources.wood=0;stashTake('stone');const retrieved=stash.stone===0&&k.resources.stone===1;
   const save=JSON.parse(JSON.stringify(s));s=save;
   return {full,groundKept,picked,stored,stashKept,retrieved,persistent:survival().resources.stone===1};
  })()`);
  for(const [key,value] of Object.entries(pack))assert(value,'pack '+key);
  console.log('browser pack OK',JSON.stringify(pack));
  const crafting=await run(`(()=>{
   fresh(42093);s.hero.ready=true;let k=survival();k.recipes.push('herbalInfusion');k.lifeSkills['Медицина']=1;k.resources.herb=3;k.resources.berries=2;
   makeCraft('herbalInfusion');const fireBlocked=k.resources.herb===3&&k.resources.tonic===0;
   k.resources.torch=1;makeCraft('herbalInfusion');const fireMade=k.resources.herb===0&&k.resources.berries===0&&k.resources.tonic===1;
   fresh(42094);s.hero.ready=true;k=survival();k.recipes.push('forgedSpear');k.lifeSkills['Ремесло']=2;k.resources.scrap=2;k.resources.wood=1;k.resources.rope=1;
   makeCraft('forgedSpear');const forgeBlocked=k.resources.scrap===2&&k.resources.spear===0;
   s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===2).loc;modal.close();
   makeCraft('forgedSpear');const forgeMade=k.resources.scrap===0&&k.resources.wood===0&&k.resources.rope===0&&k.resources.spear===1;
   return {fireBlocked,fireMade,forgeBlocked,forgeMade};
  })()`);
  for(const [key,value] of Object.entries(crafting))assert(value,'craft '+key);
  console.log('browser crafting OK',JSON.stringify(crafting));
  await call('Emulation.setDeviceMetricsOverride',{width:844,height:390,deviceScaleFactor:1,mobile:false});
  const market=await run(`(()=>{
   fresh(42095);s.hero.ready=true;s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===0).loc;s.cities[0].stock[2]=1;s.gold=50;modal.close();arrive();
   const card=modal.querySelectorAll('.market-card')[2],button=[...card.querySelectorAll('button')].find(b=>b.getAttribute('onclick')==="expeditionTrade('buy',2)");
   card.scrollIntoView({block:'center'});button.focus();const before=modal.scrollTop,gold=s.gold,crystals=s.bag[2],buy=price(2);
   button.click();const after=modal.scrollTop,focused=document.activeElement?.closest('.market-card')===modal.querySelectorAll('.market-card')[2];
   button.click();const safe=s.bag[2]===crystals+1&&s.cities[0].stock[2]===0&&s.gold===gold-buy;
   return {cards:modal.querySelectorAll('.market-card').length,before,after,focused,safe};
  })()`);
  assert(market.cards===3&&market.before>0&&Math.abs(market.after-market.before)<3&&market.focused&&market.safe,'market '+JSON.stringify(market));
  console.log('browser market OK',JSON.stringify(market));
  const camp=await run(`(()=>{
   fresh(42096);s.hero.ready=true;s.local=null;const k=survival();
   Object.assign(k.resources,{branch:11,stone:4,fiber:4,rope:1,wood:1,pot:1});k.dirtyWater=1;
   const seed=s.r,first=envSceneVariation().markup;
   const stable=first.includes('<svg')&&envSceneVariation().markup===first&&s.r===seed;
   environment();
   const campButton=modal.querySelector('button[onclick="sceneBuilding()"]');
   campButton?.click();
   const menu=!!modal.querySelector('.camp-panel');
   modal.close();
   const home=s.p;foundCampSite();buildCampStructure('hearth');buildCampStructure('shelter');
   const built=campStructureBuilt('hearth')&&campStructureBuilt('shelter');
   lightFieldFire();const lit=fieldFireLit()&&k.resources.wood===0;
   boilFieldWater();const boiled=k.dirtyWater===0&&k.water===3;
   const saved=JSON.parse(JSON.stringify(s));s.p=near(home).find(p=>free(p))??home;s.p=home;
   const returned=campStructureBuilt('shelter')&&fieldFireLit();s=saved;
   return {stable,menu,built,lit,boiled,returned,persistent:campStructureBuilt('hearth')&&campStructureBuilt('shelter')};
  })()`);
  for(const [key,value] of Object.entries(camp))assert(value,'camp '+key);
  console.log('browser camp OK',JSON.stringify(camp));
  const survivalCheck=await run(`(()=>{
   fresh(42097);s.hero.ready=true;let k=kit();k.hunger=60;k.thirst=60;
   const food=k.food,water=k.water;eat();drink();
   const needs=k.hunger===15&&k.thirst===15&&k.food===food-1&&k.water===water-1;
   s.trek.wound=1;const wraps=k.bandages;bandage();const healed=s.trek.wound===0&&k.bandages===wraps-1;
   s.time=96;while(weather().temp>=0&&s.day<25)s.day++;
   const bare=JSON.parse(JSON.stringify(s.trek)),clothed=JSON.parse(JSON.stringify(s.trek));
   bare.vitals.bodyTemp=36.6;clothed.vitals.bodyTemp=36.6;clothed.camp.gear=[2];
   stepVitals(bare);stepVitals(clothed);const warm=clothed.vitals.bodyTemp>bare.vitals.bodyTemp;
   s.p=s.places[0].p;s.local=null;s.time=0;s.trek.tired=20;s.gold=10;
   const forecastValue=forecast(false,true),expected=Math.max(0,20-forecastValue);
   sleepNow(false,true);const slept=s.trek.tired===expected&&s.gold===8;
   return {needs,healed,warm,forecastValue,slept};
  })()`);
  for(const [key,value] of Object.entries(survivalCheck))if(key!=='forecastValue')assert(value,'survival '+key);
  console.log('browser survival OK',JSON.stringify(survivalCheck));
  const events=await run(`(()=>{
   fresh(42098);s.hero.ready=true;s.local=null;const original=rand;
   s.roadOdds=5;s.trek.steps=0;rand=()=>20;encounter('scan');const low=!s.trek.encounter;
   s.trek.steps=200;rand=()=>20;encounter('scan');const high=s.trek.encounter?.kind==='trail';
   rand=original;const crystals=s.bag[2];respond(true);const rewarded=s.bag[2]===crystals+1&&!s.trek.encounter;
   respond(true);const once=s.bag[2]===crystals+1;
   const copy=JSON.parse(JSON.stringify(s));s=copy;rand=()=>0;encounter('scan');rand=original;
   const dayLimit=!s.trek.encounter&&s.bag[2]===crystals+1;
   s.trek.encounter={kind:'herbalist',p:s.p};const gold=s.gold,herbs=survival().resources.herb;
   respond(true);respond(true);const herbalist=s.gold===gold-1&&survival().resources.herb===herbs+2;
   s.trek.encounter={kind:'wayfarer',p:s.p};s.trek.tired=10;kit().thirst=10;respond(true);
   const wayfarer=s.trek.tired===5&&kit().thirst===15;
   return {low,high,rewarded,once,dayLimit,herbalist,wayfarer};
  })()`);
  for(const [key,value] of Object.entries(events))assert(value,'events '+key);
  console.log('browser events OK',JSON.stringify(events));
  const residents=await run(`(()=>{
   fresh(42099);s.hero.ready=true;s.p=s.places[0].p;enter();const town=current(),person=town.folk[0],uid=person.uid;
   const room=rooms(town).find(r=>r.id===person.at);s.local=room.loc;modal.close();
   const faces=town.folk.map(n=>residentPortrait(n,true));
   const registry=town.folk.length>=3&&new Set(town.folk.map(n=>n.uid)).size===town.folk.length&&new Set(faces).size>=3&&town.folk.every(n=>n.traits?.length&&typeof n.summary==='function');
   const portrait=residentPortrait(person,true),hidden=residentInsight(person).includes('познакомьтесь');
   const trust=person.trust||0;chat(0);const met=person.trust===trust+1&&s.trek.residentContacts[uid]===true;
   s.trek.points=2;studySocialTalent('insight');const traits=residentInsight(person).includes(person.traits[0]);
   studySocialTalent('insight');const skill=residentInsight(person).includes(person.summary());
   const samePortrait=residentPortrait(person,true)===portrait;
   const beforeRumor=districtScouted(town);s.trek.scoutedDistricts??={};s.trek.scoutedDistricts[town.p]=true;
   const rumor=!beforeRumor&&regionalWitness(town).length>0;
   const saved=JSON.parse(JSON.stringify(s));s=saved;
   const persistent=s.trek.residentContacts[uid]===true&&current().folk[0].trust===trust+1&&residentPortrait(current().folk[0],true)===portrait;
   return {registry,hidden,met,traits,skill,samePortrait,rumor,persistent};
  })()`);
  for(const [key,value] of Object.entries(residents))assert(value,'resident '+key);
  console.log('browser residents OK',JSON.stringify(residents));
  const barter=await run(`(()=>{
   fresh(42099);s.hero.ready=true;s.p=s.places[0].p;enter();
   const person=current().folk[0];
   s.local=rooms(current()).find(room=>room.id===person.at).loc;
   s.gold=30;
   const id='berries',stock=npcGoods(0),resources=survival().resources;
   stock.visible[id]=1;
   const startingCount=resources[id],startingCoins=stock.coins;
   const buyPrice=npcTradePrice(person,id);
   const sellPrice=Math.max(1,Math.floor(npcTradePrice(person,id,false)*.6));
   const button=action=>[...modal.querySelectorAll('button')].find(node=>node.getAttribute('onclick')===action);
   npcInventory(0);
   button("npcBuy(0,'berries')").click();
   const bought=stock.visible[id]===0&&resources[id]===startingCount+1&&s.gold===30-buyPrice&&stock.coins===startingCoins+buyPrice;
   const gone=!button("npcBuy(0,'berries')");
   button("npcSell(0,'berries')").click();
   const sold=stock.visible[id]===1&&resources[id]===startingCount&&s.gold===30-buyPrice+sellPrice&&stock.coins===startingCoins+buyPrice-sellPrice;
   s=JSON.parse(JSON.stringify(s));
   const persisted=npcGoods(0).visible[id]===1&&npcGoods(0).coins===startingCoins+buyPrice-sellPrice;
   return {bought,gone,sold,persisted};
  })()`);
  for(const [key,value] of Object.entries(barter))assert(value,'NPC trade '+key);
  console.log('browser NPC trade OK');
  const companion=await run(`(()=>{
   fresh(42100);s.hero.ready=true;s.p=s.places[0].p;enter();s.gold=30;
   s.trek.team=true;delete s.trek.companion;const legacy=capacity()===36&&companionRole()==='porter';s.trek.team=false;
   const baseSight=sight();hireCompanion('scout');
   const hired=s.trek.team&&s.trek.companion.role==='scout'&&s.gold===23&&capacity()===26&&sight()===baseSight+1;
   kit().hunger=90;for(const steps of [8,16,24]){s.trek.steps=steps;companionReact()}
   const left=!s.trek.team&&s.trek.companion.trust===0&&capacity()===18;
   hireCompanion('scout');const returned=s.trek.team&&s.trek.companion.trust===3&&s.gold===16;
   releaseCompanion();hireCompanion('guard');const guard=s.trek.team&&capacity()===30&&s.trek.companion.role==='guard';
   const saved=JSON.parse(JSON.stringify(s));s=saved;
   const persistent=s.trek.companion.role==='guard'&&s.trek.team&&capacity()===30;
   s.local=null;s.trek.encounter={kind:'ambush',p:s.p,fight:{enemy:'wolf',round:1,hp:24,intent:'charge',status:'active',stunned:false,log:[]}};
   condition().hp=100;combatEnemyTurn();const guardDamage=100-condition().hp;
   return {legacy,hired,left,returned,guard,persistent,guardDamage:guardDamage===10};
  })()`);
  for(const [key,value] of Object.entries(companion))assert(value,'companion '+key);
  console.log('browser companion OK',JSON.stringify(companion));
  const combat=await run(`(()=>{
   fresh(42101);s.hero.ready=true;s.local=null;const kinds=[0,8,9,18].map(tile=>{const p=s.p;s.tile[p]=tile;const enemy=combatEnemyFor();s.tile[p]=0;return enemy});
   const k=survival();k.resources.spear=1;equipCraft('spear');s.trek.encounter={kind:'ambush',p:s.p};combatStart();
   const started=!!combatRecord()&&combatRecord().intent==='charge';
   const before=s.gold,ox=left(),wear=k.durability.spear??100;combatRecord().hp=1;
   combatStrike();const won=!combatRecord()&&s.gold===before+combatProfiles.bandit.reward&&k.durability.spear<wear;
   combatVictory();const once=s.gold===before+combatProfiles.bandit.reward;
   const turn=left()<ox&&left()>0;
   return {kinds:kinds.join(','),started,won,once,turn};
  })()`);
  assert(combat.kinds==='bandit,wolf,boar,marsh'&&combat.started&&combat.won&&combat.once&&combat.turn,'combat '+JSON.stringify(combat));
  console.log('browser combat OK',JSON.stringify(combat));
  const duel=await run(`(async()=>{
   fresh(42101);s.hero.ready=true;titleContinue();modal.close();
   const modes=[];
   for(const tile of [0,8,9,18]){
    s.tile[s.p]=tile;s.trek.encounter={kind:'ambush',p:s.p};combatStart();
    const f=combatRecord(),before=JSON.stringify(s);
    const canvas=document.querySelector('#duel-scene canvas');
    const ink=()=>canvas.getContext('2d').getImageData(730,200,600,400).data.some(v=>v>0);
    const drawn=ink();paintDuel('quick','enemy',.5,true);
    $('duel-toggle').click();const hidden=$('duel-scene').hidden;
    $('duel-toggle').click();
    modes.push(drawn&&hidden&&!$('duel-scene').hidden&&ink()&&before===JSON.stringify(s));
   }
   motionMode='smooth';syncMotionPreference();
   const f=combatRecord(),round=f.round;
   const quick=()=>document.querySelector('[data-combat-command=quick]');
   quick().click();quick().click();
   const step=f.round===round+1&&!!combatPresentation;
   const saved=JSON.parse(localStorage.getItem(storage));
   const committed=saved?.trek?.encounter?.fight?.round===f.round;
   await new Promise(resolve=>setTimeout(resolve,750));
   const finished=f.round===round+1&&$('combat-receipt').dataset.phase==='result';
   finishCombatPresentation();motionMode='reduced';syncMotionPreference();quick().click();
   const reduced=!duelFrame&&$('combat-receipt').dataset.phase==='result';
   finishCombatPresentation();combatRecord().hp=1;quick().click();
   const cleared=!$('duel-scene')&&!$('duel-toggle');
   finishCombatPresentation();motionMode='smooth';syncMotionPreference();
   return {drawn:modes.every(Boolean),step,committed,finished,reduced,cleared};
  })()`);
  for(const [key,value] of Object.entries(duel))assert(value,'duel '+key);
  console.log('browser duel OK',JSON.stringify(duel));
  const settlement=await run(`(()=>{
   fresh(42102);s.hero.ready=true;s.local=null;const home=s.p,k=survival();
   campSites()[home]={buildings:{hearth:true,shelter:true,storage:true,bench:true},foundedDay:s.day};
   Object.assign(k.resources,{branch:40,stone:25,rope:10,fiber:10});condition().stamina=100;s.gold=30;k.food=10;
   establishSettlement();const site=campSite(),hall=!!site.hall;
   recruitSettler();const resident=site.residents===1;
   buildSettlementUpgrade('stall');const stall=site.upgrades.stall===1;
   site.stock.branch=2;const before=s.caravans.length;dispatchVillageShipment();
   const shipped=s.caravans.length===before+1&&site.stock.branch===0;
   site.foodStock=20;const last=site.lastProduction;s.p=s.cities[0].p;s.day+=1;settlementsDaily();
   const away=site.lastProduction===last+1&&site.report?.day===s.day;
   s.p=home;const restored=campSite()===site;
   condition().stamina=100;const safety=site.safety;patrolSettlement();const defended=site.safety===Math.min(100,safety+12);
   const saved=JSON.parse(JSON.stringify(s));s=saved;
   const persistent=campSite().hall&&campSite().upgrades.stall&&campSite().lastProduction===last+1;
   return {hall,resident,stall,shipped,away,restored,defended,persistent};
  })()`);
  for(const [key,value] of Object.entries(settlement))assert(value,'settlement '+key);
  console.log('browser settlement OK',JSON.stringify(settlement));
  const duo=await run(`(()=>{
   localStorage.clear();fresh(42103);startPairDraft('coop');
   $('who').value='Ада';begin();const first=s.duo?.setup&&s.duo.turn===1;
   $('who').value='Бор';begin();const created=first&&!s.duo.setup&&s.duo.turn===0&&s.hero.name==='Ада'&&s.duo.other.hero.name==='Бор';
   if(!modal.open||!$('take-turn')||!$('title-screen').hidden)throw Error('Missing first player screen');
   takeTurn();s.bag[0]=2;s.gold=5;s.trek.points=1;manage(0,true);
   const beforeGift={bag:s.bag[0],otherBag:s.duo.other.bag[0],gold:s.gold,otherGold:s.duo.other.gold,p:s.p,otherP:s.duo.other.p};
   gift(0);gift(-1);const afterGift={bag:s.bag[0],otherBag:s.duo.other.bag[0],gold:s.gold,otherGold:s.duo.other.gold};
   const transfer=s.bag[0]===beforeGift.bag-1&&s.duo.other.bag[0]===beforeGift.otherBag+1&&s.gold===4&&s.duo.other.gold===beforeGift.otherGold+1;
   pass();takeTurn();const second=s.duo.turn===1&&s.hero.name==='Бор'&&s.bag[0]===beforeGift.otherBag+1&&s.trek.skills[0]===0;
   s.trek.points=1;manage(1,true);pass();takeTurn();const returned=s.duo.turn===0&&s.hero.name==='Ада'&&s.trek.skills[0]===1&&s.duo.other.trek.skills[1]===1;
   const time=s.time;pass();takeTurn();pass();takeTurn();const world=s.time===time+32&&s.duo.turn===0;
   flushSave();const saved=JSON.parse(localStorage.getItem(storage));const valid=validSaveForLoad(saved)&&saved.duo.turn===0;
   return {created,transfer,second,returned,world,valid,firstName:s.hero.name,secondName:s.duo.other.hero.name,beforeGift,afterGift,time,timeAfter:s.time};
  })()`);
  for(const key of ['created','transfer','second','returned','world','valid'])assert(duo[key],'duo '+key+' '+JSON.stringify(duo));
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof pass')==='function')break;await new Promise(r=>setTimeout(r,50))}
  const duoReload=await run(`(()=>({turn:s.duo.turn,first:s.hero.name,second:s.duo.other.hero.name,firstSkill:s.trek.skills[0],secondSkill:s.duo.other.trek.skills[1]}))()`);
  assert.deepEqual(duoReload,{turn:0,first:'Ада',second:'Бор',firstSkill:1,secondSkill:1});
  console.log('browser duo OK',JSON.stringify(duoReload));
  const audio=await run(`(async()=>{
   let gestures=0;const Native=window.AudioContext;window.AudioContext=class extends Native{constructor(){super();gestures++;this.resume=async()=>{}}};
   level=27;musicEnabled=false;trackName='';await music();
   const started=musicEnabled&&trackName==='menu'&&gestures===1;
   titleShow();syncMusicTheme();const menu=trackName==='menu';titleContinue();takeTurn();s.hero.ready=true;s.local=null;syncMusicTheme();const road=trackName==='local';
   s.local=10;syncMusicTheme();const town=trackName==='town';s.time=96;syncMusicTheme();const night=trackName==='night';
   s.local=null;s.trek.encounter={kind:'ambush',fight:{}};
   syncMusicTheme();const combat=trackName==='combat';
   delete s.trek.encounter;syncMusicTheme();const afterCombat=trackName==='night';
   volume(33);const loud=level===33;const cue=typeof gameCue==='function';
   await music();const muted=!musicEnabled&&loop===null;await music();const resumed=musicEnabled&&trackName===desiredMusicTheme();
   return {started,menu,road,town,night,combat,afterCombat,loud,cue,muted,resumed};
  })()`);
  for(const [key,value] of Object.entries(audio))assert(value,'audio '+key+' '+JSON.stringify(audio));
  console.log('browser audio OK',JSON.stringify(audio));
  const endings=await run(`(()=>{
   const results=[];
   for(const fate of ['home','crown']){
    fresh(fate==='home'?42104:42105);s.hero.ready=true;s.local=null;s.stage=0;s.bag[2]=1;
    const choose=action=>{
     const button=[...modal.querySelectorAll('button')].find(node=>node.getAttribute('onclick')===action);
     if(!button||button.disabled)throw Error('Missing story action '+action);
     button.click();
    };
    for(let i=0;i<3;i++){
     s.p=quest()[0];openSceneBuilding();
     if(i===2&&!modal.textContent.includes('Святилище'))throw Error('Sanctuary scene did not open');
     choose('investigate()');
     if(s.stage!==i+1)throw Error('Story clue did not advance');
    }
    s.p=quest()[0];s.bag[2]=1;openSceneBuilding();choose('resolveStory('+(fate==='home')+')');
    const saved=JSON.parse(JSON.stringify(s));results.push({fate,stage:s.stage,choice:s.end.includes(fate==='home'?'Имя передано страже':'Имя осталось в тайне'),history:s.history.at(-1)===s.end,persistent:validSaveForLoad(saved)&&saved.stage===4});
   }
   return results;
  })()`);
  assert(endings.length===2&&endings.every(x=>x.stage===4&&x.choice&&x.history&&x.persistent),'story endings '+JSON.stringify(endings));
  console.log('browser story endings OK',JSON.stringify(endings));
  const forest=await run(`(async()=>{
   fresh(42106);s.hero.ready=true;s.local=null;titleShow();titleContinue();$('title-screen').hidden=true;setMotionMode('smooth');
   const pos=s.p+1;s.tile[pos]=8;s.trek.memory[pos]=[1,8];s.seen=[pos];visible.add(pos);s.trek.marked.push(pos);full=false;cameraOriginReady=false;draw();
   let allowed=forestMotionAllowed();full=false;modal.close();$('title-screen').hidden=true;allowed=forestMotionAllowed();draw();
   const before=ctx.getImageData(0,0,board.width,board.height).data.slice();await new Promise(r=>setTimeout(r,160));
   const after=ctx.getImageData(0,0,board.width,board.height).data;let changed=0;for(let i=0;i<before.length;i+=4)if(before[i]!==after[i]||before[i+1]!==after[i+1]||before[i+2]!==after[i+2])changed++;
   setMotionMode('reduced');const reduced=!forestMotionAllowed();
   return {allowed,reduced,changed};
  })()`);
  assert(forest.allowed&&forest.reduced&&forest.changed>0,'forest '+JSON.stringify(forest));
  console.log('browser forest motion OK',JSON.stringify(forest));
  for(const [width,height,dpr] of [[844,390,1],[1280,800,1],[1920,1080,1.5]]){
   await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:dpr,mobile:false});
   const layout=await run(`(()=>{fresh(42107);s.hero.ready=true;s.local=null;titleShow();titleContinue();$('title-screen').hidden=true;setMotionMode('smooth');s.tile[s.p]=8;s.tile[s.p+1]=10;s.trek.memory[s.p]=[1,8];s.trek.memory[s.p+1]=[2,10];s.seen=[s.p,s.p+1];visible=new Set(s.seen);draw();const r=board.getBoundingClientRect(),ctx=board.getContext('2d'),before=[r.width,r.height,board.width,board.height].map(Math.round);full=true;draw();const fullRect=board.getBoundingClientRect();const fullscreenGeometry=fullRect.width>0&&fullRect.height>0;full=false;draw();s.p=s.p+1;draw();return {before,after:[Math.round(r.width),Math.round(r.height),board.width,board.height],dpr:devicePixelRatio,full:fullscreenGeometry,overflow:document.documentElement.scrollWidth>innerWidth};})()`);
   assert(layout.before[2]>=Math.round(layout.before[0]*dpr*.9)&&layout.before[3]>=Math.round(layout.before[1]*dpr*.9),`canvas density ${width}: `+JSON.stringify(layout));
   assert(!layout.overflow,`layout overflow ${width}: `+JSON.stringify(layout));
   console.log('browser layout OK',width,height,dpr,JSON.stringify(layout));
  }
  console.log('browser talent compatibility OK',JSON.stringify(result));
  for(const [width,height] of [[390,844],[844,390],[1920,1080]]){
  await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false});
  const contrast=await run(`(()=>{
   const channels=value=>(value.match(/[\\d.]+/g)||[]).map(Number);
   const rgb=value=>channels(value).slice(0,3);
   const luminance=color=>{const c=rgb(color).map(x=>{x/=255;return x<=.04045?x/12.92:((x+.055)/1.055)**2.4});return .2126*c[0]+.7152*c[1]+.0722*c[2]};
   const ratio=(a,b)=>{const x=luminance(a),y=luminance(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)};
   const composite=(fg,bg,alpha)=>{const a=rgb(fg),b=rgb(bg);return 'rgb('+a.map((v,i)=>Math.round(v*alpha+b[i]*(1-alpha))).join(', ')+')'};
   const sample=(name,node)=>{
    const fg=getComputedStyle(node).color;
    const layers=[];
    let alpha=1;
    for(let n=node;n&&n!==document.documentElement;n=n.parentElement){
     const style=getComputedStyle(n);
     alpha*=Number(style.opacity);
     const stops=style.backgroundImage.match(/rgba?\\([^)]*\\)/g);
     if(style.backgroundColor!=='rgba(0, 0, 0, 0)')layers.push([style.backgroundColor]);
     if(stops?.length)layers.splice(layers.length-(style.backgroundColor!=='rgba(0, 0, 0, 0)'?1:0),0,stops);
    }
    let backgrounds=['rgb(16, 20, 38)'];
    for(const layer of layers.reverse()){
     const stops=layer.flatMap((color,i)=>i===0?[color]:[composite(color,layer[i-1],.5),color]);
     backgrounds=[...new Set(backgrounds.flatMap(bg=>stops.map(color=>composite(color,bg,channels(color)[3]??1))))];
    }
    const values=backgrounds.map(bg=>({bg,ratio:ratio(composite(fg,bg,alpha*(channels(fg)[3]??1)),bg)}));
    const weakest=values.reduce((a,b)=>a.ratio<b.ratio?a:b);
    return {name,fg,bg:weakest.bg,alpha,ratio:+weakest.ratio.toFixed(2)};
   };
   fresh(42311);s.hero.ready=true;motionMode='reduced';syncMotionPreference();titleShow();const body=document.body;
   const rows=[sample('body',body)];
   titleContinue();s.p=s.places[0].p;enter();townOverview();
   const room=modal.querySelector('.town-building');
   rows.push(sample('modal body',modal),sample('modal heading',modal.querySelector('h2')),sample('town card',room),sample('town card title',room.querySelector('strong')));
   rows.push(sample('town card detail',room.querySelector('small')));
   rows.push(sample('vital label',document.querySelector('.vital-label')));
   const muted=document.createElement('small');muted.textContent='Secondary status copy';modal.append(muted);rows.push(sample('secondary text',muted));
   const disabled=document.createElement('button');disabled.disabled=true;disabled.textContent='Unavailable';modal.append(disabled);rows.push(sample('disabled button',disabled));
   s.local=rooms(current()).find(r=>r.id===0).loc;modal.close();arrive();
   const card=modal.querySelector('.market-card');
   rows.push(sample('market card',card),sample('market action',card.querySelector('button')));
   survival().resources.berries=1;inventoryGroup='all';inventorySelected='berries';inventory();
   rows.push(sample('item name',modal.querySelector('.bag-selected-head h3')),sample('item weight and price',modal.querySelector('.bag-selected-head p')));
   s.local=rooms(current()).find(r=>r.id===3).loc;arrive();
   rows.push(sample('archive action',modal.querySelector('.service-offer button')));
   lanternSchool();
   rows.push(sample('mentor',modal.querySelector('.teacher p')),sample('spell price',modal.querySelector('[data-lesson=spark] small')));
   challengePanel();
   rows.push(sample('road probability',$('next-road')),sample('rules help',$('rule-help')));
   perkBook();
   rows.push(sample('perk',modal.querySelector('.perk strong')),sample('perk gate',modal.querySelector('.perk small')));
   help();rows.push(sample('playing tip',modal.querySelector('.guide-lead')),sample('guide topic',modal.querySelector('.trail-guide summary')));
   retire();
   rows.push(sample('question',$('choice-text')),sample('cancel',$('choice-cancel')),sample('confirm',$('choice-accept')));
   $('choice-cancel').click();
   modal.close();s.local=null;s.trek.encounter={kind:'wayfarer',p:s.p};render();
   rows.push(sample('event text',document.querySelector('#mission section p')),sample('event action',document.querySelector('#mission section button')));
   return rows;
  })()`);
  assert(contrast.every(row=>row.ratio>=4.5),width+' contrast '+JSON.stringify(contrast));
  console.log('browser contrast sample',width,height,contrast.length,'labels, min',Math.min(...contrast.map(row=>row.ratio)));
  }
  const expedition=await run(`(async()=>{
   if(modal.open)modal.close();
   titleShow();
   startSoloJourney();
   $('title-actions').querySelector('button').click();
   $('title-actions').querySelectorAll('button')[1].click();
   $('title-actions').querySelector('button[onclick="titleHide()"]').click();
   const initial=s.p;
   const keys=['KeyQ','KeyE','KeyA','KeyD','KeyZ','KeyX'];
   const direction=hexDirs.findIndex(([dx,dy])=>{const p=hexStep(initial,dx,dy);return p>=0&&free(p)});
   if(direction<0)throw Error('Starting cell has no route');
   const next=hexStep(initial,...hexDirs[direction]);
   board.dispatchEvent(new KeyboardEvent('keydown',{code:keys[direction],bubbles:true,cancelable:true}));
   for(let i=0;i<80&&s.p===initial;i++)await new Promise(r=>setTimeout(r,25));
   if(s.p!==next||!s.hero.ready||!s.trek.steps)throw Error('Hero did not move');
   return [s.seed,s.p,s.hero.name,s.time,s.trek.steps];
  })()`);
  assert(expedition[4]>0);
  const savedTrade=await run(`(async()=>{
   const city=s.cities[0];
   const inhabitants=()=>s.npcs.map(({p,goal,load,done})=>[p,goal,load,done]);
   const beforeTurns=inhabitants();
   for(let i=0;i<4;i++)endTurn();
   if(JSON.stringify(inhabitants())===JSON.stringify(beforeTurns))throw Error('World turns did not advance any NPC');
   const road=path(s.p,city.p);
   if(s.p!==city.p&&!road.length)throw Error('No route to the first city');
   for(const step of road){
    if(s.trek.encounter)respond(false);
    if(!afford('move'))endTurn();
    march(step);
    for(let i=0;i<80&&anim;i++)await new Promise(r=>setTimeout(r,25));
    if(s.p!==step)throw Error('Expedition stopped before reaching the city');
   }
   enter();
   s.gold=50;city.stock[2]=1;
   visitTownBuilding(0);
   for(let i=0;i<120&&(route.length||anim);i++)await new Promise(r=>setTimeout(r,25));
   const cost=price(2),previous=s.bag[2];
   const buy=[...modal.querySelectorAll('.market-card button')].find(button=>button.getAttribute('onclick')==="expeditionTrade('buy',2)");
   if(!buy||buy.disabled)throw Error('Market must offer the available crystal');
   buy.click();
   if(s.gold!==50-cost||s.bag[2]!==previous+1||city.stock[2]!==0)throw Error('Market transaction did not update player and city');
   flushSave();
   return [s.seed,s.p,s.local,s.hero.name,s.time,s.trek.steps,s.gold,s.bag[2],city.stock[2],inhabitants()];
  })()`);
  const npcTurn=(preview=false) => run(`(()=>{
   const snapshot=${preview}?JSON.stringify(s):null;
   try {
    endTurn();
    return [s.day,s.time,s.r,s.npcs.map(({p,goal,load,done})=>[p,goal,load,done])];
   } finally {
    if(snapshot){s=JSON.parse(snapshot);render();flushSave()}
   }
  })()`);
  const expectedNextTurn=await npcTurn(true);
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof titleContinue')==='function')break;await new Promise(r=>setTimeout(r,50))}
  assert.deepEqual(await run('[s.seed,s.p,s.local,s.hero.name,s.time,s.trek.steps,s.gold,s.bag[2],s.cities[0].stock[2],s.npcs.map(({p,goal,load,done})=>[p,goal,load,done])]'),savedTrade);
  assert.deepEqual(await run("[level,Number(document.querySelector('input[oninput^=volume]').value),musicEnabled]"),[33,33,false]);
  assert.deepEqual(await npcTurn(),expectedNextTurn,'reloaded world advances the same NPC turn');
  const recoveredItem=await run(`(()=>{
   titleContinue();
   const resources=survival().resources;
   resources.stone=1;
   const before=groundHere().stone||0;
   inventoryGroup='all';inventorySelected='stone';inventory();
   const click=action=>{
    const button=[...modal.querySelectorAll('button')].find(node=>node.getAttribute('onclick')===action);
    if(!button||button.disabled)throw Error('Missing inventory action '+action);
    button.click();
   };
   click("dropCraft('stone')");
   if(resources.stone!==0||groundHere().stone!==before+1)throw Error('Drop must move one stone to the ground');
   click("takeGround('stone')");
   if(resources.stone!==1||groundHere().stone!==before)throw Error('Pickup must restore the stone without duplication');
   flushSave();
   return [s.p,s.local,resources.stone,before];
  })()`);
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof titleContinue')==='function')break;await new Promise(r=>setTimeout(r,50))}
  assert.deepEqual(await run('[s.p,s.local,survival().resources.stone,groundHere().stone||0]'),recoveredItem);
  console.log('browser new expedition and reload OK');
  await call('Emulation.setDeviceMetricsOverride',{width:1280,height:800,deviceScaleFactor:1,mobile:false});
  const hexTarget=()=>run(`(()=>{
   fresh(424242);s.hero.ready=true;titleContinue();draw();
   const next=near(s.p).find(p=>free(p));
   if(next===undefined)throw Error('No walkable neighbor for pointer test');
   board.scrollIntoView({block:'center'});
   const rect=board.getBoundingClientRect();
   const [x,y]=hexXY(next),scale=Math.min(rect.width/mapWidth,rect.height/mapHeight);
   return {next,x:rect.left+(rect.width-mapWidth*scale)/2+(x+16+cameraShiftX)*scale,
    y:rect.top+(rect.height-mapHeight*scale)/2+(y+16+cameraShiftY)*scale};
  })()`);
  const hexClick=await hexTarget();
  assert(await run(`document.elementFromPoint(${hexClick.x},${hexClick.y})===board`),'target hex must be visible and clickable');
  await call('Input.dispatchMouseEvent',{type:'mousePressed',x:hexClick.x,y:hexClick.y,button:'left',clickCount:1});
  await call('Input.dispatchMouseEvent',{type:'mouseReleased',x:hexClick.x,y:hexClick.y,button:'left',clickCount:1});
  for(let i=0;i<80;i++){if(await run('s.p')===hexClick.next)break;await new Promise(r=>setTimeout(r,25))}
  assert.equal(await run('s.p'),hexClick.next,'click on a visible hex moves the hero to that hex');
  await call('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:2,mobile:true});
  await call('Emulation.setTouchEmulationEnabled',{enabled:true,maxTouchPoints:1});
  const padKey=await run(`(()=>{
   fresh(424242);s.hero.ready=true;titleContinue();
   const r=$('pocket-walk').getBoundingClientRect();
   return {x:r.x+r.width/2,y:r.y+r.height/2};
  })()`);
  await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[padKey]});
  await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  await run('new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done(true))))');
  assert(await run("$('pocket-walk').getAttribute('aria-expanded')==='true'"));
  const tap=await run(`(()=>{
   const initial=s.p;
   const direction=hexDirs.findIndex(([dx,dy])=>{const p=hexStep(initial,dx,dy);return p>=0&&free(p)});
   if(direction<0)throw Error('No walkable neighbor for touch test');
   const button=$('step-pad').querySelectorAll('button')[direction];
   button.scrollIntoView({block:'center'});
   const bounds=button.getBoundingClientRect();
   return {x:bounds.x+bounds.width/2,y:bounds.y+bounds.height/2,next:hexStep(initial,...hexDirs[direction])};
  })()`);
  assert(await run(`document.elementFromPoint(${tap.x},${tap.y})?.closest('#step-pad button')!==null`));
  await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:tap.x,y:tap.y}]});
  await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  for(let i=0;i<80;i++){if(await run('s.p')===tap.next)break;await new Promise(r=>setTimeout(r,25))}
  assert.equal(await run('s.p'),tap.next,'mobile touch moves the hero to the selected neighbor');
  const hexTap=await hexTarget();
  assert(await run(`document.elementFromPoint(${hexTap.x},${hexTap.y})===board`),'target hex must be reachable by touch');
  await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:hexTap.x,y:hexTap.y}]});
  await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  for(let i=0;i<80;i++){if(await run('s.p')===hexTap.next)break;await new Promise(r=>setTimeout(r,25))}
  assert.equal(await run('s.p'),hexTap.next,'touch on a visible hex moves the hero to that hex');
  console.log('browser mobile movement OK');
  const fullscreenFallback=await run(`(async()=>{
   titleShow();
   const root=document.documentElement;
   const request=root.requestFullscreen;
   try {
    root.requestFullscreen=()=>Promise.reject(new DOMException('Denied by browser','NotAllowedError'));
    await toggleGameFullscreen();
    const status=$('title-display-status');
    return !status.hidden&&status.textContent.includes('F11')&&!document.fullscreenElement;
   } finally {root.requestFullscreen=request}
  })()`);
  assert(fullscreenFallback,'fullscreen denial is reported in the menu');
  await run("titleContinue();inventory();modal.close()");
  const domNodes=async()=>{
   await call('HeapProfiler.collectGarbage');
   const response=await call('Memory.getDOMCounters');
   assert(Number.isInteger(response.result?.nodes),'Chrome must return DOM counters');
   return response.result.nodes;
  };
  const beforePanels=await domNodes();
  await run("for(let i=0;i<60;i++){inventory();modal.close()}");
  const afterPanels=await domNodes();
  assert(afterPanels<=beforePanels+25,'Repeated inventory openings retain DOM nodes: '+JSON.stringify({beforePanels,afterPanels}));
  console.log('browser inventory DOM retention',beforePanels,afterPanels);
  const month=await run(`(()=>{
   fresh(424242);s.hero.ready=true;titleContinue();s.roadOdds=0;
   const initialDay=s.day;
   for(let i=0;i<120;i++)endTurn();
   flushSave();
   const saved=JSON.parse(localStorage.getItem(storage));
   return {days:s.day-initialDay,day:s.day,seed:s.seed,time:s.time,r:s.r,
    valid:validSaveForLoad(saved),npcs:s.npcs.map(({p,goal,load,done})=>[p,goal,load,done])};
  })()`);
  assert.equal(month.days,30);
  assert(month.valid,'world remains valid after 30 days');
  const afterDays=await domNodes();
  assert(afterDays<=afterPanels+200,'World turns retain unexpected DOM nodes');
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof titleContinue')==='function')break;await new Promise(r=>setTimeout(r,50))}
  assert.deepEqual(await run('[s.day,s.seed,s.time,s.r,s.npcs.map(({p,goal,load,done})=>[p,goal,load,done])]'),[month.day,month.seed,month.time,month.r,month.npcs]);
  console.log('browser 30-day simulation OK',afterPanels,afterDays);
  if(relief){
   await require('./relief.cjs')({call,run});
   assert.deepEqual(externalRequests,[],'Standalone HTML tried to fetch a remote resource');
   console.log('Offline HTML OK, no HTTP(S) requests');
  }
  assert.deepEqual(runtimeErrors,[],'Uncaught browser errors during the expedition scenarios');
  ws.close();
 }catch(error){console.error(error);process.exitCode=1}finally{chrome.kill()}
});
setTimeout(()=>{if(!done){console.error('Chrome did not start');process.exitCode=1;chrome.kill()}},15000).unref();

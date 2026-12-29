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
  ws.onmessage=e=>{const r=JSON.parse(e.data);if(r.id&&pending.has(r.id)){pending.get(r.id)(r);pending.delete(r.id)}};
  await new Promise(resolve=>ws.onopen=resolve);
  const call=(method,params={})=>new Promise(resolve=>{pending.set(++id,resolve);ws.send(JSON.stringify({id,method,params}))});
  const run=async expression=>{const r=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.result.exceptionDetails)throw Error(r.result.exceptionDetails.exception?.description||r.result.exceptionDetails.text);return r.result.result.value};
  await call('Page.navigate',{url:pathToFileURL(path.resolve(__dirname,'../index.html')).href});
  for(let i=0;i<80;i++){if(await run('typeof fresh')==='function')break;await new Promise(r=>setTimeout(r,50))}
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
    titleContinue();const continued=$('title-screen').hidden;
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
   let alerts=[];window.alert=message=>alerts.push(message);window.confirm=()=>false;
   const before=JSON.stringify(s);saveLibrary();
   const hasSlots=modal.querySelectorAll('.save-slot').length===3;
   writeCheckpoint();const checkpoint=readCheckpoint();
   const input=$('load');input.dataset.kind='save';
   const upload=async content=>{const transfer=new DataTransfer();transfer.items.add(new File([content],'journey.json',{type:'application/json'}));input.files=transfer.files;await input.onchange()};
   await upload('{');const invalidKept=JSON.stringify(s)===before&&alerts.length===1;
   await upload(JSON.stringify(checkpoint));const cancelled=JSON.stringify(s)===before;
   window.confirm=()=>true;
   s.gold+=7;loadCheckpoint();const restored=s.gold===checkpoint.gold;
   await upload(JSON.stringify(checkpoint));const imported=s.gold===checkpoint.gold;
   return {hasSlots,invalidKept,cancelled,restored,imported};
  })()`);
  for(const [key,value] of Object.entries(saves))assert(value,'save flow '+key);
  console.log('browser saves OK',JSON.stringify(saves));
  await call('Emulation.setDeviceMetricsOverride',{width:844,height:390,deviceScaleFactor:1,mobile:false});
  const town=await run(`(async()=>{
   fresh(42086);s.hero.ready=true;s.p=s.places[0].p;
   condition().stamina=100;enter();
   const overview=modal.querySelectorAll('.town-building').length;
   const faces=[1,2,3,4].map(id=>townBuildingArtwork(current(),rooms(current()).find(r=>r.id===id)));
   const distinctFaces=new Set(faces).size===4;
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
   return {overview,passed,cost,returned,distinctFaces,visibleMap:board.parentElement.getBoundingClientRect().top<innerHeight};
  })()`);
  assert(town.overview>=3&&town.passed===town.overview-1&&town.cost>0&&town.returned&&town.distinctFaces&&town.visibleMap,'town navigation '+JSON.stringify(town));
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
   const cell=Array.from({length:875},(_,p)=>p).find(p=>!s.sites[p]&&baseWorldObjects(p).some(o=>o.id==='crate'));
   s.p=cell;const crate=getObject('crate');const item=Object.keys(crate.data.items)[0];
   const before=survival().resources[item]||0;
   openObject('crate');const closed=modal.querySelectorAll('.env-object-item').length===0;
   objectTake(item);const locked=(survival().resources[item]||0)===before;
   inspectObject('crate');const opened=crate.data.inspected&&modal.querySelectorAll('.env-object-item').length>0;
   objectTake(item);const taken=(survival().resources[item]||0)===before+1;
   const remaining=crate.data.items[item];const snapshot=JSON.parse(JSON.stringify(s));s=snapshot;
   const persistent=getObject('crate').data.items[item]===remaining;
   return {closed,locked,opened,taken,persistent};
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
   const home=s.p;foundCampSite();buildCampStructure('hearth');buildCampStructure('shelter');
   const built=campStructureBuilt('hearth')&&campStructureBuilt('shelter');
   lightFieldFire();const lit=fieldFireLit()&&k.resources.wood===0;
   boilFieldWater();const boiled=k.dirtyWater===0&&k.water===3;
   const saved=JSON.parse(JSON.stringify(s));s.p=near(home).find(p=>free(p))??home;s.p=home;
   const returned=campStructureBuilt('shelter')&&fieldFireLit();s=saved;
   return {built,lit,boiled,returned,persistent:campStructureBuilt('hearth')&&campStructureBuilt('shelter')};
  })()`);
  for(const [key,value] of Object.entries(camp))assert(value,'camp '+key);
  console.log('browser camp OK',JSON.stringify(camp));
  console.log('browser talent compatibility OK',JSON.stringify(result));ws.close();
 }catch(error){console.error(error);process.exitCode=1}finally{chrome.kill()}
});
setTimeout(()=>{if(!done){console.error('Chrome did not start');process.exitCode=1;chrome.kill()}},15000).unref();

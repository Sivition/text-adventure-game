// Offline integration. Run node tests/browser-talents.cjs --systems
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),os=require('node:os');
module.exports=async({call,run})=>{
 const folder=fs.mkdtempSync(path.join(os.tmpdir(),'ogni-systems-'));
 console.log('Systems',folder);
 const frame=()=>run('new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done(true))))');
 const view=async(width,height)=>{
  await call('Emulation.setDeviceMetricsOverride',{width,height,mobile:width<900,deviceScaleFactor:1});
  await run('document.fonts.ready.then(()=>true)');await frame();
 };
 const shot=async(name)=>{
  await frame();
  await run("Promise.all((modal.open?modal:document.body).getAnimations().filter(a=>a.effect.getTiming().iterations===1).map(a=>a.finished.catch(()=>{}))).then(()=>true)");
  const metrics=await run(`(()=>{const e=$('choice-sheet').open?$('choice-sheet'):modal.open?modal:document.documentElement;return [e.scrollWidth-e.clientWidth,document.documentElement.scrollWidth-innerWidth,e.contains(document.activeElement)]})()`);
  assert(metrics[0]<=2&&metrics[1]<=2&&metrics[2],name+' layout '+metrics);
  const img=await call('Page.captureScreenshot',{format:'png'});
  fs.writeFileSync(path.join(folder,name+'.png'),Buffer.from(img.result.data,'base64'));
 };
 const click=async selector=>{
  const q=JSON.stringify(selector);
  await run("document.querySelector("+q+")?.scrollIntoView({block:'center',behavior:'instant'});0");
  await frame();
  const pt=await run(`(()=>{const e=document.querySelector(${q});if(!e||e.disabled)throw Error('Missing button '+${q});const r=e.getBoundingClientRect(),x=r.left+r.width/2,y=r.top+r.height/2;if(!e.contains(document.elementFromPoint(x,y)))throw Error('Obstructed '+${q}+' '+x+','+y);return {x,y}})()`);
  for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,button:'left',clickCount:1,...pt});
  await frame();
 };
 const check=async (label,fn)=>{const result=await run('('+fn.toString()+')()');for(const [k,v] of Object.entries(result))assert.equal(v,true,label+' '+k+' '+JSON.stringify(result));console.log(label,'OK',Object.keys(result).length)};
 const start="modal.close();fresh(42086);s.hero.ready=true;s.hero.name='Мирон';titleShow();titleContinue();modal.close();full=false;render();window.scrollTo(0,0)";
 if(process.argv.includes('--mirror')){
  await view(1200,820);
  await run(start+";s.hero.gender='male';s.hero.age=24;s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===3).loc;render();lanternSchool();0");
  assert(await run("modal.textContent.includes('протираешь')&&modal.querySelectorAll('.veya-choices button').length===4"));
  await shot('mirror');
  await click('.veya-choices button');
  assert(await run("s.trek.veya.reply==='laugh'&&!!modal.querySelector('.veya.rendezvous')"));
  await view(360,780);await shot('smile');
  await click('[data-lesson=spark]');
  await click('#panel .lesson-body button:nth-of-type(2)');
  assert(await run("!!s.trek.magic"));
  await check('Mirror boundaries',()=>{
   const before=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(before);
   s=before;cast();s.day++;lanternSchool();
   const next=modal.querySelectorAll('.veya-choices button').length===2;
   lanternSchool('','leave');const friends=s.trek.veya.reply==='friends';
   lanternSchool('','stay');const respected=s.trek.veya.reply==='friends';
   delete s.trek.veya;s.trek.hideRomance=true;lanternSchool('','wit');
   const off=!s.trek.veya&&!modal.querySelector('.veya-choices');
   s.trek.hideRomance=false;s.hero.age=17;lanternSchool('','wit');
   return {valid,next,friends,respected,off,minor:!s.trek.veya&&!modal.querySelector('.veya-choices')};
  });
  await run("s.hero.age=24;s.trek.veya={reply:'view',day:s.day};s.day++;lanternSchool();0");
  await shot('return');
  await click('.veya-choices button');
  assert(await run("s.trek.veya.reply==='warm'&&!!modal.querySelector('.veya.rendezvous')"));
  return require('./portraits.cjs')({call,run,click,check,view,shot,start,frame});
 }
 if(process.argv.includes('--speed'))return require('./speed.cjs')({run,view,start,frame});
 if(process.argv.includes('--leaves'))return require('./leaves.cjs')({run,click,check,view,shot,start,frame});
 if(process.argv.includes('--conversations'))return require('./conversations.cjs')({call,run,click,check,view,shot,start,frame});
 if(process.argv.includes('--campaign'))return require('./campaign.cjs')({call,run,click,check,view,shot,start,frame});
 if(process.argv.includes('--waystation'))return require('./waystation.cjs')({call,run,click,check,view,shot,start,frame});
 if(process.argv.includes('--relationship'))return require('./romance.cjs')({call,run,click,check,view,shot,start,frame});
 // A fresh file:// profile, no injected game state, travel helpers or manual save.
 const waitFor=async expression=>{
  for(let i=0;i<120;i++){
   try{if(await run(expression))return}catch{}
   await new Promise(resolve=>setTimeout(resolve,35));
  }
  throw Error('Timed out: '+expression+' · '+await run("JSON.stringify([s.p,s.local,s.time,modal.open,modal.querySelector('h2')?.textContent,$('field-guide-action')?.textContent])"));
 };
 await view(390,844);
 assert(await run("!s.hero.ready&&!s.duo&&!$('title-screen').hidden&&!localStorage.getItem(storage)"));
 for(const action of ['titleContinue()','storyVoice()','storyIdentity(false)'])await click('#title-actions [onclick="'+action+'"]');
 await click('#who');await call('Input.insertText',{text:'Лада'});
 await click('#pair-next');
 assert(await run("s.hero.ready&&s.hero.name==='Лада'&&document.activeElement.matches('#title-actions button')"));
 await click('#title-actions [onclick="titleHide()"]');
 await click('.world-menu:last-of-type summary');
 await click('.menu-portal [onclick="help()"]');
 assert(await run("modal.textContent.includes('Первый город')"));
 await click('.trail-guide details:nth-of-type(3) summary');
 await shot('first-help');
 await click('.guide-links [onclick="grimoire()"]');
 await click('.lore-links [onclick="archiveTrail()"]');
 assert(await run("!modal.open&&s.navTarget===s.cities[0].p&&s.p!==s.navTarget"));
 const dest=await run("(()=>{const [x,y]=hexXY(s.navTarget),r=board.getBoundingClientRect(),k=Math.min(r.width/mapWidth,r.height/mapHeight);return {x:r.left+r.width/2+(x+16-mapWidth/2+cameraShiftX)*k,y:r.top+r.height/2+(y+16-mapHeight/2+cameraShiftY)*k}})()");
 for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,button:'left',clickCount:1,...dest});
 await waitFor("!anim&&s.p===s.cities[0].p&&s.trek.steps===1");
 await click('#field-guide-action');
 const stamina=await run("condition().stamina"), distance=await run("hexDist(s.local,rooms(current()).find(r=>r.id===3).loc,13)");
 await click('.town-building[onclick="visitTownBuilding(3)"]');
 await waitFor("!anim&&!route.length&&atArchive()&&modal.open");
 assert.equal(await run("condition().stamina"),stamina-distance);
 await shot('first-archive');
 await click('#panel [onclick$="lanternSchool()"]');await click('[data-lesson=spark]');
 const before=await run('[s.gold,s.time]');
 await click('.lesson-body button:first-of-type');
 assert.deepEqual(await run('[s.gold,s.time]'),before);
 await click('.lesson-body button:nth-of-type(2)');
 assert.deepEqual(await run('[s.gold,s.time]'),[before[0],before[1]+4]);
 await click('.lore-links [onclick="grimoire()"]');
 assert(await run("modal.querySelector('[data-weave=spark]').disabled&&s.trek.magic.known.spark===0"));
 await shot('first-grimoire');
 await waitFor("JSON.parse(localStorage.getItem(storage))?.trek.magic?.known?.spark===0");
 await run('window.previousTrip=true');await call('Page.reload',{ignoreCache:true});
 await waitFor("typeof titleContinue==='function'&&!window.previousTrip&&s.hero.ready");
 await click('#title-actions [onclick="titleContinue()"]');
 assert(await run("atArchive()&&s.hero.name==='Лада'&&s.trek.magic.known.spark===0&&!modal.open"));
 console.log('First lesson from the title, on foot, answer retry, autosave and reload OK');
 await view(320,568);
 await run("motionMode='reduced';syncMotionPreference();"+start+";titleShow();0");
 await click('#title-actions [onclick="settings()"]');
 await click('#panel [onclick="challengePanel()"]');
 await click('[data-profile=trial]');
 await click('[data-limit="4"]');
 await run("for(const [id,n] of [['roadOdds',60],['chance',0]]){const el=$(id);el.value=n;el.dispatchEvent(new Event('input'))}modal.scrollTop=0;modal.querySelector('[data-profile=trial]').focus();0");
 await shot('rules-small');
 await view(1200,820);
 await shot('rules');
 await check('Rules and legacy saves',()=>{
  const changed=s.difficulty==='trial'&&s.roadLimit===4&&s.roadOdds===60&&!s.chance&&$('next-road').textContent==='6,0%'&&$('next-scan').textContent==='18,0%';
  const seed=s.r;syncRules();const stable=s.r===seed;
  flushSave();const copy=JSON.parse(localStorage.getItem(storage));
  const saved=validSaveForLoad(copy)&&copy.difficulty==='trial'&&copy.roadLimit===4&&copy.chance===0&&copy.roadOdds===60;
  const rejects=[{roadOdds:151},{roadLimit:3},{difficulty:'god'},{chance:-1},{trek:{...copy.trek,quietRolls:16}}].every(o=>!validSaveForLoad({...copy,...o}));
  delete copy.difficulty;delete copy.roadOdds;delete copy.roadLimit;
  const legacy=validSaveForLoad(copy);s=copy;cast();const previous=journeyRules().effort===4&&roadForecast('step').base===5&&roadForecast('step').limit===1;
  return {changed,stable,saved,rejects,legacy,previous};
 });
 await run(start+';challengePanel();changeRules("reset");0');
 await check('Difficulty cost, enemy and forecasts',()=>{
  const rows=[];
  for(const key of ['story','journey','trial']){
   changeRules('difficulty',key);const t=s.trek,v=condition(),k=kit();
   v.hp=v.stamina=100;t.wound=0;t.tired=0;k.thirst=k.hunger=0;stepVitals(t);const cost=100-v.stamina;
   k.thirst=0;need(s);
   t.encounter={p:s.p,kind:'ambush'};combatStart();const foe=combatProfiles[combatRecord().enemy].damage;
   combatEnemyTurn();const damage=100-v.hp-foe;
   delete t.encounter;rows.push([cost,k.hunger,k.thirst,damage]);
  }
  changeRules('reset');const t=s.trek,original=rand;
  changeRules('roadOdds',0);let calls=0;rand=()=>{calls++;return 0};encounter('scan');const off=!calls&&!t.encounter;
  changeRules('roadOdds',45);t.steps=4;const forecast=roadForecast('step',true);t.steps++;
  rand=()=>forecast.odds;encounter('step');const edge=!t.encounter&&t.quietRolls===1&&roadForecast('step').odds===48;
  rand=()=>47;encounter('step');const hit=!!t.encounter&&t.quietRolls===0;delete t.encounter;
  const cool=!roadForecast('scan').odds;t.steps+=3;rand=()=>0;encounter('scan');delete t.encounter;
  const daily=t.roadDayCount===2&&!roadForecast('step').odds;s.day++;const dawn=roadForecast('step').odds>0;
  t.steps=999;t.quietRolls=15;changeRules('roadOdds',150);
  const cap=roadForecast('scan').odds===630;
  rand=original;return {profiles:JSON.stringify(rows)==='[[3,5,8,1],[4,8,13,3],[5,11,18,5]]',off,edge,hit,cool,daily,dawn,cap};
 });
 await run(start+';0');
 await check('Road choices',()=>{
  const t=s.trek,k=kit(),event=kind=>{t.encounter={p:s.p,kind}};
  k.water=0;event('watch');respond(true);const blocked=!!t.encounter;
  const rep=s.rep;k.water=1;respond(true);respond(true);const once=s.rep===rep+1&&!k.water&&!t.encounter;
  const gold=s.gold;event('baker');k.hunger=28;respond(true);const bread=s.gold===gold-1&&k.hunger===3;
  const ore=s.bag[1];event('mason');respond(true);const rock=s.bag[1]===ore+2;
  s.bag[0]=1;event('lantern');respond(true);const wood=!s.bag[0]&&s.gold===gold+2;
  event('ambush');combatStart();respond(false);const noBypass=!!combatRecord();
  return {blocked,once,bread,rock,wood,noBypass};
 });
 for(const mode of ['coop','race']){
  await run(start+";challengePanel();changeRules('difficulty','story');changeRules('roadLimit',4);changeRules('roadOdds',70);startPairDraft('"+mode+"');0");
  await check('Personal counters '+mode,()=>{
   const r=rand;rand=()=>0;for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}
   const inherited=s.difficulty==='story'&&s.roadLimit===4&&s.roadOdds===70;
   encounter('scan');const first=s.trek.roadDayCount===1;respond(false);swap();
   const clean=roadForecast('scan').odds===210;encounter('scan');respond(false);swap();rand=r;
   const saved=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(saved)&&saved.trek.roadDayCount===1&&saved.duo.other.trek.roadDayCount===1;
   saved.duo.other.trek.roadDayCount=7;return {inherited,first,clean,valid,reject:!validSaveForLoad(saved)};
  });
 }
 await run(start+";challengePanel();changeRules('reset');modal.close();0");
 console.log('Offline rules and events OK');
 await view(1200,820);
 await run(start+";s.trek.steps=6;render();0");
 await click('#vista .trail-face');await click('.hero-tabs [onclick="selectHeroCard(2)"]');
 await click('.hero-sheet [onclick="perkBook()"]');
 await shot('perks');
 await click('[data-perk=pack]');
 await click('#panel [onclick^="learnPerk"]');
 await check('Level purchase, reload and validation',()=>{
  const t=s.trek,a=heroProgress();
  const paid=t.perks[0]==='pack'&&capacity()===22&&a.level===2&&a.xp===12&&a.free===0;
  learnPerk('pack');learnPerk('quick');learnPerk('owl');learnPerk('__proto__');perkBook();render();
  const blocked=t.perks.length===1&&heroProgress().free===0&&heroProgress().xp===12;
  flushSave();let copy=JSON.parse(localStorage.getItem(storage));
  const saved=validSaveForLoad(copy)&&copy.trek.perks[0]==='pack';
  const corrupt=[['pack','pack'],['pack','quick'],['heavy'],[0],'pack',['__proto__']].every(perks=>!validSaveForLoad({...copy,trek:{...copy.trek,perks}}));
  delete copy.trek.perks;const migrated=validSaveForLoad(copy)&&heroProgress(copy).free===1&&heroProgress(copy).level===2;
  t.steps=225;const max=heroProgress().level===12&&heroProgress().free===10;
  return {paid,blocked,saved,corrupt,migrated,max};
 });
 await view(320,568);
 await run('perkBook(2);0');await shot('perks-small');
 await view(568,320);await shot('perks-short');
 await view(1100,760);
 await run(start+';0');
 await check('Trail, food and craft perks',()=>{
  const t=s.trek,k=survival();s.time=96;t.steps=100;t.perks=[];
  const base={risk:risk(),sight:sight(),sleep:forecast(false,false),radius:radius(true),yield:gatherPlan('branch').qty};
  const recipe=craftRecipes.find(x=>x.id==='rope');const research=craftResearchChance(recipe,k);
  t.perks=['balance','owl','pace','ration','shelter','flask','study','glean','trail'];
  const trail=base.risk-risk()===3&&sight()-base.sight===1&&radius(true)-base.radius===2;
  const camp=forecast(false,false)-base.sleep===3&&mealValue()===60;
  const effort=journeyRules().effort===3&&journeyRules().thirst===11;
  const craft=gatherPlan('branch').qty-base.yield===1&&craftResearchChance(recipe,k)-research===8;
  const v=condition();v.hp=60;t.perks=['heal'];s.tile[s.p]=15;s.gold=20;k.hunger=0;
  sleepNow(false,true);const heal=v.hp===70;
  return {trail,camp,effort,craft,heal};
 });
 await run(start+';0');
 await check('Battle perks',()=>{
  s.trek.steps=130;const plain=combatRetreatChance();
  s.trek.perks=['quick','heavy','block','evade','prize'];
  const damage=combatStrikeDamage(false,'')===10&&combatStrikeDamage(true,'')===17;
  const defense=guardBlock()===13&&combatRetreatChance()===plain+12;
  s.trek.encounter={p:s.p,kind:'ambush'};combatStart();
  const gold=s.gold,reward=combatProfiles[combatRecord().enemy].reward,before=heroProgress().xp;
  combatRecord().hp=1;combatStrike();combatVictory();
  return {damage,defense,prize:s.gold===gold+reward+2&&heroProgress().xp===before+10&&s.trek.victories===1};
 });
 for(const mode of ['coop','race']){
  await run(start+";startPairDraft('"+mode+"');0");
  await check('Level swap '+mode,()=>{
   for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}
   s.trek.steps=6;learnPerk('pack');modal.close();swap();
   const clean=heroProgress().level===1&&capacity()===18&&!hasPerk('pack');
   s.trek.steps=7;learnPerk('quick');modal.close();swap();
   const copy=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(copy);
   copy.duo.other.trek.perks.push('quick');
   return {clean,valid,reject:!validSaveForLoad(copy),restored:capacity()===22&&!hasPerk('quick')&&heroProgress().xp===12};
  });
 }
 console.log('All 16 perk effects OK');
 const archive=start+";s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===3).loc;render();arrive();";
 await view(1200,820);
 await run(archive+"s.gold=0;s.hero.expertise=[];0");
 await click('#panel [onclick*="lanternSchool()"]');await shot('school');
 await click('[data-lesson=spark]');await shot('lesson');
 await click('#panel .lesson-body button');
 assert(await run("!s.trek.magic&&!s.time&&!s.gold&&modal.textContent.includes('Крепкий камень')"));
 await click('#panel .lesson-body button:nth-of-type(2)');
 assert(await run("s.trek.magic.mana===manaLimit()&&s.time===4&&!s.gold&&s.trek.magic.known.spark===0"));
 await view(320,568);await shot('school-small');
 await click('#panel .lore-links .hot');await shot('tome-small');
 await view(568,320);await shot('tome-short');
 await view(1200,820);
 await run("lanternSchool();0");
 await check('Six lessons and mastery',()=>{
  const cost=s.time;answerLesson('spark',1);answerLesson('wind',1);
  const gates=s.time===cost&&!Object.hasOwn(s.trek.magic.known,'wind');
  s.gold=30;s.trek.steps=30;s.trek.socialTalents={charisma:1};
  const fee=lessonPrice('lantern');answerLesson('lantern',lessonFor('lantern').right);
  const discount=fee===1&&s.gold===29;
  for(const id of ['stitch','dew','hush','wind'])answerLesson(id,lessonFor(id).right);
  const m=s.trek.magic,learned=Object.keys(m.known).length===6&&validSaveForLoad(JSON.parse(JSON.stringify(s)));
  const before=s.time;weave('stitch');weave('spark');weave('wind');weave('lantern');const noSpend=before===s.time;
  modal.close();s.local=null;s.p=near(s.p).find(p=>free(p)&&!s.sites[p]);s.time=0;render();
  const v=condition();let heals=[];
  for(let i=0;i<4;i++){v.hp=50;m.mana=manaLimit();weave('stitch');heals.push(v.hp-50)}
  const raised=heals.join(',')==='16,16,16,24'&&m.known.stitch===3;
  v.stamina=20;m.mana=manaLimit();weave('wind');const wind=v.stamina===38;
  kit().water=5;weave('dew');const dew=kit().water===6&&!!spellBlock('dew');
  m.mana=manaLimit();s.time=30;const short=spellBlock('lantern')==='Нужен 1 ОХ';s.time=28;const seen=visible.size;weave('lantern');
  const light=visible.size>seen&&s.trek.look.lit&&!!spellBlock('lantern');
  m.mana=0;const now=s.time;weave('wind');const drained=!m.mana&&s.time===now;
  const copy=JSON.parse(JSON.stringify(s));
  const valid=validSaveForLoad(copy);const broken=[{mana:-1},{mana:100},{known:{wind:4}},{known:{other:0}},{known:{}}].every(o=>!validSaveForLoad({...copy,trek:{...copy.trek,magic:{...copy.trek.magic,...o}}}));
  s.tile[s.p]=15;s.gold=20;s.trek.wound=0;kit().hunger=0;sleepNow(false,true);const recovery=m.mana===3;
  return {gates,discount,learned,noSpend,raised,wind,dew,short,light,drained,valid,broken,recovery};
 });
 await run(start+";s.trek.steps=20;s.trek.magic={mana:7,known:{spark:0,hush:0,stitch:0}};s.trek.encounter={p:s.p,kind:'ambush'};s.tile[s.p]=0;combatStart();0");
 await shot('combat-magic');
 await click('[data-combat-command=rune-hush]');
 await check('Magic counter, finish and recovery',()=>{
  finishCombatPresentation();
  const f=combatRecord(),m=s.trek.magic,v=condition();
  const frozen=v.hp===100&&m.mana===3&&f.round===2&&f.hp===25;
  f.enemyGuard=6;weave('spark',true);const hit=f.hp===13&&m.mana===1&&f.round===3;
  const round=f.round;weave('spark',true);const empty=round===f.round;
  f.hp=1;const gold=s.gold;m.mana=4;weave('spark',true);weave('spark',true);
  const victory=!combatRecord()&&s.gold===gold+4&&s.trek.victories===1&&m.mana===2;
  s.time=31;s.trek.encounter={p:s.p,kind:'ambush'};combatStart();
  const button=!!document.querySelector('[data-combat-command=regroup]:enabled');
  endTurn();const continued=combatRecord().round===2&&s.time===32&&m.mana===3&&!canRegroup()&&validSaveForLoad(JSON.parse(JSON.stringify(s)));
  v.hp=40;weave('stitch',true);const heal=v.hp===56&&m.mana===0;
  return {frozen,hit,empty,victory,button,continued,heal};
 });
 for(const mode of ['coop','race']){
  await run(start+";startPairDraft('"+mode+"');0");
  await check('Personal magic '+mode,()=>{
   for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}
   s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===3).loc;answerLesson('spark',1);modal.close();
   s.trek.magic.mana=0;swap();const clean=!s.trek.magic;
   s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===3).loc;answerLesson('stitch',0);modal.close();
   s.trek.magic.mana=1;advanceWorld(32);
   const other=s.duo.other.trek.magic,pair=s.trek.magic.mana===2&&other.mana===1&&other.known.spark===0&&!('spark'in s.trek.magic.known);
   const copy=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(copy);copy.duo.other.trek.magic.known.spark=-1;
   return {clean,pair,valid,malformed:!validSaveForLoad(copy)};
  });
 }
 console.log('Magic and combat integration OK');
 const meet="s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===current().folk[0].at).loc;render();npcInventory(0);";
 await view(1200,820);
 await run(start+';'+meet+'0');
 await click('.resident-answers [onclick^="chat("]');await click('.resident-answers [onclick^="residentTale("]');
 await shot('resident');
 assert(await run("modal.querySelectorAll('[data-answer]:disabled').length===3"));
 await click('[data-answer=listen]');
 await check('A story over two days',()=>{
  const uid=current().folk[0].uid,story=firesideStory(current().folk[0]),mem=s.trek.tales[uid],before=s.time;
  answerTale(0,'listen');answerTale(0,'keep');
  const once=mem.pick==='listen'&&!mem.ending&&s.time===before&&s.time===8;
  const journal=taleJournal().includes(story.title)&&taleJournal().includes('завтра');
  modal.close();advanceWorld(128-s.time);render();flushSave();
  const copy=JSON.parse(localStorage.getItem(storage));
  const saved=validSaveForLoad(copy)&&copy.trek.tales[uid].pick==='listen';
  s=copy;cast();s.local=rooms(current()).find(r=>r.id===current().folk[0].at).loc;residentTale(0);
  const day=taleReady(current().folk[0])&&modal.textContent.includes(story.ending);
  const xp=heroProgress().xp,rep=s.rep;answerTale(0,'share');answerTale(0,'share');
  const final=s.rep===rep+1&&heroProgress().xp===xp+5&&current().events[0].includes(story.ending)&&taleJournal().includes('известно округу');
  return {once,journal,saved,day,final};
 });
 for(const key of ['insight','charm','scout']){
  await run(start+';'+meet+"chat(0,true);s.trek.tired=10;0");
  assert(await run("(()=>{const t=s.time;answerTale(0,'"+key+"');return t===s.time&&!s.trek.tales})()"));
  await run("s.trek.socialTalents={insight:1,charisma:1};s.trek.scoutedDistricts={[s.p]:true};residentTale(0);0");
  if(key==='insight'){await view(320,568);await shot('resident-small')}
  const before=await run('[s.gold,s.rep,s.trek.tired]');
  await click('[data-answer='+key+']');
  const after=await run('[s.gold,s.rep,s.trek.tired]');
  assert.deepEqual(after,before.map((x,i)=>x+(key==='insight'?[0,0,-5]:key==='charm'?[2,0,0]:[0,1,0])[i]));
  assert(await run("s.trek.tales[current().folk[0].uid].pick==='"+key+"'&&validSaveForLoad(JSON.parse(JSON.stringify(s)))"));
 }
 await view(1200,820);
 for(const mode of ['coop','race']){
  await run(start+";startPairDraft('"+mode+"');for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}"+meet+"chat(0,true);answerTale(0,'listen');modal.close();pass();takeTurn();"+meet+"0");
  await check('Private conversations '+mode,()=>{
   const n=current().folk[0],uid=n.uid;
   const independent=!spokeToday(n)&&!s.trek.tales&&s.duo.other.trek.tales[uid].pick==='listen';
   chat(0,true);s.trek.socialTalents={charisma:1};answerTale(0,'charm');modal.close();pass();takeTurn();
   const both=s.trek.tales[uid].pick==='listen'&&s.duo.other.trek.tales[uid].pick==='charm';
   const copy=JSON.parse(JSON.stringify(s)),valid=validSaveForLoad(copy);copy.duo.other.trek.tales[uid].pick='bogus';
   return {independent,both,valid,malformed:!validSaveForLoad(copy)};
  });
 }
 assert(await run('new Set(fireside.map(x=>x.job)).size===jobs.length&&new Set(fireside.map(x=>x.id)).size===fireside.length'));
 console.log('Resident branches, memory and journal OK');
 await require('./decisions.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./portraits.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./romance.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./conversations.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./campaign.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./waystation.cjs')({call,run,click,check,view,shot,start,frame});
 await require('./leaves.cjs')({run,click,check,view,shot,start,frame});
};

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
  const metrics=await run(`(()=>{const e=modal.open?modal:document.documentElement;return [e.scrollWidth-e.clientWidth,document.documentElement.scrollWidth-innerWidth,modal.open?modal.contains(document.activeElement):true]})()`);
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
 await click('.deck-open');await click('.action-tile[onclick="perkBook()"]');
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
};

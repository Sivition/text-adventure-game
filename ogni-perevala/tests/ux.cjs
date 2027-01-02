// Run node tests/browser-talents.cjs --ux. No network or player profile.
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
module.exports=async({call,run})=>{
 const folder=fs.mkdtempSync(path.join(os.tmpdir(),'ogni-ux-'));
 console.log('UX',folder);
 let width,height,touch;
 const frame=()=>run('new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(true))))');
 const viewport=async(w,h,dpr=1,mobile=w<900)=>{
  width=w;height=h;touch=mobile;
  await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:dpr,mobile});
  await call('Emulation.setTouchEmulationEnabled',{enabled:mobile});
  await run('document.fonts.ready.then(()=>true)');
  await frame();
 };
 const shot=async(name)=>{
  const y=await run('scrollY');
  const result=await call('Page.captureScreenshot',{format:'png',clip:{x:0,y,width,height,scale:Math.min(1,1110/width)}});
  fs.writeFileSync(path.join(folder,name+'.png'),Buffer.from(result.result.data,'base64'));
 };
 const key=async(code)=>{
  for(const type of ['keyDown','keyUp'])await call('Input.dispatchKeyEvent',{type,code,key:code,windowsVirtualKeyCode:{Escape:27,ArrowDown:40,Enter:13,Tab:9}[code]});
  await frame();
 };
 const press=async(selector)=>{
  const {x,y}=await run(`(()=>{
   const el=document.querySelector(${JSON.stringify(selector)});
   if(!el)throw Error('Missing '+${JSON.stringify(selector)});
   const r=el.getBoundingClientRect(),x=r.left+r.width/2,y=r.top+r.height/2;
   if(!el.contains(document.elementFromPoint(x,y)))throw Error(el.outerHTML.slice(0,120)+' is obstructed at '+[x,y]);
   return {x,y};
  })()`);
  await pointer(x,y);
 };
 const pointer=async(x,y)=>{
  if(touch){
   await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y}]});
   await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  }else{
   for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,x,y,button:'left',clickCount:1});
  }
  await frame();
 };
 const checkBoard=async()=>{
  const errors=await run(`(()=>{
   const errors=[];
   if(document.documentElement.scrollWidth>innerWidth)errors.push('horizontal overflow');
   const wide=journeyBoard();
   const action=wide?['#vista .trail-face','#vista .vista-open','#pace [onclick="scan()"]']:['#field-guide-action','.deck-open'];
   if(wide&&document.querySelector('.deck-open').offsetWidth)errors.push('duplicate commands');
   for(const k of ['#map',...action,'#turn-main','#stats button','.fantasy-header .buttons>button[onclick="inventory()"]']){
    const el=document.querySelector(k),r=el.getBoundingClientRect(),x=r.x+r.width/2,y=r.y+r.height/2;
    if([...action,'#turn-main'].includes(k)&&(r.width<44||r.height<44))errors.push(k+' below 44');
    if(r.top<0||r.bottom>innerHeight+1||r.left<0||r.right>innerWidth||r.height<(k==='#map'?118:30)||!el.contains(document.elementFromPoint(x,y)))errors.push(k+' '+[r.left,r.top,r.width,r.height]);
   }
   return errors;
  })()`);
  assert.deepEqual(errors,[],width+'x'+height+' primary controls '+errors);
 };
 const checkPanel=async(name)=>{
  const problems=await run(`(()=>{
   const r=modal.getBoundingClientRect(),el=document.activeElement,t=el.getBoundingClientRect();
   return [!modal.open,modal.scrollWidth>modal.clientWidth+2,!modal.contains(el),!t.width,t.top<r.top-1,t.bottom>r.bottom+1];
  })()`);
  assert(!problems.some(Boolean),name+' at '+width+' '+problems);
 };
 const start="modal.close();fresh(42086);s.hero.ready=true;s.hero.name='Мирон';titleShow();titleContinue();modal.close();full=false;render();window.scrollTo(0,0)";
 await run("motionMode='reduced';syncMotionPreference();"+start+";0");
 for(const [w,h,dpr] of [[320,568],[360,640],[390,844],[568,320],[667,375],[844,390],[768,1024],[1024,768],[1280,720],[1366,768],[1920,1080,1.5]]){
  await viewport(w,h,dpr);
  await checkBoard();
  await shot('road-'+w);
  if([320,568,768,1280].includes(w)){
   for(const panel of ['travelReport','fieldDeck','inventory','dossier','saveLibrary','environment','office','settings']){
    await run(panel+'();0');
    await frame();
    await checkPanel(panel);
    if(panel==='fieldDeck'){
     const cards=await run("[...modal.querySelectorAll('.action-tile')].map(n=>{const r=n.getBoundingClientRect();return [r.height>=44,r.top>=0,r.bottom<=innerHeight+1,!!n.querySelector('use')?.getBBox().width,n.scrollWidth<=n.clientWidth+1]})");
     assert(cards.length>=6&&cards.flat().every(Boolean),'Action layout '+width+' '+JSON.stringify(cards));
    }
    if(w===568||w===320)await shot(panel+w);
   }
   await run('modal.close();0');
   await frame();
  }
 }
 console.log('Road and dialogs OK');
 await viewport(390,844,2,true);
 await run("kit().thirst=80;render();0");
 await press('#vitals .vital:last-child');
 assert(await run("document.getElementById('condition-help')?.textContent.includes('Попейте')"));
 await new Promise(resolve=>setTimeout(resolve,820));
 assert(await run("document.getElementById('condition-help')?.textContent.includes('ручья')"));
 await run("kit().thirst=0;render();0");
 assert(await run("(()=>{const old=s.hero.expertise;s.hero.expertise=[];survival().lifeSkills['Ремесло']=0;const blocked=!!encounterBlock('cart');s.hero.expertise=old;return blocked})()"));
 const goldBefore=await run("survival().lifeSkills['Ремесло']=1;s.trek.encounter={p:s.p,kind:'cart'};render();s.gold");
 await press('#field-guide-action');
 await checkPanel('road decision');
 await press('#panel .road-choice .hot');
 assert(await run("!s.trek.encounter&&!modal.open&&s.gold==="+(goldBefore+4)));
 await press('.deck-open');
 await checkPanel('touch actions');
 await press('#panel header button');
 assert(await run('!modal.open'));
 await press('#stats button');
 assert(await run("!!modal.querySelector('.travel-report')"));
 await key('Escape');
 assert(await run('!modal.open'));
 await viewport(1280,720);
 const initial=await run("document.querySelector('.world-menu summary').focus();s.p");
 await key('ArrowDown');await key('ArrowDown');
 assert(await run("!!document.activeElement.closest('.menu-portal')&&s.p==="+initial));
 await key('Escape');
 assert(await run("document.activeElement.matches('.world-menu summary')&&!document.querySelector('.world-menu[open]')"));
 await press('#vista .trail-face');await key('Escape');
 assert(await run("document.activeElement.matches('#vista .trail-face')"));
 console.log('Touch and keyboard focus OK');
 // Start both modes through the title screen, use the actual tap and click targets.
 const reveal=async(selector)=>{
  await run("document.querySelector("+JSON.stringify(selector)+")?.scrollIntoView({block:'center',behavior:'instant'});0");
  await frame();
  await press(selector);
 };
 const step=async()=>{
  const move=await run(`(()=>{
   s.roadOdds=0;
   const dest=near(s.p).find(p=>free(p)&&!s.places.some(t=>t.p===p))??near(s.p).find(p=>free(p));
   const [x,y]=hexXY(dest),r=board.getBoundingClientRect();
   const k=Math.min(r.width/mapWidth,r.height/mapHeight);
   return {dest,x:r.left+r.width/2+(x+16-mapWidth/2+cameraShiftX)*k,
    y:r.top+r.height/2+(y+16-mapHeight/2+cameraShiftY)*k};
  })()`);
  await pointer(move.x,move.y);
  for(let i=0;i<80;i++){
   if(await run('s.p')===move.dest)break;
   await new Promise(resolve=>setTimeout(resolve,25));
  }
  assert.equal(await run('s.p'),move.dest);
  assert(await run("left()<32&&$('turn-count').textContent.includes(fmt(left()))"));
  return move.dest;
 };
 const reload=async()=>{
  await run("window.uxOldDocument=true");
  await call('Page.reload',{ignoreCache:true});
  for(let i=0;i<100;i++){
   try{if(await run("typeof titleContinue==='function'&&!window.uxOldDocument"))return}catch{}
   await new Promise(resolve=>setTimeout(resolve,30));
  }
  throw Error('Reload timed out');
 };
 const covered=async(turn,name)=>{
  const hand=await run(`(()=>{
   const tag=$('receive-name'),cta=$('take-turn'),bg=getComputedStyle(modal,'::backdrop');
   return [s.duo.turn,s.hero.name,tag?.textContent,$('title-screen').hidden,modal.open,modal.querySelectorAll('button').length,
    !!cta&&cta.getBoundingClientRect().bottom<=innerHeight&&cta.getBoundingClientRect().top>=0,
    bg.backgroundImage.includes('gradient'),!modal.textContent.includes('монет'),modal.scrollWidth<=modal.clientWidth+1];
  })()`);
  assert.deepEqual(hand,[turn,name,name,true,true,1,true,true,true,true],width+' handoff '+hand);
 };
 for(const [mode,w,h] of [['coop',390,844],['race',1280,720]]){
  await viewport(w,h);
  await run("modal.close();fresh(42086);s.hero.ready=true;s.hero.name='До игры';render();flushSave();titleShow();0");
  await frame();
  await shot(mode+'-title');
  await press('#title-actions [onclick="pairMenu()"]');
  await shot(mode+'-modes');
  await press('[data-mode="'+mode+'"]');
  await press('#panel [onclick^="startPairDraft"]');
  await shot(mode+'-create');
  assert(await run("s.duo.setup&&s.duo.turn===0&&modal.scrollWidth<=modal.clientWidth+1"));
  const names=['Мирон','Веста'];
  for(const name of names){
   await run("$('who').focus()");
   await call('Input.insertText',{text:name});
   if(name===names[1]){
    await reveal('[onclick="previousCard()"]');
    assert(await run("s.duo.turn===0&&$('who').value==='Мирон'"));
    await reveal('#pair-next');
    assert(await run("s.duo.turn===1&&$('who').value==='Веста'"));
   }
   await reveal('#pair-next');
  }
  await covered(0,names[0]);
  await press('#take-turn');
  await shot(mode+'-first');
  assert(await run("!modal.open&&s.duo.mode==='"+mode+"'&&document.activeElement===board"));
  await checkBoard();
  await press('.turn-owner');
  await shot(mode+'-team');
  if(mode==='coop'){
   const gold=await run("[s.gold,s.duo.other.gold]");
   await press('.pair-exchange [onclick="giveAndShow(-1)"]');
   assert.deepEqual(await run("[s.gold,s.duo.other.gold]"),[gold[0]-1,gold[1]+1]);
  }else assert(await run("!modal.querySelector('[onclick^=giveAndShow]')"));
  await press('#panel header button');
  const firstStep=await step();
  const before=await run("s.navTarget=s.p+1;s.duo.other.gold=22;[s.time,s.p,s.duo.other.p]");
  await press('#turn-main');
  await covered(1,names[1]);
  await shot(mode+'-handoff');
  await key('Escape');await key('Enter');await key('ArrowDown');
  await run("pass();0");
  await covered(1,names[1]);
  assert.deepEqual(await run("[s.time,s.p,s.duo.other.p]"),[before[0],before[2],before[1]]);
  assert(await run("JSON.parse(localStorage.getItem(storage)).duo.turn===1&&!$('ogni-feedback-stack').childElementCount"));
  if(mode==='race')assert(await run("s.navTarget==null"));
  await reload();await frame();
  await press('#title-actions [onclick="titleContinue()"]');
  await covered(1,names[1]);
  await press('#take-turn');
  assert(await run("s.gold===22&&document.querySelector('.turn-owner span').textContent==='Веста'"));
  for(const [a,b] of [[320,568],[568,320],[844,390],[768,1024],[1366,768]]){
   await viewport(a,b);
   await shot(mode+'-second-'+a);
   await checkBoard();
  }
  await viewport(w,h);
  const secondStep=await step();
  assert.equal(await run('s.duo.other.p'),firstStep);
  await press('#turn-main');
  await covered(0,names[0]);
  assert.deepEqual(await run('[s.time,s.p,s.duo.other.p]'),[before[0]+32,firstStep,secondStep]);
  await press('#take-turn');
  assert(await run('left()===32&&!modal.open'));
  await run("s.duo.spent=5;render();writeCheckpoint();0");
  if(await run("$('choice-sheet').open"))await reveal('#choice-accept');
  await reveal('#panel [onclick="loadCheckpoint()"]');
  assert(await run("$('choice-sheet').open&&document.activeElement===$('choice-cancel')"));
  await reveal('#choice-accept');
  await covered(0,names[0]);
  assert(await run("left()===27&&modal.textContent.includes(fmt(27))"));
  await press('#take-turn');
  await run("sleepNow(false,false);0");
  await covered(1,names[1]);
  await press('#take-turn');
  await run("waitDay(true);0");
  await covered(0,names[0]);
  await press('#take-turn');
  console.log(mode,'creation, exchange rules, transfer, reload, checkpoint and rest OK');
 }
 await viewport(320,568);
 await run("modal.close();fresh(42086);titleShow();0");
 await shot('tiny-title');
 await press('#title-actions [onclick="pairMenu()"]');
 await reveal('[data-mode="coop"]');
 await frame();
 await shot('tiny-creator');
 assert(await run("s.duo.setup&&modal.scrollWidth<=modal.clientWidth+1"));
 await reveal('#panel header button');
 assert(await run("!s.duo&&!$('title-screen').hidden"));
 await run('storyIdentity(false);0');
 await reveal('#pair-next');
 await shot('tiny-prologue');
 assert(await run("(()=>{const b=document.querySelector('#title-actions button').getBoundingClientRect();return b.top>=0&&b.bottom<=innerHeight&&b.height>=44&&$('title-lore').textContent.includes(s.cities[0].name)})()"),'prologue fits without scrolling');
 await press('#title-actions [onclick="titleHide()"]');
 assert(await run("s.hero.ready&&!s.duo&&$('title-screen').hidden"));
 await viewport(1280,720);
 await run(start+';0');
 await press('.world-menu:last-of-type summary');
 await press('.menu-portal [onclick="returnToTitle()"]');
 assert(await run("!$('title-screen').hidden&&document.activeElement===document.querySelector('#title-actions button')"));
 await press('#title-actions [onclick="titleContinue()"]');
 await press('#turn-main');
 assert(await run('!s.duo&&!modal.open&&s.time===32'));
 console.log('Solo turn OK');
};

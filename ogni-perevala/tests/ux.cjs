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
   for(const k of ['#map','#field-guide-action','.deck-open','#turn-main','#stats button','.fantasy-header .buttons>button[onclick="inventory()"]']){
    const el=document.querySelector(k),r=el.getBoundingClientRect(),x=r.x+r.width/2,y=r.y+r.height/2;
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
    if(w===568||w===320)await shot(panel+w);
   }
   await run('modal.close();0');
   await frame();
  }
 }
 console.log('Road and dialogs OK');
 await viewport(390,844,2,true);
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
 await press('.deck-open');await key('Escape');
 assert(await run("document.activeElement.matches('.deck-open')"));
 console.log('Touch and keyboard focus OK');
};

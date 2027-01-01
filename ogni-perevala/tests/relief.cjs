// Optional visual acceptance. Run node tests/browser-talents.cjs --relief.
// Chrome uses the test profile. Images are written only under the OS temp folder.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
module.exports=async({call,run})=>{
 const bytes=fs.statSync(path.join(__dirname,'../index.html')).size;
 assert(bytes<=1016790*1.10,'Relief graphics exceeded the 10% file budget');
 const folder=fs.mkdtempSync(path.join(os.tmpdir(),'ogni-relief-'));
 console.log('Relief shots',folder,bytes,'bytes');
 let width,height,count=0;
 const viewport=async(w,h,dpr=1)=>{
  width=w;height=h;
  await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:dpr,mobile:false});
  await run('draw();document.fonts.ready.then(()=>true)');
 };
 const shot=async(name,command)=>{
  await run(command+';0');
  await run('new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(true))))');
  const box=await run(`(()=>{
   const {scrollWidth}=document.documentElement,r=board.getBoundingClientRect();
   const sheet=modal.open&&modal.querySelector('.hero-sheet');
   return {scrollWidth,y:scrollY,heroOverflow:sheet?modal.scrollHeight-modal.clientHeight:0,
    map:[r.width,r.height],modalWidth:modal.open?modal.scrollWidth-modal.clientWidth:0};
  })()`);
  assert(box.scrollWidth<=width+1&&box.modalWidth<=2&&box.heroOverflow<=2,name+' overflow '+JSON.stringify(box));
  const result=await call('Page.captureScreenshot',{format:'png',clip:{x:0,y:box.y,width,height,scale:Math.min(1,1140/width)}});
  assert(result.result?.data,name+' screenshot missing');
  fs.writeFileSync(path.join(folder,name+'.png'),Buffer.from(result.result.data,'base64'));
  count++;
 };
 const start="modal.close();fresh(42086);s.hero.ready=true;s.hero.name='Мирон';titleShow();titleContinue();modal.close();full=false;render();window.scrollTo(0,0)";
 const town='s.p=s.places[0].p;enter();modal.close();draw()';
 const checkHits=async()=>{
  const points=await run(`(()=>{
   const rect=board.getBoundingClientRect(),local=inside(),z=local?40:32;
   const scale=Math.min(rect.width/mapWidth,rect.height/mapHeight);
   let count=0;
   for(let p=0;p<(local?143:N);p++){
    if(local?!localKnown(p):!known(p))continue;
    const [x,y]=hexXY(p,local);
    const clientX=rect.left+rect.width/2+(x+.5*z-mapWidth/2+cameraShiftX)*scale;
    const clientY=rect.top+rect.height/2+(y+.5*z-mapHeight/2+cameraShiftY)*scale;
    if(clientX<rect.left||clientY<rect.top||clientX>rect.right||clientY>rect.bottom)continue;
    if(cell({clientX,clientY})!==p)throw Error('CSS hit failed at '+p+' in '+innerWidth+'x'+innerHeight);
    count++;
   }
   return count;
  })()`);
  assert(points>5,'Too few known cells');
  return points;
 };
 await call('Emulation.setTouchEmulationEnabled',{enabled:false});
 await viewport(1440,900);
 await shot('01-menu',"motionMode='reduced';syncMotionPreference();modal.close();titleShow();window.scrollTo(0,0)");
 await shot('02-road',start);
 let points=await checkHits();
 const stable=await run(`(()=>{
  const a=board.toDataURL(),seed=s.r;
  draw();const b=board.toDataURL();return a===b&&s.r===seed;
 })()`);
 assert(stable,'Reduced motion changed the same scene or its game RNG');
 await shot('03-river','s.p=s.bridge-1;render()');
 points+=await checkHits();
 await shot('04-world','full=true;draw()');
 points+=await checkHits();
 await shot('05-town-entry','full=false;'+town);
 points+=await checkHits();
 await shot('06-town','localRecord().seen=Array.from({length:143},(_,i)=>i);s.local=71;render()');
 points+=await checkHits();
 await viewport(1920,1080,1.5);
 points+=await checkHits();
 await viewport(1280,720);
 await shot('07-facades','townOverview()');
 await shot('08-hall','modal.close();s.local=rooms(current()).find(r=>r.id===1).loc;arrive()');
 await shot('09-hero','modal.close();dossier()');
 await shot('10-night',start+";s.time=96;s.tile[s.p]=19;render();environment()");
 const duel="s.trek.encounter={kind:'ambush',p:s.p};combatStart()";
 await shot('11-duel',start+";s.tile[s.p]=8;"+duel);
 assert(await run("!!document.querySelector('#duel-scene canvas')"));
 await viewport(390,844);
 await shot('12-phone-menu',start+';titleShow()');
 await shot('13-phone-road',start);
 assert(await run(`(()=>{
  const r=$('field-guide-action').getBoundingClientRect();
  return r.top>0&&r.bottom<=innerHeight&&r.height>=40;
 })()`),'Cell action should be on screen at 390x844');
 points+=await checkHits();
 await shot('14-phone-mill','s.p=s.cities[0].p+2;render();environment()');
 await shot('15-phone-hero','modal.close();dossier()');
 await shot('16-phone-battle',start+";s.tile[s.p]=9;"+duel);
 const usable=await run(`(()=>{
  const r=document.querySelector('[data-combat-command=quick]').getBoundingClientRect();
  return r.top>=0&&r.bottom<=innerHeight&&r.height>=40;
 })()`);
 assert(usable,'First attack is not on screen');
 await viewport(844,390);
 await shot('17-wide-menu',start+';titleShow()');
 console.log('Relief frames OK',count,'CSS cell centres',points);
};

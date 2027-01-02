// Real offline WebP decode and identity consistency across the game surfaces.
const assert=require('node:assert/strict');
module.exports=async({run,view,shot,start})=>{
 await run(start+";motionMode='reduced';syncMotionPreference();0");
 const roster=await run((async()=>{
  const keys=new Set(),sizes=[],samples=new Map();
  let residents=0,towns=0;
  for(const seed of [424242,42086,2,70,615,18896,33,117]){
   fresh(seed);s.hero.ready=true;
   const before=s.r;
   let circlets=0;
   for(const t of s.places){
    const unique=new Set();
    for(const n of t.folk){
     const markup=residentPortrait(n,true);
     const tile=portraitNumber(n,t);
     if(residentPortraitArtwork[seed+':'+n.uid]){
      if(!markup.includes('data:image/webp'))throw Error('Missing local portrait '+n.uid);
      unique.add(n.uid);
     }else{
      if(!(tile>=0&&tile<24&&markup.includes('data-face="'+tile+'"')))throw Error('Unassigned portrait '+n.uid);
      if(tile===2)throw Error('Reserved for Veya');unique.add(tile);keys.add(tile);if(tile===3)circlets++;
      if(!samples.has(tile))samples.set(tile,markup);
     }
     residents++;
    }
    if(unique.size!==t.folk.length)throw Error('Duplicate faces in '+t.name+' #'+seed);
    towns++;
   }
   if(circlets!==1)throw Error('Pearl portrait count '+circlets+' #'+seed);
   if(s.r!==before)throw Error('Portrait selection consumes RNG');
   const old=s.places.map(t=>t.folk.map(n=>residentPortrait(n,true)).join('')).join('');
   s=JSON.parse(JSON.stringify(s));cast();
   if(old!==s.places.map(t=>t.folk.map(n=>residentPortrait(n,true)).join('')).join(''))throw Error('Faces changed after load');
  }
  for(const row of [0,12]){
   const host=document.createElement('div');host.innerHTML=samples.get(row);document.body.append(host);
   const css=getComputedStyle(host.firstElementChild,'::before');
   const image=new Image();image.src=css.backgroundImage.slice(5,-2);await image.decode();
   sizes.push([image.naturalWidth,image.naturalHeight,css.backgroundSize]);host.remove();
  }
  const person=s.places[0].folk[0];
  const fallback=residentPortrait({...person,age:17},true).startsWith('<svg')&&residentPortrait({...person,uid:'unknown'},true).startsWith('<svg');
  return {towns,residents,tiles:keys.size,fallback,sizes};
 }).toString().replace(/^/,'(')+')()');
 assert.equal(roster.tiles,23);assert(roster.fallback);
 assert.deepEqual(roster.sizes,[[640,480,'400% 300%'],[640,480,'400% 300%']]);
 console.log('Portrait registry OK',roster);
 const meet=(seed,j)=>"modal.close();fresh("+seed+");s.hero.ready=true;s.p=s.places[0].p;enter();s.local=rooms(current()).find(r=>r.id===current().folk["+j+"].at).loc;render();modal.close();npcInventory("+j+");0";
 for(const [w,h] of [[1280,800],[390,844],[844,390],[320,568]]){
  await view(w,h);
  await run(meet(424242,0));
  const decoded=await run((async()=>{
   let portraits=0;
   for(const j of [0,2,3,4]){
    const t=current(),n=t.folk[j];s.local=rooms(t).find(r=>r.id===n.at).loc;npcInventory(j);
    const img=modal.querySelector('.resident-portrait-art');await img.decode();
    if(img.naturalWidth!==208||img.naturalHeight!==260||modal.scrollWidth>modal.clientWidth+1)throw Error('Lunyar portrait '+n.uid);
    portraits++;
   }
   return portraits;
  }).toString().replace(/^/,'(')+')()');
  assert.equal(decoded,4);
  if(w===390)await shot('first-series');
  await run(meet(42086,0));await shot('speaker-'+w);
  const number=await run("Number(modal.querySelector('[data-face]').dataset.face)");
  for(const open of ['environment()','arrive()','npcInventory(0)','chat(0,true);residentTale(0)']){
   const same=await run(open+";Number(modal.querySelector('[data-face]').dataset.face)");
   assert.equal(same,number,open+' identity');
  }
  if(w===320)await shot('speaker-tale');
  const trust=await run("[-4,0,7].map(x=>{current().folk[0].trust=x;npcInventory(0);const e=modal.querySelector('.resident-trust em');return [e.style.width,e.className]})");
  assert.deepEqual(trust,[['40%','distant'],['0%','close'],['70%','close']]);
 }
 for(const mode of ['coop','race']){
  const same=await run(start+";startPairDraft('"+mode+"');for(let i=0;i<2;i++){s.hero.ready=true;readyPair()}takeTurn();(()=>{const face=()=>s.places[0].folk.map(n=>residentPortrait(n,true)).join('');const expected=face();pass();takeTurn();return face()===expected})()");
  assert(same,mode+' identities after handoff');
 }
 console.log('Four legacy portraits, new cards, journal and both players OK');
};

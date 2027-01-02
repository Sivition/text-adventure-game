'use strict';
const assert=require('node:assert/strict');
module.exports=async({run,view,start,frame})=>{
 await view(1366,768);
 await run(start+";motionMode='reduced';syncMotionPreference();draw();0");
 await frame();
 for(const local of [false,true]){
  if(local)await run('s.p=s.places[0].p;enter();modal.close();localRecord().seen=Array.from({length:143},(_,i)=>i);render();0');
  const result=await run(`(()=>{
   const before=JSON.stringify(s),data=[];
   anim={u:0,dx:1,dy:0,dest:inside()?s.local+1:s.p+1};
   for(let i=0;i<25;i++){
    anim.u=i/25;
    const t=performance.now();
    if(typeof drawStride==='function')drawStride();else draw();
    data.push(performance.now()-t);
   }
   const snap=board.toDataURL();draw();
   const same=snap===board.toDataURL();
   anim=null;draw();
   data.shift();data.sort((a,b)=>a-b);
   return {median:data[12],p90:data[21],same,unchanged:JSON.stringify(s)===before};
  })()`);
  console.log(local?'town':'road',result);
  assert(result.same&&result.unchanged);
 }
};

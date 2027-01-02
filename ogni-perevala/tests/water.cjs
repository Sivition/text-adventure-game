const h=require('fs').readFileSync(process.argv[2],'utf8'),assert=require('assert').strict
const fn=n=>{const a=h.slice(h.indexOf("function "+n+"("));for(let i=a.indexOf("}");i>=0;i=a.indexOf("}",i+1)){try{new Function(a.slice(0,i+1));return a.slice(0,i+1)}catch{}}throw Error(n)}
const s={trek:{},p:40,tile:[],land:[]},noop=()=>{},kit=()=>k,survival=kit,condition=()=>v,inside=()=>city,current=inside,weather=()=>({rain}),render=noop,gameToast=noop,note=noop,scavenging=noop,camp=noop,left=()=>ap,tick=q=>ap-=q,rand=()=>roll,phase=()=>night?3:1,useTool=(id,q)=>wear+=q
let city=false,rain=false,night=false,wear,k,v,ap,roll
function reset(n=0,i=0){
 k={lifeSkills:{'Собирательство':n},dirtyWater:0,thirst:10,scavengeCount:0,searchedTiles:{40:i}}
 v={stamina:20,illness:0};ap=8;wear=0;roll=99
}
eval(h.slice(h.indexOf('const W=35'),h.indexOf('function hexXY'))+
'byWater scavengeTerrain searchOdds rewardSearch scavenge gatherPractice drinkRaw'.split(' ').map(fn).join('\n')+`
let count=0
for(const [tile,shore,base] of [[0,false,25],[8,false,42],[9,false,42],[11,false,25],[12,false,25],[16,false,25],[20,false,85],[8,true,85],[0,true,85]]){
 s.tile[40]=tile;s.land[41]=shore?4:0
 for(const [n,i] of [[0,0],[1,1],[5,7]]){
 const chance=Math.min(96,Math.max(8,base-Math.min(55,i*9))+9*n)
 for(const r of [chance-1,chance]){
 reset(n,i);roll=r;rain=r%2;night=r%3;k.equipped='torch'
 scavenge('water');count++
 assert.equal(k.dirtyWater,Number(r<chance));assert.equal(wear,night?6:0)
 assert.equal(ap,0);assert.equal(k.thirst,12);assert.equal(k.searchedTiles[40],i+1)
 }
 }}
for(const r of [7,8]){reset();roll=r;scavenge('water');assert.equal(v.stamina,r===7?10:14)}
for(const setup of [()=>city=true,()=>s.finished=true,()=>ap=7,()=>v.stamina=5,()=>k.dirtyWater=6]){
 reset();setup();const before=JSON.stringify([ap,k,v]);scavenge('water');assert.equal(JSON.stringify([ap,k,v]),before);city=s.finished=false
}
reset();k.scavengeCount=4;v.stamina=6;scavenge('water');assert.equal(k.lifeSkills['Собирательство'],1);assert.equal(v.stamina,0)
for(const r of [34,35]){reset();roll=r;k.dirtyWater=1;drinkRaw();assert.equal(v.illness,r<35?35:0);assert.equal(k.thirst,0)}
console.log(count,'water rolls OK')
`)

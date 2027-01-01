const h=require('fs').readFileSync(process.argv[2],'utf8'),assert=require('assert').strict
const fn=n=>{const a=h.slice(h.indexOf("function "+n+"("));for(let i=a.indexOf("}");i>=0;i=a.indexOf("}",i+1)){try{new Function(a.slice(0,i+1));return a.slice(0,i+1)}catch{}}throw Error(n)}
const s={p:40,day:1,tile:[],land:[],bag:[1]},k={thirst:50,dirtyWater:0,water:0,resources:{rope:0,fiber:0},lifeSkills:{'Ремесло':0},recipes:['rope'],scavengeCount:0},v={stamina:20},site={hall:true,stock:{fiber:3}},noop=()=>{}
let spent=0,weight=0
const tick=q=>spent+=q,left=()=>32-spent,kit=()=>k,survival=kit,condition=()=>v,inside=()=>false,current=inside,campStructureBuilt=inside,weather=noop,render=noop,note=noop,camp=noop,crafting=noop,scavenging=noop,practiceSkill=noop,gatherPractice=noop,capacity=()=>18,totalWeight=()=>weight,campSite=()=>site,craftToolNames={}
eval(h.slice(h.indexOf('const W=35'),h.indexOf('function hexXY'))+h.match(/^const craftItems=.*$/m)[0]+h.match(/^const craftWeights=.*$/m)[0]+h.match(/^const gatherKinds=.*$/m)[0]+'const craftRecipes=['+h.match(/^ .*?id:'rope',name:.*$/m)[0]+'];'+
'hasPerk byWater scavengeTerrain collectWater purifyWater drink roomFor supplyAmount gatherPlan gatherBasic hasCraftTool hasCraftStation craftRecipeWeightDelta makeCraft collectSettlementStock'.split(' ').map(fn).join('\n')+`
s.tile[40]=16;collectWater();assert.equal(spent,0);assert(!scavengeTerrain().water)
for(const p of near(40)){s.land[p]=4;assert(byWater());s.land[p]=0}
s.land[41]=4;collectWater();purifyWater();drink();assert.deepEqual([k.thirst,k.water,k.dirtyWater,s.bag[0],spent],[5,0,0,0,8])
k.dirtyWater=6;collectWater();assert.equal(spent,8)
s.tile[41]=8;assert.equal(supplyAmount('branch',41),3);assert.equal(supplyAmount('branch',40),2)
s.land[41]=0;gatherBasic('fiber');gatherBasic('fiber');assert.equal(k.resources.fiber,3)
makeCraft('rope');makeCraft('rope');assert.deepEqual([spent,k.resources.fiber,k.resources.rope,v.stamina],[20,0,1,11])
weight=17.85;collectSettlementStock();assert.deepEqual([site.stock.fiber,k.resources.fiber,spent],[2,1,24])
weight=18;collectSettlementStock();assert.equal(spent,24)
console.log('OK')
`)
const settlementPeople=noop,settlementWelfare=noop,villageDay=noop,settlementBiome=()=> 'forest',settlementResidentEvent=noop
let logs=[]
const settlementLog=(_,m)=>logs.push(m)
eval(h.match(/^const craftItems=.*$/m)[0]+fn('settlementProduction')+`
for(let n of [58,59,60]){
 let seen=false
 for(let p=0;p<875;p++){
 logs=[]
 let v={hall:true,stock:{branch:n,stone:0,fiber:0},residents:1,foodStock:5,morale:70,safety:80}
 settlementProduction(v,p,2)
 const prev=JSON.stringify(v);settlementProduction(v,p,2);assert.equal(JSON.stringify(v),prev)
 if(logs.some(m=>m.includes('вылазка')||m.includes('Склад полон'))){assert.equal(v.stock.branch,60);assert(logs.some(m=>m.includes(n===60?'Склад полон':'+'+(60-n))));seen=true;break}
 }
 assert(seen)
}
console.log('production OK')`)

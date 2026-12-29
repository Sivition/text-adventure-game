const h=require('fs').readFileSync(process.argv[2],'utf8'),assert=require('assert').strict
const fn=n=>{const a=h.slice(h.indexOf("function "+n+"("));for(let i=a.indexOf("}");i>=0;i=a.indexOf("}",i+1)){try{new Function(a.slice(0,i+1));return a.slice(0,i+1)}catch{}}throw Error(n)}
const s={day:1,gold:6,trek:{}},n={trust:0},inv={visible:{rope:1},coins:0},k={resources:{rope:0}}
let hour=1,space=true,present=true,time=0
const phase=()=>hour,current=()=>({folk:[n]}),npcGoods=()=>inv,npcPresent=()=>present,afford=()=>true,roomFor=()=>space,kit=()=>k,survival=kit,tick=q=>time+=q,bill=()=>({q:4}),note=()=>{},render=note,npcInventory=note,npcTradeScroll=()=>({dialog:0,stock:0})
eval(h.slice(h.indexOf('const craftItems='),h.indexOf('const survivalSkillNames='))+h.match(/^const craftWeights=.*$/m)[0]+h.match(/^const CITY_STOCK_LIMIT=.*$/m)[0]+'npcBuy npcSell socialRank npcTradePrice npcTradeOpen cityDailyProduction'.split(' ').map(fn).join('\n')+`
assert(craftRecipes.length>0)
assert.equal(new Set(craftRecipes.map(r=>r.id)).size,craftRecipes.length)
for(const r of craftRecipes)for(const list of [r.need,r.out])for(const [id,q] of Object.entries(list)){
 assert(craftItems[id]&&craftWeights[id]>0&&Number.isInteger(q)&&q>0,id)
}
console.log(craftRecipes.length,'recipes')
for(const [trust,price] of [[-3,8],[-2,6],[4,6],[5,5]])assert.equal(npcTradePrice({trust},'rope'),price)
s.trek.socialTalents={charisma:2};assert.equal(npcTradePrice(n,'rope'),4);assert.equal(npcTradePrice(n,'rope',false),6);delete s.trek.socialTalents;
hour=3;npcBuy(0,'rope');hour=1;n.trust=-5;npcBuy(0,'rope');n.trust=0;space=false;npcBuy(0,'rope');space=true;present=false;npcBuy(0,'rope');present=true
assert.equal(time,0)
npcBuy(0,'rope');assert.deepEqual([s.gold,inv.coins,k.resources.rope,inv.visible.rope],[0,6,1,0])
npcSell(0,'rope');assert.deepEqual([s.gold,inv.coins,k.resources.rope,inv.visible.rope,time],[3,3,0,1,8])
for(let i=0;i<4;i++){
 const c={stock:[0,0,0]}
 for(s.day=1;s.day<=8;s.day++)cityDailyProduction(c,i)
 assert.equal(c.stock[i%3],i===1?4:8)
 c.stock=[24,24,24];c.mills=1;cityDailyProduction(c,i);assert.deepEqual(c.stock,[24,24,24])
}
console.log('trade and city OK')
`)

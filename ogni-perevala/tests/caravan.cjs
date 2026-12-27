const assert=require('node:assert/strict'),h=require('fs').readFileSync(process.argv[2],'utf8')
const part=(a,b)=>h.slice(h.indexOf(a),h.indexOf(b,h.indexOf(a)))
const goods=['лес'],note=()=>{}
const s={land:Array(875).fill(4),tile:[],cities:[0,8].map(p=>({p,stock:[p?5:10,7,7],need:1,treasury:80}))}
s.land.fill(0,0,9)
eval(part('const W=35','function hexXY')+part('const routeNeighbors=','const goods=')+
part('const free=p','function path(')+part('function path(','\n}')+'\n}'+
part('const caravanRoutes=','function cityDailyProduction')+`
const [a,b]=s.cities
s.tile[6]=21;balanceCityTrade();assert.equal(caravans().length,0)
s.tile[6]=20;balanceCityTrade();balanceCityTrade()
assert.deepEqual([a.stock[0],caravans().length],[8,1])
advanceCaravans();assert.equal(caravans()[0].p,4)
s.tile[6]=21;advanceCaravans();assert.equal(caravans()[0].p,5)
s.caravans=JSON.parse(JSON.stringify(s.caravans))
advanceCaravans();assert.equal(caravans()[0].qty,2)
b.stock[0]=24;s.tile[6]=20;advanceCaravans()
assert.equal(b.stock[0],24);assert.equal(caravans()[0].qty,2)
b.stock[0]--;advanceCaravans();assert.equal(caravans()[0].qty,1)
b.stock[0]--;advanceCaravans();advanceCaravans()
assert.deepEqual([a.stock[0],b.stock[0],caravans().length,a.treasury,b.treasury],[8,24,0,80,80])
console.log('caravan OK')
`)

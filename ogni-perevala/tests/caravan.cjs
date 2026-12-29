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
s.gold=2;s.duo={turn:0,other:{gold:3}};
b.stock[0]=23;b.treasury=6;
caravans().push({from:0,to:1,kind:0,qty:2,p:8,seller:1,home:0,price:4});
s.caravans=JSON.parse(JSON.stringify(s.caravans));
advanceCaravans();
assert.deepEqual([s.gold,s.duo.other.gold,b.treasury,b.stock[0],caravans()[0].qty],[2,7,2,24,1]);
b.stock[0]--;
advanceCaravans();
assert.equal(caravans()[0].qty,1);
b.treasury=4;advanceCaravans();
assert.deepEqual([s.duo.other.gold,b.treasury,b.stock[0],caravans().length],[11,0,24,0]);
console.log('caravan OK')
`)

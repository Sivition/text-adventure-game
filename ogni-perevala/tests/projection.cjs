// Exercise production projection and inverse without a DOM or a second model of the board.
const assert=require('node:assert/strict');
const h=require('node:fs').readFileSync(process.argv[2],'utf8');
const read=(a,b)=>h.slice(h.indexOf(a),h.indexOf(b,h.indexOf(a)));
const s={seed:427,trek:{memory:{}}},known=p=>!!s.trek.memory[p];
let cameraShiftX=0,cameraShiftY=0,ox=0,oy=0,nx=35,ny=25;
eval(read('const W=35','function hexShape')+read('function hexPick(','// Immutable adjacency')+`
let tests=0;
function check(local){
 const z=local?40:32;
 for(let p=0;p<(local?143:N);p++){
  if(!local&&(X(p)<ox||X(p)>=ox+nx||Y(p)<oy||Y(p)>=oy+ny))continue;
  const [x,y]=hexXY(p,local);
  for(const [u,v] of [[.5,.5],[.5,.28],[.5,.72],[.17,.5],[.83,.5]]){
   const q=hexPick(x+u*z+cameraShiftX,y+v*z+cameraShiftY,local);
   assert.equal(q,p,'wrong projected cell '+p+' at '+[u,v]);
   tests++;
  }
 }
}
check(false);
for(let p=0;p<N;p++)s.trek.memory[p]=[p%7,[0,8,10,20,21,32,14][(p*3)%7]];
check(false);
ox=7;oy=9;nx=15;ny=12;cameraShiftX=-14.55;cameraShiftY=9.91;
check(false);
const edge=at(ox-1,oy),[bx,by]=hexXY(edge);
assert.equal(hexPick(bx+16+cameraShiftX,by+16+cameraShiftY,false),edge,'odd row at the left of the board');
cameraShiftX=0;cameraShiftY=0;
check(true);
townLeft=2.5;townTop=6.5;check(true);
assert.equal(hexPick(-100,0,false),-1);
assert.equal(hexPick(250,1100,true),-1);
console.log('Projected world, pan and town hit tests OK',tests);
`);

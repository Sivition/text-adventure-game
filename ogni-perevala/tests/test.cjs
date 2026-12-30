const assert=require('node:assert/strict')
const h=require('fs').readFileSync(process.argv[2],'utf8').replace(/\r\n/g,'\n')
const declarations=new Set()
for(const m of h.matchAll(/<script>([\s\S]*?)<\/script>/g)){
 new Function(m[1])
 for(const [,name] of m[1].matchAll(/^(?:async )?function ([A-Za-z_$][\w$]*)\(/gm)){
  assert(!declarations.has(name), 'Duplicate top-level function: '+name)
  declarations.add(name)
 }
}
const part=(a,b)=>h.slice(h.indexOf(a),h.indexOf(b,h.indexOf(a)))
let press,local,s={},anim=false,blocked=false
const addEventListener=(_,f)=>press=code=>f({code,preventDefault(){}}),inside=()=>local,$=()=>({hidden:true,open:blocked}),free=()=>true,march=p=>s.p=p,walkTown=p=>s.local=p,gameToast=()=>{}
let failures=0,total=0
eval(part('const W=35','function hexXY')+part('function stepDir','function kit(')+part("addEventListener('keydown',e=>{\n if($('panel').open||e.altKey","addEventListener('resize',draw)")+ `
for(local of [false,true]){
const w=local?13:W,n=local?143:N,k=local?'local':'p'
for(const i of [0,w-1,w+2,2*w+2,n-w,n-1]){
for(const [a,b] of [['KeyW','KeyS'],['KeyS','KeyW'],['ArrowUp','ArrowDown'],['ArrowDown','ArrowUp'],['KeyQ','KeyX'],['KeyE','KeyZ'],['KeyA','KeyD'],['KeyD','KeyA'],['KeyZ','KeyE'],['KeyC','KeyQ']]){
 s[k]=i;press(a);let j=s[k];total++
 if(a.endsWith('W')||a.endsWith('S')||a.startsWith('Arrow')){
 const t=i+(a.endsWith('W')||a.endsWith('Up')?-w:w)
 if(j!==(t<0||t>=n?i:t))failures++
 }
 if(j!==i){press(b);if(s[k]!==i||hexDist(i,j,w)!==1)failures++}
}
blocked=true;s[k]=i;press('KeyD');if(s[k]!==i)throw Error();blocked=false
}}
`)
console.log({total,failures})
require("assert").equal(failures,0)

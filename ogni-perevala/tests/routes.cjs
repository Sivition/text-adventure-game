const assert=require('node:assert/strict');
const h=require('node:fs').readFileSync(process.argv[2],'utf8');
function section(from,to){
 const start=h.indexOf(from),end=h.indexOf(to,start);
 assert.ok(start>=0&&end>start);
 return h.slice(start,end);
}
const route=new Function(section('function hexStep','const near=')+section('function knownTownRoute','function walkTown')+'return knownTownRoute')();
assert.deepEqual(route(0,3,n=>[0,1,2,3].includes(n)),[1,2,3]);
assert.deepEqual(route(0,3,n=>[0,2,3].includes(n)),[]);
assert.deepEqual(route(12,13,n=>[12,13].includes(n)),[]);
assert.deepEqual(route(13,0,n=>[0,13].includes(n)),[0]);
console.log('Known town routes OK');

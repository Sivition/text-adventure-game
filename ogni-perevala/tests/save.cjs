const assert=require('node:assert/strict'),h=require('fs').readFileSync(process.argv[2],'utf8')
const roadBook=require('../content/library.cjs').readBook(h)
const N=875,storage='primary',backupStorage='backup',db=new Map(),gameToast=()=>{}
const encounters={ambush:['','']},villageNeeds=[]
const localStorage={getItem:k=>db.get(k),setItem:(k,v)=>db.set(k,v)}
let soloDraftPrevious=null,lastVerifiedJSON,lastSavedJSON,recoveryPending=false,saveTimer=null,saveWarningShown=false,s
const legacy={version:1,land:Array(N).fill(0),tile:Array(N).fill(0),cities:Array.from({length:4},(_,p)=>({p,stock:[1,2,3]})),npcs:Array.from({length:8},(_,p)=>({p,home:p%4,kind:0,goal:null,load:0,done:0})),p:12,bag:[1,0,0],extra:[],news:[],day:1,time:0,gold:8,chance:5,seed:42,stage:0,orders:0,rep:0}
eval(h.slice(h.indexOf('// FIRESIDE BEGIN'),h.indexOf('// FIRESIDE END'))+
 h.slice(h.indexOf('// GRIMOIRE BEGIN'),h.indexOf('// GRIMOIRE END'))+
 h.slice(h.indexOf('// DEVELOPMENT BEGIN'),h.indexOf('// DEVELOPMENT END'))+
 h.slice(h.indexOf('// COMBAT SERVICE BEGIN'),h.indexOf('// COMBAT SERVICE END'))+
 h.slice(h.indexOf('function validSavedGame('),h.indexOf('function save(){',h.indexOf('function flushSave(')))+
 h.slice(h.indexOf('function recoverSavedGame('),h.indexOf('function fresh(seed)'))+`
s=legacy;flushSave()
const original=JSON.stringify(legacy)
assert.equal(db.get(backupStorage),original)
assert.deepEqual(recoverSavedGame(),legacy)
for(const bag of [[],[1,2],[1,-1,0],[1,0,0,0],[1,2.2,0]]){
 const bad={...legacy,bag}
 assert(!validSaveForLoad(bad),'Invalid cargo accepted '+JSON.stringify(bag))
 db.set(storage,JSON.stringify(bad));s=recoverSavedGame()
 assert.deepEqual(s,legacy);flushSave()
 assert.equal(db.get(storage),original);assert.equal(db.get(backupStorage),original)
}
const duo={mode:'coop',turn:0,spent:0,clues:[0,0],other:{hero:{},business:{},trek:{},p:3,bag:[0,0,0]}}
assert(validSaveForLoad({...legacy,duo}))
duo.other.bag=[-1,0,0];assert(!validSaveForLoad({...legacy,duo}))
const fight={enemy:'wolf',round:2,hp:17,intent:'guard',status:'active',stunned:false,log:['Волк прикрылся.']}
const fightSave={...legacy,places:[],discovered:[],used:{},local:null,trek:{tired:0,wound:0,steps:0,points:0,finds:0,skills:[0,0,0],hidden:[],marked:[],encounter:{kind:'ambush',p:12,fight}}}
assert(validSaveForLoad(fightSave),'Active combat must save and load')
assert(!validSaveForLoad({...fightSave,trek:{...fightSave.trek,encounter:{...fightSave.trek.encounter,fight:{...fight,hp:999}}}}),'Invalid combat HP accepted')
const pairFightSave={...fightSave,duo:{mode:'coop',turn:0,spent:3,clues:[0,0],other:{hero:{},business:{},trek:{},p:13,bag:[0,0,0]}}}
assert(validSaveForLoad(pairFightSave),'Active combat must remain compatible with a paired save')
db.set(storage,JSON.stringify(fightSave));assert.deepEqual(recoverSavedGame(),fightSave,'Active combat must survive localStorage recovery')
db.set(storage,'{');assert.deepEqual(recoverSavedGame(),legacy)
db.set(backupStorage,'!');assert.equal(recoverSavedGame(),null)
console.log('save recovery OK')
`)

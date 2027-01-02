const fs=require('node:fs'),assert=require('node:assert/strict')
const h=fs.readFileSync(process.argv[2],'utf8')
const roadBook=require('../content/library.cjs').readBook(h)
const source=h.slice(h.indexOf('function travellerFace()'),h.indexOf('function dossier('))+
 h.slice(h.indexOf('function encounter(source){'),h.indexOf('// COMBAT SERVICE END'))
assert(source.includes('function combatStrike('),'combat service block is missing')
let s,vit,kit,clock=0,roll=0,notes=[],renders=0,toolWear=[]
const condition=()=>vit,survival=()=>kit,bill=()=>({q:4}),left=()=>32-s.time%32,afford=()=>true
const tick=q=>{s.time+=q;clock+=q},render=()=>renders++,note=x=>notes.push(x),gameToast=()=>{}
const hurt=(t,n)=>{vit.hp=Math.max(0,vit.hp-n)},roomFor=()=>true,worldHash=()=>roll
const current=()=>false,inside=()=>false,near=()=>[],phase=()=>0
let randomRoll=0
const rand=()=>randomRoll
const craftToolNames={spear:'Копьё',torch:'Факел',trap:'Силок'}
const useTool=(id,n)=>toolWear.push([id,n]),modal={open:false,close(){}},fmt=n=>String(n/4)
const esc=x=>String(x),btn=(label,action,ok=true)=>'<button'+(ok?'':' disabled')+' onclick="'+action+'">'+label+'</button>'
const useCraft=id=>{kit.resources[id]--;if(id==='salve')vit.hp=Math.min(100,vit.hp+12);if(id==='bandage'){s.trek.wound--;vit.hp=Math.min(100,vit.hp+6);tick(4)}if(id==='tonic')vit.stamina=Math.min(100,vit.stamina+15)}
function fresh(tile=0){
 s={day:1,time:0,p:0,tile:[tile],gold:0,roadOdds:1000,hero:{name:'Странник',ready:true},trek:{wound:0,tired:0,encounter:{kind:'ambush',p:0}}}
 vit={hp:100,stamina:100};kit={equipped:'',resources:{trap:0,salve:0,bandage:0,tonic:0,berries:0},lifeSkills:{}};clock=0;roll=0;notes=[];renders=0;toolWear=[]
}
const talentRankSource=h.slice(h.indexOf('function fieldTalentRank('),h.indexOf('function studyFieldTalent('))
eval(talentRankSource+h.slice(h.indexOf('// GRIMOIRE BEGIN'),h.indexOf('// GRIMOIRE END'))+source+String.raw`
fresh();combatStart();let f=combatRecord()
assert.equal(f.enemy,'bandit');assert.equal(f.intent,'charge');assert(validCombatState(f));assert.match(combatPanel(s.trek.encounter),/Замахивается/)
combatStrike();assert.equal(f.hp,22);assert.equal(vit.hp,90);assert.equal(f.round,2);assert.equal(f.intent,'guard')
f.enemyGuard=6;f.intent='strike';combatStrike();assert.equal(f.hp,20);assert.equal(vit.hp,83)
fresh();combatStart();kit.equipped='spear';kit.resources.spear=1;combatStrike();assert.equal(s.trek.encounter.fight.hp,17);assert.deepEqual(toolWear,[['spear',4]])
fresh();combatStart();f=combatRecord();f.enemyGuard=6;kit.equipped='torch';
const quick=combatCommands().find(command=>command.id==='quick');
assert.equal(quick.detail,'4 урона · 5 сил');
quick.run();assert.equal(f.hp,26);
kit.resources.salve=1;vit.hp=100;assert.equal(combatCommands().find(command=>command.id==='salve').reason,'Здоровье уже полное');

fresh();combatStart();f=combatRecord();f.intent='strike';combatGuard();assert.equal(vit.hp,100);assert.equal(f.round,2);assert.equal(vit.stamina,97)
fresh();s.trek.fieldTalents={guard:2};combatStart();f=combatRecord();f.intent='strike';assert.equal(guardStaminaCost(),1);combatGuard();assert.equal(vit.stamina,99)
fresh();combatStart();kit.resources.trap=1;combatTrap();assert.equal(kit.resources.trap,0);assert.equal(vit.hp,100);assert.equal(combatRecord().round,2)

fresh();combatStart();kit.resources.salve=1;vit.hp=50;combatUse('salve');assert.equal(kit.resources.salve,0);assert.equal(vit.hp,52);assert.equal(combatRecord().round,2)
fresh();combatStart();roll=0;combatRetreat();assert.equal(s.trek.encounter,undefined)
fresh();combatStart();roll=99;combatRetreat();assert(s.trek.encounter.fight.hp>0);assert.equal(s.trek.encounter.fight.round,2)

fresh();combatStart();f=combatRecord();f.hp=1;combatStrike();assert.equal(s.trek.encounter,undefined);assert.equal(s.gold,combatProfiles.bandit.reward);assert.equal(kit.resources.berries,1)
fresh();combatStart();f=combatRecord();f.intent='strike';vit.hp=1;combatStrike();assert.equal(f.status,'down');assert.equal(vit.hp,0);assert(validCombatState(f));combatSurrender();assert.equal(s.trek.encounter,undefined);assert.equal(s.gold,0)
fresh(8);combatStart();assert.equal(combatRecord().enemy,'wolf');fresh(18);combatStart();assert.equal(combatRecord().enemy,'marsh')
assert(!validCombatState({...combatRecord(),enemy:'dragon'}));assert(!validCombatState({...combatRecord(),round:0}));assert(!validCombatState({...combatRecord(),hp:999}))
fresh();s.roadOdds=1000;s.trek.encounter=null;delete s.trek.lastEvent;encounter('step');assert.equal(s.trek.encounter.kind,'ambush');assert.equal(s.trek.encounter.p,0)
fresh();s.roadOdds=1000;s.trek.encounter=null;delete s.trek.lastEvent;encounter('scan');assert.equal(s.trek.encounter.kind,'trail')
fresh();s.roadOdds=5;s.trek.steps=100;s.trek.encounter=null;delete s.trek.lastEvent;randomRoll=24;encounter('step');assert.equal(s.trek.encounter.kind,'ambush');randomRoll=0
fresh();s.roadOdds=0;s.trek.steps=999;s.trek.encounter=null;delete s.trek.lastEvent;encounter('step');assert.equal(s.trek.encounter, null)
console.log('combat service OK · rounds, guard, trap, item, retreat, victory, defeat, save validation')
`)

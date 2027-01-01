// Verify editor workflows in a self-contained sandbox containing no player data.
'use strict';
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {spawnSync}=require('node:child_process');
const assert=require('node:assert/strict');
const {current}=require('../content/db.cjs');
const {compile}=require('../content/catalog.cjs');
const root=path.dirname(__dirname),work=fs.mkdtempSync(path.join(os.tmpdir(),'ogni-content-'));
try{
 const content=path.join(work,'content'),packs=path.join(content,'packs'),index=path.join(work,'index.html');
 fs.mkdirSync(packs,{recursive:true});
 for(const name of fs.readdirSync(path.join(root,'content')).filter(x=>x.endsWith('.cjs')||x==='example.json'||x==='base'))
  fs.cpSync(path.join(root,'content',name),path.join(content,name),{recursive:true});
 fs.cpSync(path.join(root,'ui'),path.join(work,'ui'),{recursive:true});
 const run=(ok,...args)=>{
  const r=spawnSync(process.execPath,['content/db.cjs',...args],{cwd:work,encoding:'utf8'});
  assert.equal(r.status,ok?0:1,[args,r.stdout,r.stderr].join('\n'));
  return r.stdout+r.stderr;
 };
 const get=()=>fs.readFileSync(index,'utf8'),base=path.join(content,'base','dialogues.json');
 const check=path.join(work,'run.cjs'),draft=path.join(content,'draft.json');
 const initial=compile(current().html,[]).output;
 fs.writeFileSync(index,initial);
 run(true,'prompt','dialogues','2','5');
 const task=fs.readFileSync(path.join(content,'REQUEST.txt'),'utf8');
 assert(task.includes('трактирщик')&&task.includes('"job":5')&&task.length<2400);
 assert(!task.includes('Сохраните ответ'));
 run(false,'prompt','dialogues','1','80');
 run(true,'verify');
 fs.copyFileSync(path.join(content,'example.json'),draft);
 run(true,'check');
 fs.writeFileSync(check,'process.exitCode=1;');
 run(false,'apply');
 assert.equal(get(),initial);assert.deepEqual(fs.readdirSync(packs),[]);
 fs.writeFileSync(check,"require('./content/db.cjs').verify(require('./content/db.cjs').current());");
 run(true,'apply');
 const integrated=get();
 assert.notEqual(integrated,initial);assert.equal(fs.readdirSync(packs).length,1);
 run(false,'apply');run(true,'build');assert.equal(get(),integrated);
 const rows=JSON.parse(fs.readFileSync(base,'utf8'));
 rows[0].greeting='А вот и покупатель. Кому продать немного ветра?';
 fs.writeFileSync(base,JSON.stringify(rows));run(false,'verify');
 run(true,'build');run(true,'verify');assert.equal(require('../content/library.cjs').readBook(get()).dialogues[0].greeting,rows[0].greeting);
 const result=get();
 rows[0].greeting='<b>Продать ветер</b>';fs.writeFileSync(base,JSON.stringify(rows));
 assert.match(run(false,'build'),/greeting/);
 fs.writeFileSync(base,Buffer.from([0xff,0xff,0xfe]));run(false,'build');
 assert.equal(get(),result);
 console.log('Content CLI OK · targeted request, rollback, apply, duplicates, rebuild, base change and bad text');
}finally{
 if(path.dirname(work)===path.resolve(os.tmpdir())&&path.basename(work).startsWith('ogni-content-'))
  fs.rmSync(work,{force:true,recursive:true});
}

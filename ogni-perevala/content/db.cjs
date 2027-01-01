#!/usr/bin/env node
'use strict';
const fs=require('node:fs');
const path=require('node:path');
const {execFileSync}=require('node:child_process');
const {compile,load,read,icons,stations,types,limit}=require('./catalog.cjs');
const {spells}=require('./library.cjs');
const {buildStyles}=require('./styles.cjs');
const dir=__dirname,game=path.dirname(dir),index=path.join(game,'index.html');
const packs=path.join(dir,'packs'),draft=path.join(dir,'draft.json');
const request=path.join(dir,'REQUEST.txt');
const help=[
 'node content/db.cjs prompt ТИП [ЧИСЛО] [ЦЕЛЬ]  задание в content/REQUEST.txt',
 'node content/db.cjs list [ТИП]           показать существующие ID и названия',
 'node content/db.cjs check [ФАЙЛ]         проверить content/draft.json или указанный JSON',
 'node content/db.cjs apply [ФАЙЛ]         принять пакет и запустить тесты',
 'node content/db.cjs verify               проверить пакеты и соответствие HTML',
 'node content/db.cjs build                собрать стили, базу и пакеты внутри HTML',
 'Для dialogues, tales, topics и quests укажите номер профессии от 0 до 14, для lessons — знак. Цель можно опустить.',
 'Типы: '+types.join(', ')
].join('\n');

function current(){
 const names=fs.readdirSync(packs).filter(f=>/\.json$/i.test(f)).sort();
 const batches=names.map((f,i)=>{
  if(!f.startsWith(String(i+1).padStart(4,'0')+'-'))throw Error(f+' — нарушен порядок пакетов');
  return [f,load(path.join(packs,f))];
 });
 const html=read(index);
 return {html,batches,...compile(buildStyles(html),batches)};
}
function stats(c){
 const counts=types.map(k=>k+' '+c.data[k].length).join(', ');
 const bytes=Buffer.byteLength(c.output);
 const base=['dialogues','tales','orders','lessons','topics','quests'].map(k=>k+' '+c.stock[k].length).join(', ');
 return 'База — '+base+'. Дополнения — '+counts+'. HTML '+bytes+' байт. Запас '+(limit-bytes)+'.';
}
function verify(c){
 if(c.html!==c.output)throw Error('Оформление, база или пакеты расходятся с HTML. Сверьте git diff и только после проверки выполните build.');
}
function catalog(c,type){
 const {data,names,stock}=c;
 switch(type){
  case 'materials':return Object.entries(names).map(([id,name])=>id+'='+name);
  case 'recipes':return [...stock.recipes,...data.recipes].map(r=>r.id+'='+r.name);
  case 'orders':return [...stock.orders,...data.orders].map(q=>q.id+'='+q.title);
  case 'encounters':return Object.entries(stock.events).map(([kind,[,effect]])=>kind+'='+effect);
  case 'dialogues':return [...stock.dialogues,...data.dialogues].map(r=>r.job+' '+stock.jobs[r.job]+' · '+r.id+'='+r.greeting);
  case 'lessons':return [...stock.lessons,...data.lessons].map(r=>r.rune+' · '+r.id+'='+r.ask);
  case 'topics':case 'quests':return [...stock[type],...data[type]].map(x=>x.job+' '+x.id+'='+x.title);
  case 'tales':return [...stock.tales,...data.tales].map(t=>t.job+' '+t.id+'='+t.title);
  case 'archives':return stock.archives.map((a,i)=>i+'='+[...a,...data.archives.filter(x=>x.region===i)].map(r=>r.title).join(', '));
 }
}
function prompt(c,type,count,target){
 if(!types.includes(type)||!Number.isInteger(count)||count<1||count>10)throw Error(help);
 const example=load(path.join(dir,'example.json'));
 let row=example[type][0];
 // A one-type recipe task must not reference the example's unpublished material.
 if(type==='recipes')Object.assign(row,{id:'bark_twist',name:'Плетение с корой',desc:'Сплести верёвку из коры и волокна.',need:{branch:1,fiber:2},out:{rope:1},skill:'Ремесло'});
 const jobs=c.stock.jobs,school={lantern:'свет и обзор',spark:'удар искрой',stitch:'лечение',dew:'сбор воды',hush:'остановка противника',wind:'восстановление сил'};
 const jobType=['dialogues','tales','topics','quests'].includes(type);
 if(type==='quests'){delete row.after;delete row.pick}
 if(target!==undefined){
  if(jobType&&/^(?:[0-9]|1[0-4])$/.test(target))row=['dialogues','tales'].includes(type)?c.stock[type].find(x=>x.job===Number(target)):{...row,job:Number(target)};
  else if(type==='lessons'&&spells.includes(target))row=c.stock.lessons.find(x=>x.rune===target);
  else throw Error(help);
 }
 const trades=target===undefined?'номер профессии, '+jobs.map((name,i)=>i+'='+name).join(', '):'только '+row.job+' ('+jobs[row.job]+')';
 const items=catalog(c,'materials').join(', ');
 const regions='0 — зимняя переправа, 1 — шахты, 2 — речные маяки, 3 — горный дозор. Названия городов случайны.';
 const resources=Object.keys(c.names).filter(k=>!Object.hasOwn(c.stock.tools,k)).map(k=>k+'='+c.names[k]).join(', ');
 const guide={
  topics:'Тема для разговора. job — '+trades+'. title до 54 знаков, opening — реплика жителя до 220 знаков. Два разных ответа в choices. У каждого свой id, say — слова героя до 100 знаков, reply — ответ жителя и again — его воспоминание при следующем визите до 220 знаков каждое. Для второго ответа можно добавить need из trust, charisma, insight, scout. Первый доступен всегда. Не добавляй after. Наград нет.',
  quests:'Просьба жителя. job — '+trades+'. title до 54 знаков. offer — просьба принести предмет, paid — слова в случае оплаты, gift — слова благодарности при отказе от платы. До 220 знаков на реплику. Два разных финала. Награда pay от 1 до 20 монет или слава начисляются автоматически. qty от 1 до 3. Не добавляй after или pick. item — один из материалов рюкзака, '+resources+'.',
  materials:'Материал рюкзака. name до 40 знаков. weight в кг 0.01–18, price 1–20 монет. icon — один символ из '+icons+'. В need укажи сырьё. Рецепт создаётся автоматически. Без новых эффектов и экипировки.',
  recipes:'Альтернативный рецепт. name до 60, desc до 220 знаков. need и out непустые, общие предметы запрещены. skill из '+c.stock.skills.join(', ')+'. level 0–5. Необязательные поля tool из '+Object.keys(c.stock.tools).join(', ')+' и station из '+stations.join(', ')+'. При отсутствии условия пропусти поле. Не используй инструмент как ингредиент или результат.',
  orders:'Поручение. city — '+regions+' item — 0 лес, 1 руда, 2 кристаллы. qty соответственно 1–6, 1–3 или 1–18. pay 1–200, ориентир 3–10 монет за единицу. title до 70, intro и result до 350 знаков. Текст должен соответствовать товару. Платит игра.',
  archives:'Архив округа. region — '+regions+' title до 70, text до 350 знаков. Расскажи о конкретном случае из жизни округа. Без заданий и наград.',
  dialogues:'Разговор в поселении. job — '+trades+'. greeting — приветствие до 125 знаков. road — реплика о пути, ремесле или погоде до 180. Можно добавить пару flirt и reply, каждая до 125 знаков. Это лёгкий намёк взрослого жителя и находчивый ответ взрослого героя. Для обычной беседы не указывай оба поля. Без имён, названий профессии перед репликой, внешних кавычек, указаний пола собеседника и откровенных описаний.',
  lessons:'Вея учит магии. rune — '+(target?target+' ('+school[target]+')':spells.map(k=>k+'='+school[k]).join(', '))+'. ask — вопрос с бытовым примером, choices — два разных ответа героя до 80 знаков, right — индекс правильного ответа 0 или 1, hint — подсказка после ошибки, reply — объяснение при успехе. До 220 знаков на каждую фразу Веи. Без цен и новых эффектов.',
  tales:'История на два дня. job — '+trades+'. title до 55 знаков. opening — житель рассказывает о проблеме. offer — одна реплика героя с советом на «ты», до 100 знаков. secret — признание жителя на вопрос «Что ты от меня скрываешь?». ending — развязка завтра словами жителя, понятная даже без тайны и совета. opening, secret, ending до 220 знаков каждое. Без имён, кавычек вокруг реплик и новых эффектов.',
  encounters:'Вариант встречи. text до 250 знаков, обращение на «вы». Только завязка перед выбором, без указания цены и развязки. kind и действие игры — '+catalog(c,type).join(' / ')+'.'
 };
 const lines=[
  'Ты автор игры «Огни Перевала». Верни только JSON в UTF-8. Без Markdown и пояснений. Кода, команд и разметки в ответе быть не должно.',
  'Нужно записей — '+count+'. Только массив '+type+' внутри объекта, как в образце. Замени все примеры своими записями.',
  'По-русски, коротко, конкретно. Мир фэнтези, горное пограничье. Уместен добрый юмор. Не обещай эффектов, которых нет в игре.',
  guide[type]
 ];
 if(['materials','recipes','orders','tales','dialogues','lessons','topics','quests'].includes(type))lines.push('Новый уникальный id из 2–35 знаков a-z, 0-9 и _, первый знак — буква. Не повторяй названия.');
 if(['materials','recipes'].includes(type))lines.push('Словари количеств содержат только ID и целые от 1 до 20, максимум 18 кг на сторону. Существующие предметы — '+items+'.');
 if(type!=='encounters'&&type!=='materials'){
  const seen=catalog(c,type).filter(r=>target===undefined||r.startsWith(target+' '));
  lines.push('Уже есть — '+(target===undefined?seen:seen.map(r=>r.split('=')[0])).join(' / ').slice(-1000));
 }
 lines.push('Пример формата. Придумай другие id и тексты.',JSON.stringify({[type]:[row]}));
 return lines.join('\n')+'\n';
}
function saveIndex(before,after){
 if(read(index)!==before)throw Error('HTML изменился во время работы. Повторите проверку.');
 const tmp=index+'.'+process.pid+'.tmp';
 fs.writeFileSync(tmp,after,{flag:'wx'});
 try{fs.renameSync(tmp,index)}catch(e){fs.unlinkSync(tmp);throw e}
}
function publish(c,next,filename,pack){
 let created=false,changed=false;
 try{
  if(filename){
   fs.writeFileSync(filename,JSON.stringify(pack,null,2)+'\n',{flag:'wx'});
   created=true;
  }
  if(next.output!==c.html){
   saveIndex(c.html,next.output);
   changed=true;
  }
  execFileSync(process.execPath,['run.cjs'],{cwd:game,stdio:'inherit'});
 }catch(e){
  if(changed)saveIndex(next.output,c.html);
  if(created)fs.unlinkSync(filename);
  throw Error('Пакет не опубликован. '+e.message);
 }
}
function main([cmd,arg,count,...rest]){
 if(!cmd||cmd==='help')return console.log(help);
 if(rest.length>1||(cmd!=='prompt'&&count!==undefined))throw Error(help);
 const c=current();
 if(cmd==='build'){
  if(arg)throw Error(help);
  publish(c,c);
  return console.log('Сборка готова.',stats(c));
 }
 verify(c);
 if(cmd==='verify'&&!arg)return console.log('Справочники и HTML совпадают.',stats(c));
 if(cmd==='prompt'){
  const task=prompt(c,arg,Number(count??3),rest[0]);
  fs.writeFileSync(request,task);
  console.log(task);
  return console.log('Готово. Передайте модели content/REQUEST.txt. Ответ сохраните в content/draft.json.');
 }
 if(cmd==='list'){
  if(arg&&!types.includes(arg))throw Error(help);
  for(const type of arg?[arg]:types)console.log(type+'\n'+catalog(c,type).join('\n'));
  return;
 }
 if(!['check','apply'].includes(cmd))throw Error(help);
 const input=arg?path.resolve(arg):draft;
 if(!fs.existsSync(input))throw Error('Нет файла '+input+'. Сохраните ответ модели как JSON.');
 const pack=load(input),next=compile(c.html,[...c.batches,[path.basename(input),pack]]);
 for(const type of types)for(const r of pack[type]||[])console.log('+',type,r.id||r.kind||r.region,r.title||r.name||r.text||r.greeting||r.ask);
 console.log('Проверка пройдена.',stats(next));
 if(cmd==='check')return;
 const name=String(c.batches.length+1).padStart(4,'0')+'-'+types.filter(k=>pack[k]).join('-')+'.json';
 publish(c,next,path.join(packs,name),pack);
 console.log('Принят content/packs/'+name+'. Проверьте изменения и откройте index.html. Черновик сохранён.');
}
if(require.main===module){
 try{main(process.argv.slice(2))}catch(e){console.error(e.message);process.exitCode=1}
}
module.exports={current,verify,prompt};

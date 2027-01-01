'use strict';
const {shape,own,number,words,ensure,unique,code}=require('./fields.cjs');
// Author-facing branches are ordered. A link can only point to an earlier available topic.
function topicChecks(jobs,texts,names,weights,tools){
 const topics=new Map(),titles=new Set(),quests=new Set();
 const line=(text,w,max,template=false)=>{
  words(text,w,max);
  const rest=template?text.replace(/\{(город|герой)\}/g,''):text;
  ensure(!/[{}]/.test(rest),w,'проверьте подстановку {герой} или {город}');
 };
 function common(row,w,keys,optional){
  shape(row,w,['id','job','title',...keys],optional);
  code(row.id,w+'.id');number(row.job,w+'.job',-1,jobs.length-1);
  line(row.title,w+'.title',54);unique(titles,row.title,w+'.title');
  if(own(row,'after')){
   const parent=topics.get(row.after);
   ensure(parent&&(parent.job===-1||parent.job===row.job),w+'.after','нет предыдущей темы для этой профессии');
   if(own(row,'pick'))ensure(parent.choices.some(c=>c.id===row.pick),w+'.pick','нет такого ответа в '+row.after);
  }else ensure(!own(row,'pick'),w+'.pick','нужно поле after');
 }
 return {
  topics(row,w){
   common(row,w,['opening','choices'],['after']);
   ensure(!topics.has(row.id),w+'.id','повтор темы');
   line(row.opening,w+'.opening',220,true);unique(texts,row.opening,w+'.opening');
   ensure(Array.isArray(row.choices)&&row.choices.length>=2&&row.choices.length<=3,w+'.choices','нужно 2 или 3 ответа');
   const keys=new Set(),lines=new Set();
   row.choices.forEach((v,i)=>{
    const p=w+'.choices['+i+']';
    shape(v,p,['id','say','reply','again'],['need']);
    code(v.id,p+'.id');unique(keys,v.id,p+'.id');
    line(v.say,p+'.say',100);unique(lines,v.say,p+'.say');
    for(const k of ['reply','again']){line(v[k],p+'.'+k,220,true);unique(lines,v[k],p+'.'+k)}
    if(own(v,'need'))ensure(['trust','insight','charisma','scout'].includes(v.need),p+'.need','нужно trust, insight, charisma или scout');
   });
   ensure(row.choices.some(c=>!c.need),w+'.choices','один ответ должен быть без условия');
   topics.set(row.id,row);
  },
  quests(row,w){
   common(row,w,['offer','item','qty','pay','paid','gift'],['after','pick']);
   unique(quests,row.id,w+'.id');
   for(const k of ['offer','paid','gift'])line(row[k],w+'.'+k,220);
   unique(texts,row.offer,w+'.offer');
   ensure(row.paid!==row.gift,w+'.gift','опишите исход без оплаты');
   ensure(typeof row.item==='string'&&own(names,row.item)&&!own(tools,row.item),w+'.item','нужен существующий материал рюкзака, кроме снаряжения');
   number(row.qty,w+'.qty',1,5);number(row.pay,w+'.pay',1,20);
   ensure(weights[row.item]*row.qty<=18,w+'.qty','груз превышает 18 кг');
  }
 };
}
module.exports={topicChecks};

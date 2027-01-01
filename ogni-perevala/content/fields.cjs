'use strict';
const fs=require('node:fs');
function ensure(ok,where,why){
 if(!ok)throw Error(where+' — '+why);
}
function read(file){
 return new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(fs.readFileSync(file));
}
function parse(text){
 // JSON.parse otherwise silently drops an earlier field with the same name.
 text=text.replace(/^\uFEFF/,'');
 let obj;
 try{obj=JSON.parse(text)}catch(e){throw Error('Нужен чистый JSON без Markdown. '+e.message)}
 const keys=[];
 for(const m of text.matchAll(/"(?:\\.|[^"\\])*"|[{}]/g)){
  if(m[0]==='{')keys.push(new Set());
  else if(m[0]==='}')keys.pop();
  else if(/^\s*:/.test(text.slice(m.index+m[0].length))){
   const key=JSON.parse(m[0]);
   ensure(!keys.at(-1).has(key),key,'повтор поля JSON');
   keys.at(-1).add(key);
  }
 }
 return obj;
}
function load(file){
 try{return parse(read(file))}catch(e){throw Error(file+' — '+e.message)}
}
const object=v=>!!v&&typeof v==='object'&&!Array.isArray(v);
const own=(o,k)=>Object.hasOwn(o,k);
function shape(value,where,required=[],optional=[]){
 ensure(object(value),where,'нужен объект');
 for(const k of required)ensure(own(value,k),where+'.'+k,'нет обязательного поля');
 for(const k of Object.keys(value))ensure(required.includes(k)||optional.includes(k),where+'.'+k,'лишнее поле');
}
function number(v,where,min,max){
 ensure(Number.isSafeInteger(v)&&v>=min&&v<=max,where,'нужно целое число от '+min+' до '+max);
}
function words(v,where,max){
 ensure(typeof v==='string'&&v===v.trim()&&/[а-яё]/i.test(v)&&v.length<=max,where,'нужен русский текст до '+max+' знаков без пробелов по краям');
 ensure(!v.includes('/* CONTENT:')&&!v.includes('/* DATA:')&&!/[<>\p{Cc}\p{Cf}\p{Cs}\u2028\u2029\uFFFD]|\?{3}|(?:[РС][\u0400-\u04ff]){4}/u.test(v),where,'разметка, управляющие знаки или повреждённый текст');
}
function unique(set,v,where){
 const key=v.toLowerCase().replace(/ё/g,'е').replace(/\s+/g,' ');
 ensure(!set.has(key),where,'повтор «'+v+'»');
 set.add(key);
}
function code(v,where){
 ensure(typeof v==='string'&&/^[a-z][a-z0-9_]{1,39}$/.test(v)&&!(v in Object.prototype)&&!['prototype','food','water','__proto__'].includes(v),where,'нужен свободный ID из 2–40 знаков a-z, 0-9 и _, первый знак — буква');
}
module.exports={ensure,read,parse,load,object,own,shape,number,words,unique,code};

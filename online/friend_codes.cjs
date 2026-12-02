'use strict';
const {randomInt}=require('node:crypto');
const valid=code=>typeof code==='string'&&code.length===10&&/^[0-9]{10}$/.test(code);
function generate(used,draw=randomInt){
 for(let i=0;i<1000;i++){
  const code=String(draw(1000000000,10000000000));
  if(valid(code)&&!used.has(code)){used.add(code);return code;}
 }
 throw Error('Não foi possível gerar código de amizade único.');
}
function allocate(accounts){return generate(new Set(Object.values(accounts).map(a=>a.friendCode)));}
function migrate(accounts,draw=randomInt){
 const used=new Set(),pending=[];
 for(const account of Object.values(accounts)){
  if(valid(account.friendCode)&&!used.has(account.friendCode))used.add(account.friendCode);
  else pending.push(account);
 }
 for(const account of pending)account.friendCode=generate(used,draw);
 return pending.length;
}
module.exports={valid,generate,allocate,migrate};

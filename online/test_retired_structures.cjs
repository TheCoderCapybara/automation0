'use strict';
const A=require('node:assert/strict'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs'),Q=require('./craft.cjs');
const l=D.createLobby({id:'retired',host:'a',maxPlayers:1,listed:false,seed:15,scenario:'standard',economy:'classic'},1000),w=S.start(l,'a',1000),p=w.players.a;
for(const type of ['colhedora','pedreira']){
 A.equal(I.unlocked(w.factory,type),false);
 A.ok(!I.list(w.factory).some(r=>r.id===type));
 A.throws(()=>I.craft(w,p,type));A.throws(()=>Q.enqueue(w.factory,p,'manual:'+type));A.throws(()=>I.build(w,p,{machine:type,dx:p.x,dy:p.y,qty:0}));
}
w.factory.resources={};w.machines={r:{id:'r',type:'replantadora',x:100,y:100,inputs:{},outputs:{},progress:0,recipe:0,lock:null}};
I.step(w,200);A.equal(I.publicMachine(w,w.machines.r).progressRatio,.5);
I.step(w,199);A.ok(I.publicMachine(w,w.machines.r).progressRatio<1);
I.step(w,1);A.equal(I.publicMachine(w,w.machines.r).progressRatio,1);
console.log('Retired structures unavailable; 20s = 50% and 40s = 100% of replanting');

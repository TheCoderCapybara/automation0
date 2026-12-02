'use strict';
const assert=require('node:assert/strict'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs');
const l=D.createLobby({id:'parity',host:'a',maxPlayers:1,listed:false,seed:15,scenario:'standard',economy:'classic'},1000);
const w=S.start(l,'a',1000,1),p=w.players.a,f=w.factory;S.resume(l,'a','c',1000);
assert.ok(I.list(f).some(x=>x.id==='serraria'));assert.ok(I.list(f).some(x=>x.id==='esteira'));
p.inventory={log:6,stone:3,plank:1};I.craft(w,p,'serraria');assert.equal(p.inventory.serraria,1);assert.equal(p.inventory.log,0);assert.equal(p.inventory.stone,0);
p.inventory.stone=1;I.craft(w,p,'esteira');assert.equal(p.inventory.esteira,1);assert.equal(p.inventory.plank,0);assert.equal(p.inventory.stone,0);
const F=require('./factory.cjs');f.resources={};w.machines={};p.x=128;p.y=192;f.sell={x:800,y:400};
F.apply(w,'a',p,{kind:'build_saw',dx:128,dy:128},1100);assert.equal(p.inventory.serraria,0);assert.equal(Object.keys(w.machines).length,1);
F.apply(w,'a',p,{kind:'build_belt',dx:192,dy:192,qty:0},1101);assert.equal(p.inventory.esteira,0);assert.equal(Object.keys(f.belts).length,1);
assert.throws(()=>I.craft(w,p,'serraria'));console.log('online parity checks passed');

// New worlds use the GML base economy, old serialized worlds retain the beta economy.
const E=require('./economy.cjs');
assert.equal(f.rulesVersion,2);assert.equal(f.money,0);
assert.equal(E.price('plank'),1);assert.equal(E.price('stone'),2);assert.equal(E.price('data_core'),7100);
assert.equal(E.tax(f),15);assert.equal(E.tax({...f,day:2}),25);assert.equal(E.tax({...f,day:2,n:4}),100);
assert.equal(E.tax({...f,economy:'free'}),5);assert.equal(E.tax({...f,economy:'industry'}),25);
assert.equal(E.tax({...f,rulesVersion:1,economy:'free'}),0);assert.equal(E.tax({...f,day:2,levels:{tax:4}}),20);
assert.equal(I.sell(f,'plank',3),true);assert.equal(f.money,3);
assert.equal(I.sell(f,'stone',4),true);assert.equal(f.money,11);
assert.equal(I.sell({...f,rulesVersion:1},'plank',2),true);
assert.equal(E.production({...f,levels:{production:2}}),1.2);
console.log('single-player base economy parity checks passed');

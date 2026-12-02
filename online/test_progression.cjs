'use strict';
const assert=require('node:assert/strict'),G=require('./progression.cjs'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs'),F=require('./factory.cjs'),N=require('./nature.cjs');
const l=D.createLobby({id:'progress',host:'a',maxPlayers:1,listed:false,seed:27,scenario:'standard',economy:'classic'},1000),w=S.start(l,'a',1000),f=w.factory,p=w.players.a;
f.day=2;let choices=G.choices(f,()=>.4);assert.equal(choices[0],'mining');assert.equal(new Set(choices).size,3);assert.ok(G.eligibleTech(f).includes('small_ores'));
f.levels.tax=8;f.levels.movement=10;assert.ok(!G.eligibleBonus(f).some(x=>x.id==='tax'||x.id==='movement'));
f.levels.spec_market_wood=1;f.money=0;for(let k=0;k<5;k++)I.sell(f,'plank',1);assert.equal(f.money,6);
f.resources={};const s=w.land.sectors[w.land.start];assert.ok(N.spawn(w,s,'jazida'));const deposit=Object.values(f.resources)[0];assert.equal(deposit.reserve,150);p.x=deposit.x;p.y=deposit.y;for(let j=0;j<10;j++)N.gather(w,p,deposit.id,1000+1000*j);assert.equal(deposit.reserve,149);assert.equal(p.inventory[deposit.blockType],1);
f.levels.mining=1;p.x=deposit.x+64;p.y=deposit.y;p.inventory.extrator_mineral=1;F.apply(w,'a',p,{kind:'build_industry',machine:'extrator_mineral',dx:deposit.x,dy:deposit.y,qty:0},12000);const m=Object.values(w.machines)[0];m.fuel.log=1;I.step(w,30);assert.equal(deposit.reserve,148);assert.equal(m.outputs[deposit.blockType],1);
console.log('Weighted progression, caps, sales, ore deposits and finite extraction passed');

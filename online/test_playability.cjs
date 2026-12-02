'use strict';
const A=require('node:assert/strict'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs'),Q=require('./craft.cjs'),L=require('./land.cjs'),F=require('./factory.cjs');
const l=D.createLobby({id:'play',host:'a',maxPlayers:2,listed:true,seed:15,scenario:'standard',economy:'classic'},1000);D.join(l,'b',1000,true);const w=S.start(l,'a',1000),p=w.players.a,b=w.players.b;
let snap=S.resume(l,'a','a-conn',1000),seq=0;
S.resume(l,'b','b-conn',1000);
function cmd(kind,machine='',qty=1,dx=0,dy=0,now=1100){const out=S.exchange(l,'a',{connection:'a-conn',since:snap.revision,landRevision:w.land.revision,command:{kind,machine,qty,dx,dy,seq:++seq}},now);A.ok(out.result.ok,out.result.error);snap=out;return out;}
cmd('craft_enqueue','manual:serraria');A.equal(p.inventory.log,0);A.equal(b.inventory.log,6);
Q.advance(w.factory,p,50);A.equal(p.inventory.serraria,1);
const tile=w.land.sectors[w.land.start].tiles.find(t=>Math.hypot(t.tx*64+32-p.x,t.ty*64+32-p.y)>=64&&Math.hypot(t.tx*64+32-p.x,t.ty*64+32-p.y)<=224&&[...Object.values(w.factory.resources),w.factory.sell,b].every(v=>Math.hypot(t.tx*64+32-v.x,t.ty*64+32-v.y)>58));
A.ok(tile);cmd('build_saw','',0,tile.tx*64+32,tile.ty*64+32,1200);A.equal(p.inventory.serraria,0);
const m=Object.values(w.machines)[0];p.x=m.x+64;p.y=m.y;cmd('open',m.id,1,0,0,1300);p.inventory.log=10;cmd('insert_all',m.id,1,0,0,1400);A.ok(m.inputs.log>0);cmd('close',m.id,1,0,0,1500);
p.x=w.factory.sell.x;p.y=w.factory.sell.y;p.inventory.stone=20;cmd('sell_all','stone',20,0,0,1600);A.equal(w.factory.money,40);
w.factory.dayTicks=1199;S.exchange(l,'a',{connection:'a-conn',since:snap.revision},1700);A.equal(w.factory.day,2);A.ok(w.factory.vote);A.equal(F.publicState(w,'a',1700).vote.canVote,true);
S.disconnect(l,'a','a-conn',1800);let restored=S.resume(JSON.parse(JSON.stringify(l)),'a','new',1900);A.equal(restored.factory.day,2);A.ok(restored.machines.length>0);A.equal(restored.inventory.serraria,0);
console.log('Authenticated-room gameplay path: craft, build, interact, sell, tax, vote and resume passed');

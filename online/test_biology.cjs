'use strict';
const A=require('node:assert/strict'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs'),B=require('./biology.cjs');
const l=D.createLobby({id:'bio',host:'a',maxPlayers:1,listed:false,seed:15,scenario:'standard',economy:'classic'},1000),w=S.start(l,'a',1000),f=w.factory,p=w.players.a;
f.levels.husbandry=1;f.levels.animals=1;f.resources={cow:{id:'cow',kind:'cow',x:p.x,y:p.y,hp:100}};p.inventory.wheat=2;B.tame(w,p,'cow');A.equal(p.inventory.cow,1);A.equal(p.inventory.wheat,1);
const m={id:'pen',type:'curral',x:100,y:100,inputs:{},outputs:{},progress:0,recipe:0,lock:null};w.machines={pen:m};
I.step(w,500);A.equal(m.outputs.milk,undefined);I.action(w,p,m,'insert_all',1);p.inventory.animal_feed=1;I.action(w,p,m,'fuel',1);I.step(w,199);A.equal(m.outputs.milk,undefined);I.step(w,1);A.equal(m.outputs.milk,1);A.equal(m.inputs.cow,1);
const hut={id:'hut',type:'cabana_extracao',x:160,y:160,inputs:{monkey:1},outputs:{},progress:0,recipe:0,lock:null};w.machines={hut};f.resources={branch:{id:'branch',kind:'branch',x:160,y:96,hp:40}};p.inventory.banana=1;I.action(w,p,hut,'fuel',1);I.step(w,28);A.equal(hut.outputs.log,2);A.equal(f.resources.branch,undefined);
console.log('Taming, food-dependent husbandry and monkey gathering passed');

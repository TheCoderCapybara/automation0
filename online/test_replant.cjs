'use strict';
const A=require('node:assert/strict'),D=require('./domain.cjs'),S=require('./sync.cjs'),I=require('./industry.cjs');
const l=D.createLobby({id:'trees',host:'a',maxPlayers:1,listed:false,seed:15,scenario:'standard',economy:'classic'},1000),w=S.start(l,'a',1000),f=w.factory;
f.resources={};w.machines={r:{id:'r',type:'replantadora',x:100,y:100,inputs:{},outputs:{},progress:0,recipe:0,lock:null}};
I.step(w,399);A.equal(Object.keys(f.resources).length,0);I.step(w,1);A.equal(Object.keys(f.resources).length,1);
I.step(w,800);A.equal(Object.keys(f.resources).length,1);delete f.resources[Object.keys(f.resources)[0]];
I.step(w,399);A.equal(Object.keys(f.resources).length,0);I.step(w,1);A.equal(Object.keys(f.resources).length,1);
console.log('40-second replanting, one tree and regrowth passed');

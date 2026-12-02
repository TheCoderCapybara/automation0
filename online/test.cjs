'use strict';
const D=require('./domain.cjs');const assert=require('node:assert/strict');
let checks=0;function check(x){assert.ok(x);checks++;}
for(let n=1;n<=4;n++){const s=D.scaleFor(n);check(s.areaFactor===n&&s.spawnBatch===n&&s.taxFactor===n&&Math.abs(s.linearFactor**2-n)<1e-8);}
for(const n of [0,5,2.5,'4'])assert.throws(()=>D.scaleFor(n));
for(let cap=1;cap<=4;cap++){
 const l=D.createLobby({id:'room',host:'h',maxPlayers:cap,listed:false,passwordHash:'hash',seed:1,scenario:'standard',economy:'classic'},0);
 for(let i=1;i<cap;i++)D.join(l,'p'+i,1,true);
 assert.throws(()=>D.join(l,'extra',2,true));
 check(D.view(l,2).count===cap&&!('passwordHash' in D.view(l,2,true)));
}
for(let n=1;n<=4;n++){
 for(let mask=0;mask<3**n;mask++){
  const l=D.createLobby({id:'v',host:'h',maxPlayers:n,listed:false,seed:2,scenario:'standard',economy:'classic'},0);
  for(let i=1;i<n;i++)D.join(l,'p'+i,0,true);
  l.phase='running';const v=D.openVote(l,'h',2,['a','b','c'],100);
  let m=mask,counts=[0,0,0];
  for(const id of v.eligible){const i=m%3;m=Math.floor(m/3);D.cast(v,id,i,false,110);check(v.winner===null);D.cast(v,id,i,true,120);counts[i]++;}
  check(v.winner===['a','b','c'][counts.indexOf(Math.max(...counts))]);
  check(D.publicVote(v,130).confirmed===n);assert.throws(()=>D.cast(v,'h',0,false,130));
 }
}
const l=D.createLobby({id:'t',host:'h',maxPlayers:2,listed:true,seed:3,scenario:'standard',economy:'classic'},0);
D.join(l,'p',0,true);l.phase='running';let v=D.openVote(l,'h',2,['a','b'],0);
assert.throws(()=>D.cast(v,'p',1,true,5));D.cast(v,'p',1,false,10);check(D.closeVote(v,29999)===null);check(D.closeVote(v,30000)==='a');
check(D.nextRevision(null,0,{x:1}).revision===1);assert.throws(()=>D.nextRevision({revision:2},1,{}));
const s={accounts:{a:{},b:{}},friends:{},blocks:{}};D.friendRequest(s,'a','b');assert.throws(()=>D.friendAccept(s,'a','b'));D.friendAccept(s,'b','a');check(s.friends['a:b'].accepted);console.log(checks+' checks passed');

'use strict';
const D=require('./domain.cjs'), S=require('./sync.cjs'), assert=require('node:assert/strict');
let checks=0;
const ok=(x,msg)=>{assert.ok(x,msg);checks++};
const rejects=(fn,code)=>{let hit=false;try{fn()}catch(e){hit=e.code===code;}ok(hit,'Expected '+code);};
const make=(n=4)=>{const l=D.createLobby({id:'private',host:'p0',maxPlayers:n,listed:false,seed:12,scenario:'standard',economy:'classic'},1000);for(let i=1;i<n;i++)D.join(l,'p'+i,1000,true);S.start(l,'p0',1000,1);let clients=[];for(let i=0;i<n;i++){const id='p'+i;const connection='conn-'+i;const snap=S.resume(l,id,connection,1000);clients.push({id,connection,seq:0,since:snap.revision});}return {l,clients,w:l.sync};};
function call(l,c,t,command){const res=S.exchange(l,c.id,{connection:c.connection,since:c.since,command:command?{...command,seq:++c.seq}:null},t);c.since=res.revision;return res;}
for(let n=1;n<=4;n++){const {l,w,clients}=make(n);ok(Object.keys(w.players).length===n);ok(Object.keys(w.machines).length===n);ok(Math.abs(w.width*w.height/(1024*576)-n)<0.01);ok(clients.every(c=>S.snapshot(w,c.id,1000).inventory.log===6));}
for(let n=2;n<=4;n++)for(let first=0;first<n;first++){
 const {l,w,clients}=make(n);const m=w.machines['saw-0'];
 for(const p of Object.values(w.players)){p.x=m.x;p.y=m.y+80;}
 const win=clients[first];const res=call(l,win,1100,{kind:'open',machine:m.id});ok(res.result.ok);
 for(const c of clients.filter(c=>c!==win)){const denied=call(l,c,1100,{kind:'open',machine:m.id});ok(!denied.result.ok);ok(m.lock.owner===win.id);ok(!call(l,c,1100,{kind:'insert',machine:m.id,qty:1}).result.ok);}
 ok(call(l,win,1200,{kind:'insert',machine:m.id,qty:3}).result.ok);
 const dup=S.exchange(l,win.id,{connection:win.connection,since:win.since,command:{seq:win.seq,kind:'insert',machine:m.id,qty:3}},1201);ok(dup.result.ok&&m.input===3&&w.players[win.id].inventory.log===3);
 for(let t=1300;t<=3300;t+=100)call(l,win,t,null);
 ok(m.output===2&&m.input===2); // machine runs despite open UI
 ok(call(l,win,3400,{kind:'take',machine:m.id,qty:1}).result.ok);ok(w.players[win.id].inventory.plank===1&&m.output===1);
 ok(call(l,win,3500,{kind:'close',machine:m.id}).result.ok);ok(m.lock===null);
 const second=clients.find(c=>c!==win);ok(call(l,second,3600,{kind:'open',machine:m.id}).result.ok);
 S.disconnect(l,second.id,second.connection,3700);ok(m.lock===null);
}
{
 const {l,w,clients:[a,b]}=make(2);const m=w.machines['saw-0'];for(const p of Object.values(w.players)){p.x=m.x;p.y=m.y+70;}
 ok(call(l,a,1100,{kind:'open',machine:m.id}).result.ok);
 ok(call(l,a,1200,{kind:'insert',machine:m.id,qty:2}).result.ok);
 const persisted=JSON.parse(JSON.stringify(l)); // simulate SQLite serialization and restart
 const ret=S.resume(persisted,a.id,'new-device',4000);
 ok(ret.full&&ret.inventory.log===4&&ret.ack===0);
 ok(persisted.sync.machines[m.id].lock===null);
 rejects(()=>S.exchange(persisted,a.id,{connection:a.connection,since:0},4100),409);
 rejects(()=>S.resume(persisted,a.id,'stale-retry',4200,a.connection),409);
 const newA={id:a.id,connection:'new-device',seq:0,since:ret.revision};
 ok(call(persisted,newA,4300,{kind:'open',machine:m.id}).result.ok);
 ok(call(persisted,newA,4400,{kind:'renew',machine:m.id}).result.ok);
 ok(call(persisted,b,12399,null).revision>=0);ok(persisted.sync.machines[m.id].lock.owner===a.id);
 call(persisted,b,12400,null);ok(persisted.sync.machines[m.id].lock===null);
 ok(call(persisted,b,12500,{kind:'open',machine:m.id}).result.ok);
 S.advance(persisted.sync,30000);ok(persisted.sync.machines[m.id].lock===null);
 const reconnect=S.resume(persisted,a.id,'new-connection',30100,'new-device');ok(reconnect.full&&reconnect.inventory.log===4);
 rejects(()=>S.resume(persisted,'stranger','bad',30200),403);
}
{
 const {l,w,clients:[a,b]}=make(2);const m=w.machines['saw-0'];for(const p of Object.values(w.players)){p.x=m.x;p.y=m.y+70;}
 ok(call(l,a,1100,{kind:'open',machine:m.id}).result.ok);
 // Movement out of range releases a lease.
 for(let i=1;i<=5;i++)call(l,a,1100+i*200,{kind:'move',dx:0,dy:1});
 ok(m.lock===null);
 // Build sufficient history to require full resync.
 for(let i=1;i<=150;i++)call(l,a,2100+i*100,{kind:'move',dx:1,dy:0});
 const snapshot=S.exchange(l,a.id,{connection:a.connection,since:0},17300);
 ok(snapshot.full&&snapshot.revision===w.revision);
 const current=S.exchange(l,a.id,{connection:a.connection,since:snapshot.revision},17400);
 ok(!current.full&&current.base===snapshot.revision);
 rejects(()=>S.exchange(l,a.id,{connection:a.connection,since:current.revision,command:{seq:a.seq+2,kind:'move',dx:0,dy:0}},17500),409);
}
console.log(checks+' synchronization checks passed');
